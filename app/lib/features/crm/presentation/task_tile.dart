import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Marks a task done and, when a lead has nothing planned any more, asks what
/// comes next (TASK-03).
Future<void> finishTask(BuildContext context, WidgetRef ref, Task task) async {
  final changes = ref.read(crmChangesProvider);
  if (changes == null) return;
  final s = Strings.of(context);
  final lead = (ref.read(myLeadsProvider).value ?? const <MyLead>[])
      .where((l) => l.id == task.leadId)
      .firstOrNull;
  // The row leaves the list with the change, and the app stays.
  final app = Navigator.of(context, rootNavigator: true).context;
  final done = await changes.finishTask(
    task,
    leadIsOpen: lead != null && (lead.isNew || lead.stage.isOpen),
  );
  if (!app.mounted) return;
  final next = done.next;
  final messenger = context.mounted ? context : app;
  if (!messenger.mounted) return;
  showTapishSnack(
    messenger,
    next == null ? s.taskDone : s.nextStepNow(next.title),
    action: s.undo,
    onAction: done.undo,
  );
  if (done.asks && lead != null) await askNextStep(app, changes, lead);
}

enum _Next { followUp, call, proposal, wait, other }

/// TASK-03.
Future<void> askNextStep(
  BuildContext context,
  CrmChanges changes,
  MyLead lead,
) async {
  final s = Strings.of(context);
  final name = clientOf(lead);
  final choice = await showTapishDialog<_Next>(
    context,
    (context) => TapishDialog(
      title: s.askNextStep(lead.title),
      actions: const [],
      child: Column(
        children: [
          for (final (choice, words) in [
            (_Next.followUp, s.followUpThree),
            (_Next.call, s.callThem),
            (_Next.proposal, s.sendAProposal),
            (_Next.wait, s.waitReply),
            (_Next.other, s.somethingElse),
            (null, s.noNextStep),
          ])
            MenuRow(
              label: words,
              onPressed: () => Navigator.pop(context, choice),
            ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == _Next.other) {
    await showTaskForm(context, leadId: lead.id, nextStep: true);
    return;
  }
  final today = dayOf(DateTime.now());
  DateTime inDays(int n) => DateTime(today.year, today.month, today.day + n);
  final day = switch (choice) {
    _Next.followUp => inDays(3),
    _Next.wait => await pickDay(context, s.waitReply, selected: inDays(3)),
    _ => inDays(1),
  };
  if (day == null) return;
  await changes.addTask({
    'title': switch (choice) {
      _Next.followUp => s.taskFollowUp(name),
      _Next.call => s.taskCall(name),
      _Next.proposal => s.taskProposal(name),
      _ => s.taskCheckReply(name),
    },
    'lead_id': lead.id,
    'due_on': dayText(day),
    if (choice != _Next.wait) 'due_at': '10:00',
    'next_step': true,
  });
}

enum _TaskAction { mark, today, tomorrow, nextWeek, pick, edit, delete }

/// One task: a box to tick, what it is about, when it is due, and a menu.
class TaskTile extends ConsumerWidget {
  const TaskTile(this.task, {super.key, this.showRecord = true});

  final Task task;

  /// Off where every task belongs to the open record.
  final bool showRecord;

  Future<void> _menu(BuildContext context, WidgetRef ref, MyLead? lead) async {
    final s = Strings.of(context);
    final goesOn = lead != null && (lead.isNew || lead.stage.isOpen);
    final action = await showTapishDialog<_TaskAction>(
      context,
      (context) => TapishDialog(
        title: task.title,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          children: [
            for (final (action, words, icon) in [
              if (goesOn && task.open && !task.marked)
                (_TaskAction.mark, s.makeNextStep, TapishIcons.flag),
              if (task.open) ...[
                (_TaskAction.today, s.today, TapishIcons.today),
                (_TaskAction.tomorrow, s.tomorrow, TapishIcons.arrowEnd),
                (_TaskAction.nextWeek, s.nextWeek, TapishIcons.calendar),
                (_TaskAction.pick, s.pickDate, TapishIcons.calendar),
              ],
              (_TaskAction.edit, s.editTask, TapishIcons.edit),
              (_TaskAction.delete, s.deleteTask, TapishIcons.trash),
            ])
              MenuRow(
                label: words,
                icon: icon,
                detail: action == _TaskAction.today ? s.changeDate : null,
                onPressed: () => Navigator.pop(context, action),
              ),
          ],
        ),
      ),
    );
    final changes = ref.read(crmChangesProvider);
    if (action == null || changes == null || !context.mounted) return;
    final today = dayOf(DateTime.now());
    Future<void> due(int days) => changes.editTask(task, {
      'due_on': dayText(DateTime(today.year, today.month, today.day + days)),
    });
    switch (action) {
      case _TaskAction.mark:
        await changes.editTask(task, {'next_step': true});
      case _TaskAction.today:
        await due(0);
      case _TaskAction.tomorrow:
        await due(1);
      case _TaskAction.nextWeek:
        await due(7);
      case _TaskAction.pick:
        final day = await pickDay(context, s.dueDate, selected: task.day);
        if (day != null) await changes.editTask(task, {'due_on': dayText(day)});
      case _TaskAction.edit:
        await showTaskForm(context, task: task);
      case _TaskAction.delete:
        final undo = await changes.removeTask(task);
        if (context.mounted) {
          showTapishSnack(
            context,
            s.taskDeleted,
            action: s.undo,
            onAction: undo,
          );
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final lead = (ref.watch(myLeadsProvider).value ?? const <MyLead>[])
        .where((l) => l.id == task.leadId)
        .firstOrNull;
    final client = (ref.watch(clientsProvider).value ?? const <Client>[])
        .where((c) => c.id == task.clientId)
        .firstOrNull;
    final overdue = task.isOverdue(now);
    final due = dueWords(s, f, task, now);
    final record = lead?.title ?? client?.name;
    final person = ref.watch(teammatesProvider).isEmpty
        ? null
        : assignedName(s, ref.watch(teamProvider).value, task.assignedTo);
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Pressable(
            button: false,
            checked: !task.open,
            label: s.taskSpoken(task.title, task.open ? s.notDone : s.done),
            onPressed: !task.open
                ? null
                : () => unawaited(finishTask(context, ref, task)),
            builder: (context, state) => SizedBox.square(
              dimension: TapishSize.touch,
              child: Center(
                child: Container(
                  width: TapishSize.check,
                  height: TapishSize.check,
                  decoration: BoxDecoration(
                    color: task.open ? c.surfaceRaised : c.inkDisabled,
                    border: Border.all(
                      color: state.hover ? c.ink : c.ruleStrong,
                    ),
                    borderRadius: BorderRadius.circular(TapishRadius.xs),
                  ),
                  child: task.open
                      ? null
                      : TapishIcon(
                          TapishIcons.glyphCheck,
                          size: TapishSize.glyph,
                          color: c.onInk,
                        ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s1,
                children: [
                  Text(
                    task.title,
                    style: TapishType.body.copyWith(
                      color: task.open ? c.ink : c.ink3,
                    ),
                  ),
                  if (showRecord && record != null)
                    InkLine(
                      text: record,
                      onPressed: () => context.go(
                        lead != null
                            ? Routes.myLead(lead.id)
                            : Routes.client(client!.id),
                      ),
                    ),
                  Wrap(
                    spacing: TapishSpace.s2,
                    runSpacing: TapishSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!task.open)
                        Text(
                          task.cancelled
                              ? (task.fields['cancelled'] == 'booking'
                                    ? s.taskMeetingOff
                                    : s.taskCancelled)
                              : s.doneAgo(
                                  f.age(s, now.difference(task.doneAt!)),
                                ),
                          style: TapishType.bodySm.copyWith(color: c.ink3),
                        )
                      else if (due != null)
                        TabularText(
                          due,
                          style: TapishType.bodySm.copyWith(color: c.ink2),
                        ),
                      if (overdue) OverdueFlag(overdueWords(s, task, now)),
                      if (task.open && task.marked)
                        _Mark(TapishIcons.flag, s.nextStep),
                      if (task.repeat != null)
                        _Mark(TapishIcons.sync, s.repeats),
                      if (person != null) _Mark(TapishIcons.user, person),
                      if (task.waiting) const WaitingTag(),
                    ],
                  ),
                ],
              ),
            ),
          ),
          TapishIconButton(
            icon: TapishIcons.more,
            label: s.moreFor(task.title),
            onPressed: () => _menu(context, ref, lead),
          ),
        ],
      ),
    );
  }
}

/// A quiet link in a line of text.
class InkLine extends StatelessWidget {
  const InkLine({required this.text, required this.onPressed, super.key});

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: onPressed,
      minTarget: false,
      radius: TapishRadius.xs,
      builder: (context, state) => Text(
        text,
        style: TapishType.bodySm.copyWith(
          color: c.ink2,
          decoration: TextDecoration.underline,
          decorationColor: state.hover ? c.ink2 : c.ruleStrong,
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.icon, this.text);

  final TapishIconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: TapishSpace.s1,
      children: [
        TapishIcon(icon, size: TapishSize.iconSm, color: c.ink3),
        Flexible(
          child: Text(text, style: TapishType.caption.copyWith(color: c.ink2)),
        ),
      ],
    );
  }
}

/// TASK-04: the tasks of one lead or client.
class TasksPanel extends ConsumerStatefulWidget {
  const TasksPanel({super.key, this.lead, this.clientId, this.projectId});

  final MyLead? lead;
  final String? clientId;

  /// Only the tasks of this project.
  final String? projectId;

  @override
  ConsumerState<TasksPanel> createState() => _TasksPanelState();
}

class _TasksPanelState extends ConsumerState<TasksPanel> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final lead = widget.lead;
    final all = [
      for (final task in ref.watch(tasksProvider).value ?? const <Task>[])
        if (widget.projectId != null
            ? task.projectId == widget.projectId
            : lead == null
            ? task.clientId == widget.clientId
            : task.leadId == lead.id)
          task,
    ];
    final open = all.where((t) => t.open).toList()
      ..sort(
        (a, b) => a.marked != b.marked ? (a.marked ? -1 : 1) : Task.byDue(a, b),
      );
    final done = all.where((t) => !t.open).toList()
      ..sort((a, b) => b.doneAt!.compareTo(a.doneAt!));
    final asks =
        lead != null && open.isEmpty && (lead.isNew || lead.stage.isOpen);
    final ready = ref.watch(crmChangesProvider) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Overline(s.tasks, color: c.ink)),
        const SizedBox(height: TapishSpace.s2),
        if (open.isEmpty)
          Text(
            asks ? s.noNextStepAsk : s.noTasksHere,
            style: TapishType.body.copyWith(color: c.ink2),
          ),
        for (final task in open)
          TaskTile(task, key: ValueKey(task.id), showRecord: false),
        const SizedBox(height: TapishSpace.s2),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: asks ? s.setNextStep : s.addTask,
              icon: TapishIcons.plus,
              kind: ButtonKind.secondary,
              onPressed: !ready
                  ? null
                  : () => showTaskForm(
                      context,
                      leadId: lead?.id,
                      clientId: widget.clientId,
                      projectId: widget.projectId,
                      nextStep: asks,
                    ),
            ),
            if (done.isNotEmpty)
              PickChip(
                text: '${s.showDone} (${done.length})',
                selected: _done,
                onPressed: () => setState(() => _done = !_done),
              ),
          ],
        ),
        if (_done)
          for (final task in done)
            TaskTile(task, key: ValueKey(task.id), showRecord: false),
      ],
    );
  }
}
