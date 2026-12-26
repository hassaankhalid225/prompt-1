import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/papers_screen.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/projects/presentation/projects_screen.dart';
import 'package:tapish/features/projects/presentation/time_parts.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// TIME-01: the clock, and the time that was worked, by day.
class TimeScreen extends ConsumerStatefulWidget {
  const TimeScreen({super.key});

  @override
  ConsumerState<TimeScreen> createState() => _TimeScreenState();
}

class _TimeScreenState extends ConsumerState<TimeScreen> {
  final _note = TextEditingController();
  String? _project;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final loaded = ref.watch(timeProvider);
    final changes = ref.watch(projectChangesProvider);
    final running = ref.watch(runningProvider);
    final now = DateTime.now();
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final names = {for (final p in projects) p.id: p.name};
    final numbers = {
      for (final p in ref.watch(papersProvider).value ?? const <Paper>[])
        p.id: p.number ?? s.paperDraft,
    };
    final days = <DateTime, List<TimeEntry>>{};
    for (final e in loaded.value ?? const <TimeEntry>[]) {
      if (!e.running) (days[e.day] ??= []).add(e);
    }
    final order = days.keys.toList()..sort((a, b) => b.compareTo(a));
    Duration sum(Iterable<TimeEntry> all) =>
        all.fold(Duration.zero, (sum, e) => sum + e.length(now));
    final start = DateTime(
      now.year,
      now.month,
      now.day - (now.weekday - f.weekStart + 7) % 7,
    );
    final week = [
      for (final MapEntry(key: day, value: all) in days.entries)
        if (!day.isBefore(start)) ...all,
    ];
    return PlaceFrame(
      title: s.projectsPlace,
      tabs: projectTabs(s),
      at: Routes.time,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
          sliver: SliverToBoxAdapter(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: TapishLayout.readingWidth,
                ),
                child: loaded.hasError
                    ? StateMessage(
                        icon: TapishIcons.error,
                        title: s.couldNotLoad,
                        action: s.tryAgain,
                        onAction: () => ref.invalidate(timeProvider),
                      )
                    : !loaded.hasValue
                    ? ListSkeleton(label: s.startLoading)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: TapishSpace.s4,
                        children: [
                          TapishCard(
                            child: running != null
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    spacing: TapishSpace.s3,
                                    children: [
                                      TimeRow(
                                        running,
                                        project: names[running.projectId],
                                      ),
                                      Align(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: TapishButton(
                                          label: s.stopClock,
                                          icon: TapishIcons.stop,
                                          onPressed: changes?.stop,
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    spacing: TapishSpace.s3,
                                    children: [
                                      ChoiceField<String>(
                                        label: s.projectWord,
                                        value: _project ?? '',
                                        options: {
                                          '': s.noProject,
                                          for (final p in projects)
                                            if (!p.status.isOver) p.id: p.name,
                                        },
                                        onPicked: (id) => setState(
                                          () =>
                                              _project = id.isEmpty ? null : id,
                                        ),
                                      ),
                                      TapishField(
                                        label: s.workingOn,
                                        controller: _note,
                                        inputFormatters: [
                                          LengthLimitingTextInputFormatter(500),
                                        ],
                                      ),
                                      Wrap(
                                        spacing: TapishSpace.s2,
                                        runSpacing: TapishSpace.s2,
                                        children: [
                                          TapishButton(
                                            label: s.startClock,
                                            icon: TapishIcons.play,
                                            onPressed: changes == null
                                                ? null
                                                : () async {
                                                    await changes.start(
                                                      projectId: _project,
                                                      note: _note.text.trim(),
                                                    );
                                                    _note.clear();
                                                  },
                                          ),
                                          TapishButton(
                                            label: s.addTimeEntry,
                                            icon: TapishIcons.plus,
                                            kind: ButtonKind.secondary,
                                            onPressed: changes == null
                                                ? null
                                                : () => showTapishDialog<void>(
                                                    context,
                                                    (_) => TimeDialog(
                                                      projectId: _project,
                                                    ),
                                                  ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                          ),
                          Wrap(
                            spacing: TapishSpace.s8,
                            runSpacing: TapishSpace.s2,
                            children: [
                              for (final (name, all) in [
                                (s.thisWeek, week),
                                (
                                  s.notOnInvoice,
                                  [
                                    for (final all in days.values)
                                      for (final e in all)
                                        if (e.billable && e.paperId == null) e,
                                  ],
                                ),
                              ])
                                MergeSemantics(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Overline(name),
                                      TabularText(
                                        s.hoursOf(hoursText(sum(all))),
                                        style: TapishType.heading.copyWith(
                                          color: c.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          if (days.isEmpty)
                            Text(
                              s.timeNone,
                              style: TapishType.body.copyWith(color: c.ink2),
                            ),
                          for (final day in order.take(60))
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Overline(
                                          daysBetween(day, now) == 1
                                              ? s.yesterday
                                              : dayWords(s, f, day, now),
                                          color: c.ink,
                                        ),
                                      ),
                                      TabularText(
                                        hoursText(sum(days[day]!)),
                                        style: TapishType.body.copyWith(
                                          color: c.ink2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                for (final e
                                    in days[day]!..sort(
                                      (a, b) =>
                                          b.startedAt.compareTo(a.startedAt),
                                    ))
                                  TimeRow(
                                    e,
                                    key: ValueKey(e.id),
                                    project: names[e.projectId],
                                    billed: numbers[e.paperId],
                                  ),
                              ],
                            ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
