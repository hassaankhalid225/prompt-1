import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/task_tile.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/content_editor.dart';
import 'package:tapish/features/papers/presentation/paper_editor.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/papers/presentation/papers_screen.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/projects/presentation/project_form.dart';
import 'package:tapish/features/projects/presentation/projects_screen.dart';
import 'package:tapish/features/projects/presentation/time_parts.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PROJ-02: the work, its parts, its time and its money.
class ProjectDetail extends ConsumerWidget {
  const ProjectDetail(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final all = ref.watch(projectsProvider);
    final p = all.value?.where((p) => p.id == id).firstOrNull;
    if (p == null) {
      return PaperPage(
        title: s.projectWord,
        back: Routes.projects,
        main: [
          if (all.hasValue)
            StateMessage(icon: TapishIcons.projects, title: s.projectGone)
          else
            ListSkeleton(label: s.startLoading),
        ],
      );
    }
    final now = DateTime.now();
    final changes = ref.watch(projectChangesProvider);
    final client = (ref.watch(clientsProvider).value ?? const <Client>[])
        .where((c) => c.id == p.clientId)
        .firstOrNull;
    final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
    final papers = [
      for (final x in ref.watch(papersProvider).value ?? const <Paper>[])
        if (x.projectId == p.id || x.id == p.paperId) x,
    ]..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    final time = [
      for (final e in ref.watch(timeProvider).value ?? const <TimeEntry>[])
        if (e.projectId == p.id) e,
    ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final running = time.any((e) => e.running);
    final worked = time.fold(Duration.zero, (sum, e) => sum + e.length(now));
    final open = time.where(
      (e) => e.billable && !e.running && e.paperId == null,
    );
    final openTime = open.fold(Duration.zero, (sum, e) => sum + e.length(now));
    final invoices = papers.where((x) => x.takesPayment);
    final direct = client != null && client.marketplace == null;
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    final body = TapishType.body.copyWith(color: c.ink);

    Future<void> close() async {
      await changes!.edit(p.id, {'status': ProjectStatus.completed.name});
      if (!context.mounted) return;
      showTapishSnack(
        context,
        s.projectClosed,
        action: s.undo,
        onAction: () => changes.edit(p.id, {'status': p.status.name}),
      );
    }

    return PaperPage(
      title: p.name,
      back: Routes.projects,
      actions: [
        if (ref.watch(featureProvider(Feature.assistant)))
          TapishIconButton(
            icon: TapishIcons.assistant,
            label: s.astAsk,
            onPressed: () => context.go(Routes.askAbout('project', p.id)),
          ),
        TapishIconButton(
          icon: TapishIcons.edit,
          label: s.changeProjectTitle,
          onPressed: () => context.go(Routes.editProject(p.id)),
        ),
      ],
      main: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1,
          children: [
            Text(
              [
                ?client?.name,
                p.status.word(s),
                if (p.startsOn case final day?) s.startedOnDay(f.day(day)),
                if (p.endsOn case final day? when !p.isLate(now))
                  s.endsOnDay(f.day(day)),
              ].join(' · '),
              style: body,
            ),
            if (p.isLate(now)) OverdueFlag(s.projectLate(f.day(p.endsOn!))),
            if (p.progress(tasks) case final percent?)
              Row(
                spacing: TapishSpace.s3,
                children: [
                  Expanded(child: MeaningLine(value: percent / 100)),
                  Text('$percent%', style: small),
                ],
              ),
          ],
        ),
        Wrap(
          spacing: TapishSpace.s8,
          runSpacing: TapishSpace.s3,
          children: [
            if (p.budget case final budget?)
              MoneyFigure(s.budgetWord, [budget]),
            MoneyFigure(s.invoicedWord, totals(invoices.map((x) => x.amount))),
            MoneyFigure(
              s.paperPaid,
              totals(invoices.where((x) => x.paidMinor > 0).map((x) => x.paid)),
            ),
          ],
        ),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            if (running)
              TapishButton(
                label: s.stopClock,
                icon: TapishIcons.stop,
                onPressed: changes?.stop,
              )
            else if (!p.status.isOver)
              TapishButton(
                label: s.startClock,
                icon: TapishIcons.play,
                onPressed: changes == null
                    ? null
                    : () => changes.start(projectId: p.id),
              ),
            if (direct)
              TapishButton(
                label: s.newPaperOf(s.invoiceWord),
                icon: TapishIcons.receipt,
                kind: ButtonKind.secondary,
                onPressed: () => context.go(
                  Routes.newPaper(PaperKind.invoice, project: p.id),
                ),
              ),
            if (!p.status.isOver)
              TapishButton(
                label: s.closeProject,
                icon: TapishIcons.check,
                kind: ButtonKind.ghost,
                onPressed: changes == null ? null : close,
              ),
          ],
        ),
        if (p.notes.isNotEmpty) Text(p.notes, style: body),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s2,
          children: [
            DocHeading(s.milestonesTitle),
            if (p.milestones.isEmpty) Text(s.milestonesNone, style: small),
            for (final m in p.milestones)
              _MilestoneRow(
                p,
                m,
                paper: papers.where((x) => x.id == m.paperId).firstOrNull,
                canInvoice: direct,
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.addMilestone,
                icon: TapishIcons.plus,
                kind: ButtonKind.secondary,
                onPressed: changes == null || p.milestones.length >= 50
                    ? null
                    : () => showTapishDialog<void>(
                        context,
                        (_) => MilestoneDialog(p),
                      ),
              ),
            ),
          ],
        ),
        TasksPanel(clientId: p.clientId, projectId: p.id),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DocHeading(s.timePlace),
            Text(
              time.isEmpty
                  ? s.timeNone
                  : [
                      s.hoursWorked(hoursText(worked)),
                      if (openTime > Duration.zero)
                        s.hoursOpen(hoursText(openTime)),
                    ].join(' · '),
              style: small,
            ),
            for (final e in time.take(10))
              TimeRow(
                e,
                key: ValueKey(e.id),
                billed: papers
                    .where((x) => x.id == e.paperId)
                    .map((x) => x.number ?? s.paperDraft)
                    .firstOrNull,
              ),
            const SizedBox(height: TapishSpace.s2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.addTimeEntry,
                icon: TapishIcons.plus,
                kind: ButtonKind.secondary,
                onPressed: changes == null
                    ? null
                    : () => showTapishDialog<void>(
                        context,
                        (_) => TimeDialog(projectId: p.id),
                      ),
              ),
            ),
          ],
        ),
        if (papers.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DocHeading(s.documentsPlace),
              for (final x in papers)
                MenuRow(
                  label: x.title.isEmpty ? paperName(s, x) : x.title,
                  icon: x.kind.icon,
                  detail: [
                    x.number ?? x.kind.title(s),
                    x.status.word(s),
                    f.money(x.amount),
                  ].join(' · '),
                  onPressed: () => context.go(Routes.paper(x)),
                ),
            ],
          ),
      ],
    );
  }
}

class _MilestoneRow extends ConsumerWidget {
  const _MilestoneRow(
    this.project,
    this.milestone, {
    required this.paper,
    required this.canInvoice,
  });

  final Project project;
  final Milestone milestone;
  final Paper? paper;
  final bool canInvoice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final m = milestone;
    final changes = ref.watch(projectChangesProvider);
    final line = [
      if (m.minor != null && project.currency != null)
        f.money(Money(m.minor!, project.currency!)),
      if (m.doneAt case final at?)
        s.doneOnDay(f.day(at.toLocal()))
      else if (m.dueOn case final day?)
        s.dueOn(f.day(day)),
      if (paper case final paper?)
        s.onInvoice(
          '${paper.number ?? s.paperDraft} (${paper.status.word(s)})',
        ),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TapishCheck(
                label: m.name,
                value: m.doneAt != null,
                onChanged: changes == null
                    ? null
                    : (on) => changes.saveMilestone(project, {
                        ...m.json,
                        'done_at': on
                            ? DateTime.now().toUtc().toIso8601String()
                            : null,
                      }),
              ),
            ),
            TapishIconButton(
              icon: TapishIcons.edit,
              label: '${s.changeMilestone}: ${m.name}',
              onPressed: changes == null
                  ? null
                  : () => showTapishDialog<void>(
                      context,
                      (_) => MilestoneDialog(project, milestone: m),
                    ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: TapishSpace.s8),
          child: Wrap(
            spacing: TapishSpace.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (line.isNotEmpty)
                Text(line, style: TapishType.bodySm.copyWith(color: c.ink2)),
              if (canInvoice &&
                  paper == null &&
                  (m.minor ?? 0) > 0 &&
                  project.currency != null)
                TapishButton(
                  label: s.invoiceThis,
                  kind: ButtonKind.ghost,
                  onPressed: () => context.go(
                    Routes.newPaper(
                      PaperKind.invoice,
                      project: project.id,
                      milestone: m.id,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
