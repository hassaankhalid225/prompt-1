import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/papers/presentation/papers_screen.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

Map<String, String> projectTabs(Strings s) => {
  Routes.projects: s.projectsPlace,
  Routes.time: s.timePlace,
};

extension ProjectWords on ProjectStatus {
  String word(Strings s) => switch (this) {
    ProjectStatus.active => s.projectActive,
    ProjectStatus.onHold => s.projectOnHold,
    ProjectStatus.completed => s.projectDone,
    ProjectStatus.cancelled => s.projectCancelled,
  };
}

/// PROJ-01.
class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final loaded = ref.watch(projectsProvider);
    final now = DateTime.now();
    final clients = {
      for (final c in ref.watch(clientsProvider).value ?? const <Client>[])
        c.id: c.name,
    };
    final tasks = ref.watch(tasksProvider).value ?? const <Task>[];
    final all = loaded.value ?? const <Project>[];
    final over = all.where((p) => p.status.isOver).length;
    final far = DateTime(9999);
    final shown = [
      for (final p in all)
        if (_over || !p.status.isOver) p,
    ]..sort((a, b) => (a.endsOn ?? far).compareTo(b.endsOn ?? far));
    void add() => context.go(Routes.newProject());
    return PlaceFrame(
      title: s.projectsPlace,
      tabs: projectTabs(s),
      at: Routes.projects,
      slivers: [
        SliverToBoxAdapter(
          child: loaded.hasError
              ? StateMessage(
                  icon: TapishIcons.error,
                  title: s.couldNotLoad,
                  action: s.tryAgain,
                  onAction: () => ref.invalidate(projectsProvider),
                )
              : !loaded.hasValue
              ? ListSkeleton(label: s.startLoading)
              : all.isEmpty
              ? StateMessage(
                  icon: TapishIcons.projects,
                  title: s.projectsNone,
                  text: s.projectsNoneText,
                  action: s.newProject,
                  onAction: add,
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TapishSpace.s4,
                    0,
                    TapishSpace.s4,
                    TapishSpace.s3,
                  ),
                  child: Wrap(
                    spacing: TapishSpace.s3,
                    runSpacing: TapishSpace.s3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TapishButton(
                        label: s.newProject,
                        icon: TapishIcons.plus,
                        onPressed: add,
                      ),
                      if (over > 0)
                        PickChip(
                          text: s.showOver(over),
                          selected: _over,
                          onPressed: () => setState(() => _over = !_over),
                        ),
                    ],
                  ),
                ),
        ),
        SliverList.builder(
          itemCount: shown.length,
          itemBuilder: (context, i) => _ProjectRow(
            shown[i],
            client: clients[shown[i].clientId],
            progress: shown[i].progress(tasks),
            now: now,
          ),
        ),
      ],
    );
  }
}

class _ProjectRow extends StatelessWidget {
  const _ProjectRow(
    this.project, {
    required this.client,
    required this.progress,
    required this.now,
  });

  final Project project;
  final String? client;
  final int? progress;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final late = project.isLate(now);
    return Pressable(
      onPressed: () => context.go(Routes.project(project.id)),
      minTarget: false,
      insetRing: true,
      builder: (context, state) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(TapishSpace.s4),
        decoration: BoxDecoration(
          color: stateLayer(c, state),
          border: Border(bottom: BorderSide(color: c.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1h,
          children: [
            Row(
              spacing: TapishSpace.s3,
              children: [
                Expanded(
                  child: Text(
                    project.name,
                    style: TapishType.headingSm.copyWith(color: c.ink),
                  ),
                ),
                if (project.budget case final budget?)
                  TabularText(
                    f.money(budget),
                    style: TapishType.headingSm.copyWith(color: c.ink),
                  ),
              ],
            ),
            Text(
              [
                ?client,
                project.status.word(s),
                if (project.endsOn case final day? when !late)
                  s.endsOnDay(f.day(day)),
              ].join(' · '),
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
            if (late) OverdueFlag(s.projectLate(f.day(project.endsOn!))),
            if (progress case final percent?)
              Row(
                spacing: TapishSpace.s3,
                children: [
                  SizedBox(
                    width: 180,
                    child: MeaningLine(value: percent / 100),
                  ),
                  Text(
                    '$percent%',
                    style: TapishType.bodySm.copyWith(color: c.ink2),
                  ),
                ],
              ),
            if (project.waiting) const WaitingTag(),
          ],
        ),
      ),
    );
  }
}

/// The projects of a client, on its page.
class ProjectsPanel extends ConsumerWidget {
  const ProjectsPanel({required this.clientId, super.key});

  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final projects = [
      for (final p in ref.watch(projectsProvider).value ?? const <Project>[])
        if (p.clientId == clientId) p,
    ]..sort((a, b) => a.status.index - b.status.index);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        Semantics(
          header: true,
          child: Overline(s.projectsPlace, color: context.colors.ink),
        ),
        for (final p in projects)
          MenuRow(
            label: p.name,
            icon: TapishIcons.projects,
            detail: [
              p.status.word(s),
              if (p.endsOn case final day?) s.endsOnDay(f.day(day)),
            ].join(' · '),
            onPressed: () => context.go(Routes.project(p.id)),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: s.newProject,
            icon: TapishIcons.plus,
            kind: ButtonKind.secondary,
            onPressed: () => context.go(Routes.newProject(client: clientId)),
          ),
        ),
      ],
    );
  }
}
