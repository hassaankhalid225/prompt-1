import 'dart:async';

import 'package:collection/collection.dart' show mergeSort;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/platform/app_keys.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/presentation/snooze.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/add_lead.dart';
import 'package:tapish/features/my_leads/presentation/lead_card.dart';
import 'package:tapish/features/my_leads/presentation/lead_form.dart';
import 'package:tapish/features/my_leads/presentation/lead_words.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/my_leads/presentation/paste_lead.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/scoring/presentation/score_words.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/sync/presentation/conflicts.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/assigned.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum LeadTask { read, edit, add, paste }

/// The leads of the signed-in person. The open lead, or a form, is beside the
/// list or in its place.
class MyLeadsScreen extends ConsumerStatefulWidget {
  const MyLeadsScreen({
    super.key,
    this.openId,
    this.task = LeadTask.read,
    this.shared,
  });

  final String? openId;
  final LeadTask task;

  /// A text from another app, for [LeadTask.paste].
  final String? shared;

  @override
  ConsumerState<MyLeadsScreen> createState() => _MyLeadsScreenState();
}

/// Leads that go on, that sleep, and that ended.
enum _Shelf { open, snoozed, closed }

class _MyLeadsScreenState extends ConsumerState<MyLeadsScreen> {
  final _search = TextEditingController();
  final GlobalKey _listKey = GlobalKey();
  HeatBand? _band;
  bool _newest = false;
  _Shelf _shelf = _Shelf.open;

  /// The leads of the list, in its order.
  List<String> _order = const [];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PlaceKeys(
    signs: {
      if (widget.task == LeadTask.read) ...{
        'j': () => _step(1),
        'k': () => _step(-1),
        if (widget.openId case final id?) ...{
          'd': () => context.go(Routes.proposal(id)),
          's': () => unawaited(_snooze(id)),
        },
      },
    },
    child: _screen(context),
  );

  void _step(int by) {
    if (_order.isEmpty) return;
    final at = _order.indexOf(widget.openId ?? '');
    final next = at < 0 ? 0 : (at + by).clamp(0, _order.length - 1);
    context.go(Routes.myLead(_order[next]));
  }

  Future<void> _snooze(String id) async {
    final lead = (ref.read(myLeadsProvider).value ?? const <MyLead>[])
        .where((l) => l.id == id)
        .firstOrNull;
    final sleeps = lead?.snoozedUntil?.isAfter(DateTime.now()) ?? false;
    if (lead == null || sleeps || !lead.isNew && !lead.stage.isOpen) return;
    if (ref.read(leadChangesProvider) == null) return;
    await snoozeLead(context, ref, lead);
  }

  Widget _screen(BuildContext context) {
    final s = Strings.of(context);
    final leads = ref.watch(myLeadsProvider);
    ref.watch(leadsLoadedProvider);
    if (!leads.hasValue) return _opening(s, failed: leads.hasError);
    final twoPane = WindowSize.of(context).twoPane;
    final list = KeyedSubtree(
      key: _listKey,
      child: _list(context, leads.requireValue),
    );
    final pane = _pane(s, leads.requireValue, twoPane: twoPane);
    if (twoPane) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: MediaQuery.sizeOf(context).width < 1000
                ? 360
                : TapishLayout.listPaneWidth,
            decoration: BoxDecoration(
              border: BorderDirectional(
                end: BorderSide(color: context.colors.rule),
              ),
            ),
            child: list,
          ),
          Expanded(child: pane ?? StateMessage(title: s.chooseItem)),
        ],
      );
    }
    return PopScope(
      canPop: pane == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.myLeads);
      },
      child: Stack(
        children: [
          // Kept alive under the open lead, so the list keeps its place.
          Offstage(offstage: pane != null, child: list),
          ?pane,
        ],
      ),
    );
  }

  Widget _opening(Strings s, {required bool failed}) {
    final workspace = ref.watch(myWorkspaceProvider);
    if (failed || (workspace.hasError && !workspace.isLoading)) {
      return StateMessage(
        icon: TapishIcons.error,
        title: s.couldNotLoad,
        action: s.tryAgain,
        onAction: () => ref
          ..invalidate(myWorkspaceProvider)
          ..invalidate(deviceProvider),
      );
    }
    return SingleChildScrollView(child: ListSkeleton(label: s.startLoading));
  }

  Widget? _pane(Strings s, List<MyLead> leads, {required bool twoPane}) {
    if (widget.task == LeadTask.add) return const LeadForm();
    if (widget.task == LeadTask.paste) return PasteLead(shared: widget.shared);
    final id = widget.openId;
    if (id == null) return null;
    final lead = leads.where((l) => l.id == id).firstOrNull;
    if (lead == null) {
      return ColoredBox(
        color: context.colors.bg,
        child: StateMessage(
          title: s.leadGone,
          action: s.backToLeads,
          onAction: () => context.go(Routes.myLeads),
        ),
      );
    }
    return widget.task == LeadTask.edit
        ? LeadForm(key: ValueKey('edit $id'), lead: lead)
        : MyLeadDetail(
            key: ValueKey(id),
            lead: lead,
            onBack: twoPane ? null : () => context.go(Routes.myLeads),
          );
  }

  Widget _list(BuildContext context, List<MyLead> every) {
    final s = Strings.of(context);
    final mine = ref.watch(shownToMeProvider);
    final all = [
      for (final lead in every)
        if (mine(lead.assignedTo)) lead,
    ];
    final online = ref.watch(onlineProvider).value ?? true;
    final basis = ref.watch(scoreBasisProvider);
    final scores = ref.watch(scoresProvider);
    LeadScore of(MyLead lead) => scores[lead.id] ?? basis.score(lead);
    final now = DateTime.now();
    _Shelf shelf(MyLead lead) => !lead.isNew && !lead.stage.isOpen
        ? _Shelf.closed
        : lead.snoozedUntil?.isAfter(now) ?? false
        ? _Shelf.snoozed
        : _Shelf.open;
    final sizes = {
      for (final at in _Shelf.values) at: all.where((l) => shelf(l) == at),
    };
    // A search looks everywhere.
    final typed = _search.text.trim();
    final found = [
      for (final lead in all)
        if (typed.isEmpty ? shelf(lead) == _shelf : lead.matches(typed))
          (lead, of(lead)),
    ];
    final counts = {
      for (final band in HeatBand.values)
        band: found.where((l) => HeatBand.of(l.$2.score) == band).length,
    };
    final shown = [
      for (final row in found)
        if (_band == null || HeatBand.of(row.$2.score) == _band) row,
    ];
    // The list comes newest first, which decides between equal scores.
    if (!_newest) mergeSort(shown, compare: (a, b) => b.$2.score - a.$2.score);
    _order = [for (final (lead, _) in shown) lead.id];
    // Until everything was here once, an empty list says nothing.
    final loaded = ref.watch(leadsLoadedProvider).value ?? false;
    final loading =
        !loaded &&
        online &&
        switch (ref.watch(syncStatusProvider).phase) {
          SyncPhase.idle || SyncPhase.syncing => true,
          _ => false,
        };
    void add() => showAddLead(context);
    final order = _newest ? s.sortNewest : s.sortScore;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ScreenHeader(
            title: s.leads,
            subtitle: all.isEmpty
                ? null
                : s.leadCount(sizes[_Shelf.open]!.length),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
          sliver: SliverToBoxAdapter(
            child: ConflictsLine(besides: widget.openId),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TapishSpace.s3,
              children: [
                if (!online)
                  TapishBanner(
                    kind: BannerKind.offline,
                    title: s.offlineNow,
                    text: s.offlineText,
                  ),
                if (ref.watch(waysProvider).value?.held.length ?? 0
                    case final held when held > 0)
                  MenuRow(
                    label: s.heldToCheck(held),
                    icon: TapishIcons.hourglass,
                    onPressed: () => context.go(Routes.heldItems),
                  ),
                if (ref.watch(boardsProvider).value?.suggestions.length ?? 0
                    case final n when n > 0)
                  MenuRow(
                    label: s.suggestionsLine(n),
                    icon: TapishIcons.search,
                    onPressed: () => context.go(Routes.suggestions),
                  ),
                if (ref.watch(teammatesProvider).isNotEmpty) const MineSwitch(),
                if (all.isNotEmpty) ...[
                  TapishButton(
                    label: s.addLead,
                    icon: TapishIcons.plus,
                    onPressed: add,
                  ),
                  TapishField(
                    label: s.searchLeads,
                    hint: s.searchLeads,
                    showLabel: false,
                    icon: TapishIcons.search,
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                  ),
                  if (typed.isEmpty &&
                      (sizes[_Shelf.snoozed]!.isNotEmpty ||
                          sizes[_Shelf.closed]!.isNotEmpty))
                    TapishSegmented<_Shelf>(
                      options: {
                        _Shelf.open: s.shelfOpen(sizes[_Shelf.open]!.length),
                        _Shelf.snoozed: s.shelfSnoozed(
                          sizes[_Shelf.snoozed]!.length,
                        ),
                        _Shelf.closed: s.shelfClosed(
                          sizes[_Shelf.closed]!.length,
                        ),
                      },
                      value: _shelf,
                      onChanged: (shelf) => setState(() => _shelf = shelf),
                    ),
                  BandFilter(
                    counts: counts,
                    value: _band,
                    onChanged: (band) => setState(() => _band = band),
                  ),
                  WordChip(
                    text: order,
                    spoken: s.sortIs(order),
                    icon: TapishIcons.sort,
                    onPressed: () => setState(() => _newest = !_newest),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (all.isEmpty && loading)
          SliverToBoxAdapter(child: ListSkeleton(label: s.startLoading))
        else if (all.isEmpty)
          SliverToBoxAdapter(
            child: StateMessage(
              icon: TapishIcons.leads,
              title: loaded ? s.noLeadsTitle : s.notLoadedTitle,
              text: loaded ? s.noLeadsText : s.notLoadedText,
              action: s.addLead,
              onAction: add,
            ),
          )
        else if (found.isEmpty && typed.isEmpty)
          SliverToBoxAdapter(
            child: StateMessage(
              title: switch (_shelf) {
                _Shelf.open => s.noOpenLeads,
                _Shelf.snoozed => s.noSnoozed,
                _Shelf.closed => s.noClosed,
              },
            ),
          )
        else if (shown.isEmpty)
          SliverToBoxAdapter(
            child: StateMessage(
              title: s.noMatch,
              action: _band == null ? s.clearSearch : s.clearFilters,
              onAction: () => setState(() {
                _search.clear();
                _band = null;
              }),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.only(top: TapishSpace.s3),
            sliver: SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (context, i) => LeadRow(
                lead: shown[i].$1,
                score: shown[i].$2,
                rules: basis.rules,
                selected: shown[i].$1.id == widget.openId,
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s4,
          ),
        ),
      ],
    );
  }
}

/// One lead in a list, with its score and the top reason for it.
class LeadRow extends ConsumerWidget {
  const LeadRow({
    required this.lead,
    required this.score,
    required this.rules,
    required this.selected,
    super.key,
  });

  final MyLead lead;
  final LeadScore score;
  final ScoringRules rules;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final budget = lead.budget;
    final (reason, good, flag) = ScoreWords(s, f, lead.facts, score, rules).top;
    return LeadCard(
      title: lead.title,
      icon: lead.source.icon,
      line: [
        ?lead.clientName,
        ?lead.marketplace,
        // A board asks for its credit wherever its listing stands.
        if (lead.source == LeadSource.jobBoard && lead.via != null)
          s.suggestionVia(lead.via!),
        f.age(s, DateTime.now().difference(lead.addedAt)),
        if (ref.watch(teammatesProvider).isNotEmpty)
          ?assignedName(s, ref.watch(teamProvider).value, lead.assignedTo),
      ].join(' · '),
      value: budget == null ? s.valueUnknown : budgetWords(s, f, budget),
      valueKnown: budget != null,
      score: score.score,
      selected: selected,
      onPressed: () => context.go(Routes.myLead(lead.id)),
      tags: [
        StageTag(lead.stage),
        ReasonTag(
          reason,
          sign: flag
              ? ReasonSign.flag
              : good
              ? ReasonSign.plus
              : ReasonSign.minus,
        ),
        if (lead.needsDetails)
          ReasonTag(s.needsDetails, sign: ReasonSign.minus),
        if (lead.waiting) const WaitingTag(),
      ],
    );
  }
}
