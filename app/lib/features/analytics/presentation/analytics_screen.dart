import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/analytics/data/analytics.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/figure.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/analytics/presentation/costs_dialog.dart';
import 'package:tapish/features/analytics/presentation/period_dialog.dart';
import 'package:tapish/features/analytics/presentation/report_words.dart';
import 'package:tapish/features/analytics/presentation/reports.dart';
import 'package:tapish/features/analytics/presentation/week_report.dart';
import 'package:tapish/features/crm/domain/task.dart' show dayText;
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/settings/data/export.dart';
import 'package:tapish/features/settings/presentation/data_screen.dart'
    show saveFileProvider;
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/support.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Which filters say something about a report. A filter that would change
/// nothing is not offered.
Set<FilterKind> filtersOf(Report report) => switch (report) {
  Report.overview || Report.leads => FilterKind.values.toSet(),
  Report.proposals ||
  Report.money ||
  Report.time => {FilterKind.client, FilterKind.member},
  Report.team => {FilterKind.client},
  Report.forecast => {FilterKind.client},
  Report.done || Report.week => {},
};

/// ANA-01 to ANA-06, ANA-10 and ANA-11: one place, one period, one report.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen(this.view, {super.key, this.showCosts = false});

  final ReportView view;

  /// Opens the costs above the report.
  final bool showCosts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final books = ref.watch(booksProvider);
    final team = ref.watch(teamProvider).value;
    final reports = [
      for (final report in Report.values)
        if (switch (report) {
          Report.team => team?.onTeam ?? false,
          Report.week => ref.watch(featureProvider(Feature.weeklySummary)),
          _ => true,
        })
          report,
    ];
    final report = reports.contains(view.report)
        ? view.report
        : Report.overview;
    final shown = view.but(report: report);
    void go(ReportView next) => context.go(next.path);

    return _Costs(
      open: showCosts,
      child: CustomScrollView(
        key: PageStorageKey(report),
        slivers: [
          SliverToBoxAdapter(child: ScreenHeader(title: s.analytics)),
          SliverConstrainedCrossAxis(
            maxExtent: 960,
            sliver: SliverPadding(
              padding: EdgeInsets.fromLTRB(
                TapishSpace.s4,
                0,
                TapishSpace.s4,
                MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
              ),
              sliver: switch (books) {
                AsyncValue(:final value?) => SliverList.list(
                  children: [
                    Wrap(
                      spacing: TapishSpace.s2,
                      runSpacing: TapishSpace.s2,
                      children: [
                        for (final one in reports)
                          PickChip(
                            text: reportWord(s, one),
                            selected: one == report,
                            onPressed: () => go(shown.but(report: one)),
                          ),
                      ],
                    ),
                    const SizedBox(height: TapishSpace.s4),
                    if (report == Report.week)
                      WeekReport(view: shown, books: value)
                    else
                      _Report(view: shown, all: value, go: go),
                  ],
                ),
                AsyncValue(hasError: true) => SliverToBoxAdapter(
                  child: StateMessage(
                    icon: TapishIcons.analytics,
                    title: s.reportsFailed,
                    text: s.reportsFailedText,
                    action: s.tryAgain,
                    onAction: () => ref.invalidate(booksProvider),
                  ),
                ),
                _ => SliverToBoxAdapter(
                  child: ListSkeleton(label: s.startLoading),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens ANA-12 when its address is opened, and leaves the address with it.
class _Costs extends StatefulWidget {
  const _Costs({required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  State<_Costs> createState() => _CostsState();
}

class _CostsState extends State<_Costs> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _show();
  }

  @override
  void didUpdateWidget(_Costs old) {
    super.didUpdateWidget(old);
    // Only an address that is opened again opens the costs again, not a
    // change of the records while this one is being left.
    if (!widget.open) _shown = false;
    _show();
  }

  void _show() {
    if (!widget.open || _shown) return;
    _shown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showCosts(context);
      if (mounted && widget.open) {
        context.go(const ReportView(report: Report.leads).path);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Report extends ConsumerWidget {
  const _Report({required this.view, required this.all, required this.go});

  final ReportView view;
  final Books all;
  final void Function(ReportView view) go;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    final workspace = ref.watch(myWorkspaceProvider).requireValue;
    final team = ref.watch(teamProvider).value;
    final kinds = filtersOf(view.report);
    // A filter that this report does not use is kept for the others.
    final filters = Filters(
      sources: kinds.contains(FilterKind.source) ? view.filters.sources : {},
      origins: kinds.contains(FilterKind.origin) ? view.filters.origins : {},
      bands: kinds.contains(FilterKind.band) ? view.filters.bands : {},
      skills: kinds.contains(FilterKind.skill) ? view.filters.skills : {},
      clients: kinds.contains(FilterKind.client) ? view.filters.clients : {},
      members: kinds.contains(FilterKind.member) ? view.filters.members : {},
    );
    final period = periodOf(
      view.kind,
      all.today,
      first: all.firstDay,
      chosen: view.chosen,
    );
    final before = comparedWith(period, view.kind, view.compare);
    final page = ReportMaker(
      context: context,
      view: view,
      books: all.where(filters),
      period: period,
      before: before,
      currency: workspace.currency,
      go: go,
      manages: workspace.manages,
      showTeamLine: team != null && !team.onTeam && team.role.manages,
      people: team?.people ?? const [],
      me: ref.watch(meProvider),
    ).make();
    final forecast = view.report == Report.forecast;
    final names = FilterNames.of(context, ref, all);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s6,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s2,
          children: [
            Wrap(
              spacing: TapishSpace.s2,
              runSpacing: TapishSpace.s2,
              children: [
                TapishButton(
                  label: forecast ? s.filterClient : rangeWord(s, view.kind),
                  icon: forecast ? TapishIcons.filter : TapishIcons.calendar,
                  kind: ButtonKind.secondary,
                  onPressed: () async {
                    final next = await showPeriod(context, view, kinds, names);
                    if (next != null) go(next);
                  },
                ),
                TapishButton(
                  label: s.export,
                  kind: ButtonKind.secondary,
                  icon: TapishIcons.download,
                  onPressed: page.tables.isEmpty && page.records == null
                      ? null
                      : () => _export(
                          context,
                          ref,
                          page,
                          period,
                          records: workspace.manages,
                        ),
                ),
              ],
            ),
            if (!forecast) ...[
              Text(
                s.rangeDates(f.day(period.from), f.day(period.to)),
                style: TapishType.label.copyWith(color: c.ink),
              ),
              Text(
                [
                  if (before == null)
                    s.notCompared
                  else
                    s.comparedWith(f.day(before.from), f.day(before.to)),
                  s.countedIn(workspace.timeZone),
                ].join(' · '),
                style: small,
              ),
            ],
            if (filters.count > 0)
              Wrap(
                spacing: TapishSpace.s2,
                runSpacing: TapishSpace.s2,
                children: [
                  for (final kind in kinds)
                    for (final value in kind.of(filters))
                      PickChip(
                        text: s.filterIs(kind.word(s), names.word(kind, value)),
                        removes: true,
                        spoken: s.removeFilter(names.word(kind, value)),
                        onPressed: () => go(
                          view.but(
                            filters: kind.put(
                              view.filters,
                              {...kind.of(view.filters)}..remove(value),
                            ),
                          ),
                        ),
                      ),
                ],
              ),
          ],
        ),
        ...page.parts,
      ],
    );
  }

  /// ANA-09.
  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    ReportPage page,
    Period period, {
    required bool records,
  }) async {
    final s = Strings.of(context);
    final save = ref.read(saveFileProvider);
    final demo = ref.read(demoProvider);
    final names = {for (final c in all.clients) c.id: c.name};
    final behind = page.records;
    // One row for each record is a copy of the books: for managers.
    final files = {
      for (final table in page.tables) table.title: (table.id, table.file),
      if (records && behind != null && behind.refs.isNotEmpty)
        s.exportRecords: (
          '${view.report.name}-records',
          recordRows(behind, all, names),
        ),
    };
    final picked = await showTapishDialog<String>(
      context,
      (_) => _ExportDialog({
        for (final MapEntry(:key, :value) in files.entries)
          key: value.$2.length,
      }),
    );
    if (picked == null) return;
    final (id, rows) = files[picked]!;
    await save(
      '${demo ? 'tapish-sample' : 'tapish'}-$id-'
          '${dayText(period.from)}_${dayText(period.to)}.csv',
      Uint8List.fromList(utf8.encode(Export.csv(rows))),
      'text/csv',
    );
    if (context.mounted) showTapishSnack(context, s.exportDone);
  }
}

/// The records behind a report, one row for each.
List<Map<String, Object?>> recordRows(
  Figure figure,
  Books books,
  Map<String, String> clients,
) {
  final leads = {for (final l in books.leads) l.lead.id: l};
  final papers = {for (final p in books.papers) p.id: p};
  String? day(DateTime? at) => at == null ? null : dayText(books.dayOf(at));
  return [
    for (final ref in figure.refs)
      {
        'title': ref.title,
        'day': ref.day == null ? null : dayText(ref.day!),
        if (leads[ref.id] case final l?) ...{
          'client': clients[l.lead.clientId],
          'source': l.lead.source.name,
          'origin': l.origin,
          'stage': l.lead.stage.name,
          'score': l.score,
          'captured': day(l.lead.addedAt),
          'first_contact': day(l.lead.contactedAt),
          'reply': day(l.lead.repliedAt),
        },
        if (papers[ref.id] case final p?) ...{
          'client': clients[p.clientId],
          'number': p.number,
          'status': p.status.name,
        },
        if (ref.money case final money?) ...{
          'amount': fileValue(PerOne(const [], value: money)),
        },
        if (ref.time case final time?) 'minutes': time.inMinutes,
      },
  ];
}

class _ExportDialog extends StatefulWidget {
  const _ExportDialog(this.files);

  /// The rows of each file.
  final Map<String, int> files;

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  late String _file = widget.files.keys.first;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.exportTitle,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.export,
          onPressed: () => Navigator.pop(context, _file),
        ),
      ],
      child: ChoiceField<String>(
        label: s.exportWhat,
        value: _file,
        options: {for (final name in widget.files.keys) name: name},
        help: s.exportRows(widget.files[_file]!),
        onPicked: (file) => setState(() => _file = file),
      ),
    );
  }
}
