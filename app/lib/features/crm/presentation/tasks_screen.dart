import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/crm/presentation/task_tile.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/assigned.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// TASK-01.
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  final _title = TextEditingController();
  final _focus = FocusNode();
  bool _done = false;

  @override
  void dispose() {
    _title.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _add(CrmChanges changes) async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    setState(_title.clear);
    _focus.requestFocus();
    await changes.addTask({'title': title});
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final now = DateTime.now();
    final tasks = ref.watch(tasksProvider);
    final changes = ref.watch(crmChangesProvider);
    final mine = ref.watch(shownToMeProvider);
    final all = [
      for (final task in tasks.value ?? const <Task>[])
        if (mine(task.assignedTo)) task,
    ];
    final open = all.where((t) => t.open).toList()..sort(Task.byDue);
    final done = all.where((t) => !t.open).toList()
      ..sort((a, b) => b.doneAt!.compareTo(a.doneAt!));
    final groups = <TaskGroup, List<Task>>{};
    for (final task in open) {
      (groups[task.group(now)] ??= []).add(task);
    }
    Widget heading(String title, int count) => Padding(
      padding: const EdgeInsets.only(top: TapishSpace.s6),
      child: Semantics(
        header: true,
        child: Row(
          spacing: TapishSpace.s2,
          children: [
            Flexible(
              child: Text(
                title,
                style: TapishType.heading.copyWith(color: c.ink),
              ),
            ),
            CountBadge(count),
          ],
        ),
      ),
    );
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
      ),
      children: [
        ScreenHeader(
          title: s.tasks,
          backLabel: s.backToToday,
          onBack: () => context.go(Routes.today),
        ),
        Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: TapishLayout.readingWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (ref.watch(teammatesProvider).isNotEmpty)
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: TapishSpace.s3),
                        child: MineSwitch(),
                      ),
                    ),
                  TapishField(
                    label: s.addTask,
                    hint: s.quickTask,
                    showLabel: false,
                    icon: TapishIcons.plus,
                    controller: _title,
                    focusNode: _focus,
                    enabled: changes != null,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [LengthLimitingTextInputFormatter(200)],
                    keepsFocus: true,
                    onSubmitted: (_) => _add(changes!),
                  ),
                  const SizedBox(height: TapishSpace.s2),
                  Wrap(
                    spacing: TapishSpace.s2,
                    runSpacing: TapishSpace.s2,
                    children: [
                      TapishButton(
                        label: s.addTask,
                        icon: TapishIcons.plus,
                        kind: ButtonKind.secondary,
                        onPressed: changes == null
                            ? null
                            : () => showTaskForm(context),
                      ),
                      if (done.isNotEmpty)
                        PickChip(
                          text: '${s.showDone} (${done.length})',
                          selected: _done,
                          onPressed: () => setState(() => _done = !_done),
                        ),
                    ],
                  ),
                  if (tasks.hasError)
                    StateMessage(
                      icon: TapishIcons.error,
                      title: s.couldNotLoad,
                      action: s.tryAgain,
                      onAction: () => ref.invalidate(tasksProvider),
                    )
                  else if (!tasks.hasValue)
                    ListSkeleton(label: s.startLoading)
                  else if (open.isEmpty)
                    StateMessage(
                      icon: TapishIcons.check,
                      title: s.noTasksTitle,
                      text: s.noTasksText,
                    ),
                  for (final group in TaskGroup.values)
                    if (groups[group] case final rows?) ...[
                      heading(group.word(s), rows.length),
                      for (final task in rows)
                        TaskTile(task, key: ValueKey(task.id)),
                    ],
                  if (_done && done.isNotEmpty) ...[
                    heading(s.taskDone, done.length),
                    for (final task in done.take(100))
                      TaskTile(task, key: ValueKey(task.id)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
