import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/calendar.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/calendar/domain/booking.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/assigned.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// A date, picked from the calendar, that can be taken away again.
class DateField extends StatelessWidget {
  const DateField({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
    this.needed = false,
  });

  /// A date that can't be left out.
  final bool needed;
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final day = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1h,
      children: [
        Text(
          label,
          style: TapishType.label.copyWith(color: context.colors.ink),
        ),
        Wrap(
          spacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: day == null ? s.chooseDate : Formats.of(context).day(day),
              icon: TapishIcons.calendar,
              kind: ButtonKind.secondary,
              onPressed: () async {
                final picked = await pickDay(context, label, selected: day);
                if (picked != null) onChanged(picked);
              },
            ),
            if (day != null && !needed)
              TapishIconButton(
                icon: TapishIcons.close,
                label: s.clearDate,
                onPressed: () => onChanged(null),
              ),
          ],
        ),
      ],
    );
  }
}

Future<DateTime?> pickDay(
  BuildContext context,
  String title, {
  DateTime? selected,
}) => showTapishDialog<DateTime>(
  context,
  (_) =>
      CalendarDialog(title: title, today: DateTime.now(), selected: selected),
);

/// The times of a day in steps of 15 minutes, and [also] one between them.
Map<int, String> timesOfDay(Formats f, {int? also}) => {
  for (final minutes in {
    for (var m = 0; m < 24 * 60; m += 15) m,
    ?also,
  }.toList()..sort())
    minutes: f.time(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60)),
};

String clockText(int minutes) =>
    '${'${minutes ~/ 60}'.padLeft(2, '0')}:'
    '${'${minutes % 60}'.padLeft(2, '0')}';

/// TASK-02. Returns whether something was saved.
Future<bool> showTaskForm(
  BuildContext context, {
  Task? task,
  String? leadId,
  String? clientId,
  String? projectId,
  bool nextStep = false,
  DateTime? day,
  int? minutes,
}) async =>
    await showTapishDialog<bool>(
      context,
      (_) => TaskForm(
        task: task,
        leadId: leadId,
        clientId: clientId,
        projectId: projectId,
        nextStep: nextStep,
        day: day,
        minutes: minutes,
      ),
    ) ??
    false;

class TaskForm extends ConsumerStatefulWidget {
  const TaskForm({
    super.key,
    this.task,
    this.leadId,
    this.clientId,
    this.projectId,
    this.nextStep = false,
    this.day,
    this.minutes,
  });

  final Task? task;

  /// What a new task belongs to.
  final String? leadId;
  final String? clientId;
  final String? projectId;
  final bool nextStep;

  /// When a new task is due.
  final DateTime? day;
  final int? minutes;

  @override
  ConsumerState<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends ConsumerState<TaskForm> {
  late final Task? _task = widget.task;
  late final _title = TextEditingController(text: _task?.title);
  late final _notes = TextEditingController(text: _task?.notes);
  late String? _lead = _task == null ? widget.leadId : _task.leadId;
  late String? _client = _task == null ? widget.clientId : _task.clientId;
  late DateTime? _day = _task == null ? widget.day : _task.day;
  late int? _minutes = _task == null ? widget.minutes : _task.minutes;
  late Repeat? _repeat = _task?.repeat;
  late DateTime? _until = _task?.repeatUntil;
  late bool _next = _task?.marked ?? widget.nextStep;
  late String? _person = _task?.assignedTo;
  bool _missing = false;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Map<String, Object?> _values() {
    final day = _day;
    return {
      'title': _title.text.trim(),
      'notes': _notes.text.trim(),
      'lead_id': _lead,
      'client_id': _client,
      'assigned_to': _person,
      if (_task == null) 'project_id': ?widget.projectId,
      'due_on': day == null ? null : dayText(day),
      'due_at': day == null || _minutes == null ? null : clockText(_minutes!),
      if (day == null || _minutes == null) 'time_zone': null,
      'repeats': day == null ? null : _repeat?.name,
      'repeat_until': day == null || _repeat == null || _until == null
          ? null
          : dayText(_until!),
      'series_start': day == null || _repeat == null ? null : dayText(day),
    };
  }

  Future<void> _save() async {
    final changes = ref.read(crmChangesProvider);
    if (_title.text.trim().isEmpty) return setState(() => _missing = true);
    if (changes == null || _saving) return;
    setState(() => _saving = true);
    final values = _values();
    final task = _task;
    if (task == null) {
      await changes.addTask({
        for (final MapEntry(:key, :value) in values.entries)
          if (value != null && value != '') key: value,
        'next_step': _lead != null && _next,
      });
    } else {
      final before = {
        ...task.fields,
        if (task.minutes case final at?) 'due_at': clockText(at),
      };
      final series = !{'due_on', 'repeats'}.any((k) => values[k] != before[k]);
      await changes.editTask(task, {
        for (final MapEntry(:key, :value) in values.entries)
          if (value != (before[key] ?? (key == 'notes' ? '' : null)) &&
              // The start of a series stays until its date is changed.
              !(series && key == 'series_start'))
            key: value,
        if (_lead != null && _next && !task.marked) 'next_step': true,
      });
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final leads = ref.watch(myLeadsProvider).value ?? const <MyLead>[];
    final clients = ref.watch(clientsProvider).value ?? const <Client>[];
    final lead = leads.where((l) => l.id == _lead).firstOrNull;
    final goesOn = lead != null && (lead.stage.isOpen || lead.isNew);
    return TapishDialog(
      title: _task == null ? s.addTask : s.editTask,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context, false),
        ),
        TapishButton(
          label: _task == null ? s.addTask : s.saveChanges,
          loading: _saving,
          loadingLabel: s.working,
          onPressed: _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.taskTitle,
            controller: _title,
            error: _missing ? s.taskTitleEmpty : null,
            inputFormatters: [LengthLimitingTextInputFormatter(200)],
            onChanged: (_) => setState(() => _missing = false),
          ),
          ChoiceField<String>(
            label: s.belongsTo,
            value: switch ((_lead, _client)) {
              (final id?, _) => 'lead $id',
              (_, final id?) => 'client $id',
              _ => '-',
            },
            options: {
              '-': s.nothing,
              for (final lead in leads) 'lead ${lead.id}': lead.title,
              for (final client in clients)
                'client ${client.id}': '${s.client}: ${client.name}',
            },
            searchLabel: s.searchRecords,
            nothing: s.noRecord,
            onPicked: (picked) => setState(() {
              final [kind, ...rest] = picked.split(' ');
              _lead = kind == 'lead' ? rest.first : null;
              _client = kind == 'client' ? rest.first : null;
            }),
          ),
          DateField(
            label: s.dueDate,
            value: _day,
            onChanged: (day) => setState(() => _day = day),
          ),
          if (_day != null) ...[
            ChoiceField<int>(
              label: s.timeField,
              value: _minutes ?? -1,
              options: {
                -1: s.noTime,
                ...timesOfDay(f, also: _minutes),
              },
              onPicked: (minutes) =>
                  setState(() => _minutes = minutes < 0 ? null : minutes),
            ),
            ChoiceField<String>(
              label: s.repeatField,
              value: _repeat?.name ?? '',
              options: {
                '': s.repeatNever,
                for (final repeat in Repeat.values) repeat.name: repeat.word(s),
              },
              onPicked: (name) =>
                  setState(() => _repeat = Repeat.values.asNameMap()[name]),
            ),
            if (_repeat != null)
              DateField(
                label: s.repeatUntil,
                value: _until,
                onChanged: (day) => setState(() => _until = day),
              ),
          ],
          if (ref.watch(teammatesProvider).isNotEmpty)
            AssignField(
              value: _person,
              onPicked: (id) => setState(() => _person = id),
            ),
          TapishField(
            label: s.taskNotes,
            controller: _notes,
            lines: 3,
            inputFormatters: [LengthLimitingTextInputFormatter(2000)],
          ),
          // A task that has the mark keeps it until another one takes it.
          if (goesOn && !(_task?.marked ?? false))
            TapishCheck(
              kind: CheckKind.toggle,
              label: s.makeNextStep,
              value: _next,
              onChanged: (on) => setState(() => _next = on),
            ),
          if (_task case final task? when task.minutes != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.calendarFile,
                icon: TapishIcons.download,
                kind: ButtonKind.ghost,
                onPressed: () => ref.read(saveFileProvider)(
                  'task.ics',
                  utf8.encode(
                    calendarFile(
                      uid: task.id,
                      title: task.title,
                      starts: task.due!,
                      ends: task.due!.add(const Duration(minutes: 30)),
                      now: DateTime.now(),
                    ),
                  ),
                  'text/calendar',
                ),
              ),
            ),
        ],
      ),
    );
  }
}
