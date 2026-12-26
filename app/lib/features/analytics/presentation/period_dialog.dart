import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/analytics/presentation/report_words.dart';
import 'package:tapish/features/analytics/presentation/reports.dart';
import 'package:tapish/features/crm/presentation/task_form.dart' show DateField;
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum FilterKind {
  source,
  origin,
  band,
  skill,
  client,
  member;

  String word(Strings s) => switch (this) {
    source => s.filterSource,
    origin => s.filterOrigin,
    band => s.filterBand,
    skill => s.filterSkill,
    client => s.filterClient,
    member => s.filterMember,
  };

  Set<String> of(Filters f) => switch (this) {
    source => f.sources,
    origin => f.origins,
    band => f.bands,
    skill => f.skills,
    client => f.clients,
    member => f.members,
  };

  Filters put(Filters f, Set<String> values) => Filters(
    sources: this == source ? values : f.sources,
    origins: this == origin ? values : f.origins,
    bands: this == band ? values : f.bands,
    skills: this == skill ? values : f.skills,
    clients: this == client ? values : f.clients,
    members: this == member ? values : f.members,
  );
}

/// What each filter can be, with its name for people.
@immutable
class FilterNames {
  const FilterNames(this.options);

  factory FilterNames.of(BuildContext context, WidgetRef ref, Books books) {
    final s = Strings.of(context);
    final team = ref.watch(teamProvider).value;
    final people = team != null && team.onTeam && team.people.length > 1
        ? team.people
        : const <Never>[];
    Map<String, String> sorted(Map<String, String> all) => Map.fromEntries(
      all.entries.toList()..sort(
        (a, b) => a.value.toLowerCase().compareTo(b.value.toLowerCase()),
      ),
    );
    return FilterNames({
      FilterKind.source: {
        for (final source in usedSources(books))
          source.name: sourceWord(s, source),
      },
      FilterKind.origin: sorted({
        for (final l in books.leads) l.origin: originWord(s, l.origin),
      }),
      FilterKind.band: {
        for (final band in HeatBand.values.reversed) band.name: band.word(s),
      },
      FilterKind.skill: sorted({
        for (final l in books.leads)
          for (final skill in l.skills) skill: skill,
      }),
      FilterKind.client: sorted({
        for (final client in books.clients) client.id: client.name,
      }),
      FilterKind.member: {
        for (final person in people)
          person.id: person.name.isEmpty ? person.email ?? '' : person.name,
        if (people.isNotEmpty) '': s.teamNobody,
      },
    });
  }

  final Map<FilterKind, Map<String, String>> options;

  String word(FilterKind kind, String value) => options[kind]?[value] ?? value;
}

/// ANA-07. Gives back the view to show, or null when nothing was chosen.
Future<ReportView?> showPeriod(
  BuildContext context,
  ReportView view,
  Set<FilterKind> kinds,
  FilterNames names,
) => showTapishDialog<ReportView>(
  context,
  (_) => _PeriodDialog(view, kinds, names),
);

class _PeriodDialog extends StatefulWidget {
  const _PeriodDialog(this.view, this.kinds, this.names);

  final ReportView view;
  final Set<FilterKind> kinds;
  final FilterNames names;

  @override
  State<_PeriodDialog> createState() => _PeriodDialogState();
}

class _PeriodDialogState extends State<_PeriodDialog> {
  late RangeKind _kind = widget.view.kind;
  late CompareWith _compare = widget.view.compare;
  late Filters _filters = widget.view.filters;
  late DateTime? _from = widget.view.chosen?.from;
  late DateTime? _to = widget.view.chosen?.to;

  bool get _custom => _kind == RangeKind.custom;
  bool get _ready => !_custom || (_from != null && _to != null);
  Period get _chosen => ReportView.inOrder(_from!, _to!);
  bool get _tooLong =>
      _custom &&
      _ready &&
      !_chosen.to.isBefore(plusYears(_chosen.from, maxYears));

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final forecast = widget.view.report == Report.forecast;
    return TapishDialog(
      title: forecast ? s.filterClient : s.rangeTitle,
      actions: [
        TapishButton(
          label: s.rangeReset,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(
            context,
            ReportView(
              report: widget.view.report,
              group: widget.view.group,
              currency: widget.view.currency,
              days: widget.view.days,
            ),
          ),
        ),
        TapishButton(
          label: s.showResults,
          onPressed: _ready && !_tooLong
              ? () => Navigator.pop(
                  context,
                  widget.view.but(
                    kind: _kind,
                    chosen: _custom ? _chosen : null,
                    compare: _compare,
                    filters: _filters,
                  ),
                )
              : null,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          if (!forecast) ...[
            ChoiceField<RangeKind>(
              label: s.rangeLabel,
              value: _kind,
              options: {
                for (final kind in RangeKind.values) kind: rangeWord(s, kind),
              },
              onPicked: (kind) => setState(() => _kind = kind),
            ),
            if (_custom) ...[
              DateField(
                label: s.rangeFrom,
                value: _from,
                needed: true,
                onChanged: (day) => setState(() => _from = day),
              ),
              DateField(
                label: s.rangeTo,
                value: _to,
                needed: true,
                onChanged: (day) => setState(() => _to = day),
              ),
              if (_tooLong)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    s.rangeTooLong,
                    style: TapishType.bodySm.copyWith(color: c.crimson),
                  ),
                ),
            ],
            ChoiceField<CompareWith>(
              label: s.compareLabel,
              value: _kind == RangeKind.allTime ? CompareWith.none : _compare,
              options: {
                for (final one in CompareWith.values) one: compareWord(s, one),
              },
              help: _kind == RangeKind.allTime ? s.allTimeAlone : null,
              onPicked: _kind == RangeKind.allTime
                  ? null
                  : (one) => setState(() => _compare = one),
            ),
          ],
          for (final kind in FilterKind.values)
            if (widget.kinds.contains(kind) &&
                widget.names.options[kind]!.length > 1)
              _filter(s, kind),
        ],
      ),
    );
  }

  Widget _filter(Strings s, FilterKind kind) {
    final chosen = kind.of(_filters);
    final options = widget.names.options[kind]!;
    void put(Set<String> values) =>
        setState(() => _filters = kind.put(_filters, values));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        // Each pick adds one; the chosen ones stand under the field.
        ChoiceField<String>(
          label: kind.word(s),
          value: null,
          unset: chosen.isEmpty ? s.filterAll : s.filterMore,
          searchLabel: options.length > 8 ? s.searchPapers : null,
          options: {
            for (final MapEntry(:key, :value) in options.entries)
              if (!chosen.contains(key)) key: value,
          },
          onPicked: chosen.length == options.length
              ? null
              : (value) => put({...chosen, value}),
        ),
        if (chosen.isNotEmpty)
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              for (final value in chosen)
                PickChip(
                  text: widget.names.word(kind, value),
                  removes: true,
                  spoken: s.removeFilter(widget.names.word(kind, value)),
                  onPressed: () => put({...chosen}..remove(value)),
                ),
            ],
          ),
      ],
    );
  }
}

/// The origins a cost can belong to.
Map<String, String> costOrigins(Strings s, Books books) => {
  '': s.originGeneral,
  for (final l in books.leads)
    if (l.origin.isNotEmpty) l.origin: originWord(s, l.origin),
  for (final cost in books.costs)
    if (cost.origin.isNotEmpty) cost.origin: originWord(s, cost.origin),
};
