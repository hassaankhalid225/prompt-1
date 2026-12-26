import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/papers/presentation/content_editor.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Builds again each second.
class Ticking extends StatefulWidget {
  const Ticking(this.builder, {super.key});

  final Widget Function(DateTime now) builder;

  @override
  State<Ticking> createState() => _TickingState();
}

class _TickingState extends State<Ticking> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(DateTime.now());
}

/// The clock that runs, in the frame of the app. Nothing when none does.
class RunningClock extends ConsumerWidget {
  const RunningClock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final running = ref.watch(runningProvider);
    if (running == null) return const SizedBox.shrink();
    final s = Strings.of(context);
    final c = context.colors;
    final project = (ref.watch(projectsProvider).value ?? const <Project>[])
        .where((p) => p.id == running.projectId)
        .firstOrNull;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Pressable(
            label: s.clockRuns(project?.name ?? running.note),
            excludeChild: true,
            onPressed: () => context.go(Routes.time),
            builder: (context, state) => Container(
              padding: const EdgeInsets.symmetric(
                horizontal: TapishSpace.s2,
                vertical: TapishSpace.s1,
              ),
              decoration: BoxDecoration(
                color: stateLayer(c, state),
                borderRadius: BorderRadius.circular(TapishRadius.sm),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: TapishSpace.s2,
                children: [
                  TapishIcon(TapishIcons.time, color: c.ink),
                  Ticking(
                    (now) => TabularText(
                      clockWords(running.length(now)),
                      style: TapishType.body.copyWith(color: c.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        TapishIconButton(
          icon: TapishIcons.stop,
          label: s.stopClock,
          onPressed: () => ref.read(projectChangesProvider)?.stop(),
        ),
      ],
    );
  }
}

class TimeRow extends ConsumerWidget {
  const TimeRow(this.entry, {super.key, this.project, this.billed});

  final TimeEntry entry;

  /// Null where the project is known from the page.
  final String? project;

  /// The number of the invoice it is on.
  final String? billed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final end = entry.endedAt;
    return Pressable(
      onPressed: entry.running
          ? null
          : () => showTapishDialog<void>(
              context,
              (_) => TimeDialog(entry: entry),
            ),
      minTarget: false,
      insetRing: true,
      builder: (context, state) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
        decoration: BoxDecoration(
          color: stateLayer(c, state),
          border: Border(bottom: BorderSide(color: c.rule)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s3,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.note.isEmpty ? project ?? s.workWord : entry.note,
                    style: TapishType.body.copyWith(color: c.ink),
                  ),
                  Text(
                    [
                      if (entry.note.isNotEmpty) ?project,
                      if (end == null)
                        s.sinceTime(f.time(entry.startedAt))
                      else
                        s.timeRange(f.time(entry.startedAt), f.time(end)),
                      if (!entry.billable) s.notBillable,
                      if (billed != null) s.onInvoice(billed!),
                    ].join(' · '),
                    style: TapishType.bodySm.copyWith(color: c.ink2),
                  ),
                  if (entry.waiting) const WaitingTag(),
                ],
              ),
            ),
            if (entry.running)
              Ticking(
                (now) => TabularText(
                  clockWords(entry.length(now)),
                  style: TapishType.headingSm.copyWith(color: c.ink),
                ),
              )
            else
              TabularText(
                hoursText(entry.length(end!)),
                style: TapishType.headingSm.copyWith(color: c.ink),
              ),
          ],
        ),
      ),
    );
  }
}

/// TIME-03: time that is typed in, or changed.
class TimeDialog extends ConsumerStatefulWidget {
  const TimeDialog({super.key, this.entry, this.projectId});

  final TimeEntry? entry;
  final String? projectId;

  @override
  ConsumerState<TimeDialog> createState() => _TimeDialogState();
}

class _TimeDialogState extends ConsumerState<TimeDialog> {
  late final TimeEntry? _entry = widget.entry;
  late String? _project = _entry == null ? widget.projectId : _entry.projectId;
  late DateTime _day = _entry?.day ?? dayOf(DateTime.now());
  late int _start = _entry == null
      ? 9 * 60
      : _entry.startedAt.hour * 60 + _entry.startedAt.minute;
  late bool _billable = _entry?.billable ?? true;
  late final _length = TextEditingController(
    text: _entry == null ? '1:00' : hoursText(_entry.length(DateTime.now())),
  );
  late final _note = TextEditingController(text: _entry?.note);
  String? _error;

  @override
  void dispose() {
    _length.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = Strings.of(context);
    final changes = ref.read(projectChangesProvider);
    final minutes = minutesOf(_length.text, Formats.of(context));
    if (minutes == null || minutes < 1 || minutes > 24 * 60) {
      return setState(() => _error = s.hoursWrong);
    }
    if (changes == null) return;
    final start = DateTime(
      _day.year,
      _day.month,
      _day.day,
      _start ~/ 60,
      _start % 60,
    );
    final fields = <String, Object?>{
      'project_id': _project,
      'note': _note.text.trim(),
      'started_at': start.toUtc().toIso8601String(),
      'ended_at': start
          .add(Duration(minutes: minutes))
          .toUtc()
          .toIso8601String(),
      'day': dayText(_day),
      'billable': _billable && _project != null,
    };
    if (_entry case final entry?) {
      await changes.editTime(entry.id, fields);
    } else {
      await changes.addTime(fields);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final locked = _entry?.paperId != null;
    final projects = [
      for (final p in ref.watch(projectsProvider).value ?? const <Project>[])
        if (p.id == _project || !p.status.isOver) p,
    ];
    final times = timesOfDay(f);
    if (locked) {
      return TapishDialog(
        title: s.timeLocked,
        text: s.timeLockedText,
        actions: [
          TapishButton(label: s.gotIt, onPressed: () => Navigator.pop(context)),
        ],
      );
    }
    return TapishDialog(
      title: _entry == null ? s.addTimeEntry : s.changeTimeEntry,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        if (_entry case final entry?)
          TapishButton(
            label: s.takeOff,
            kind: ButtonKind.secondary,
            onPressed: () async {
              final changes = ref.read(projectChangesProvider);
              final host = Navigator.of(context).context;
              Navigator.pop(context);
              await changes?.removeTime(entry.id);
              if (host.mounted) {
                showTapishSnack(
                  host,
                  s.timeRemoved,
                  action: s.undo,
                  onAction: () =>
                      changes?.editTime(entry.id, {'deleted_at': null}),
                );
              }
            },
          ),
        TapishButton(label: s.saveChanges, onPressed: _save),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          ChoiceField<String>(
            label: s.projectWord,
            value: _project ?? '',
            options: {'': s.noProject, for (final p in projects) p.id: p.name},
            onPicked: (id) => setState(() => _project = id.isEmpty ? null : id),
          ),
          TapishField(
            label: s.workDone,
            controller: _note,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
          ),
          DateField(
            label: s.dayWord,
            needed: true,
            value: _day,
            onChanged: (day) =>
                setState(() => _day = day ?? dayOf(DateTime.now())),
          ),
          ChoiceField<int>(
            label: s.startedAtLabel,
            value: _start,
            options: {
              ...times,
              if (!times.containsKey(_start))
                _start: f.time(DateTime(2000, 1, 1, _start ~/ 60, _start % 60)),
            },
            onPicked: (minutes) => setState(() => _start = minutes),
          ),
          TapishField(
            label: s.hoursLabel,
            controller: _length,
            help: s.hoursHelp,
            error: _error,
          ),
          if (_project != null)
            TapishCheck(
              label: s.billableLabel,
              value: _billable,
              onChanged: (on) => setState(() => _billable = on),
            ),
        ],
      ),
    );
  }
}
