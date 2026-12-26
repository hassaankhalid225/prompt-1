import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/presentation/close_lead.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/deal_card.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/assigned.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PIPE-01: the leads from the first contact to the end, stage by stage.
class PipelineScreen extends ConsumerStatefulWidget {
  const PipelineScreen({super.key});

  @override
  ConsumerState<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends ConsumerState<PipelineScreen> {
  static const List<LeadStage> _stages = [
    LeadStage.contacted,
    LeadStage.proposalSent,
    LeadStage.negotiating,
    LeadStage.won,
    LeadStage.lost,
  ];

  final _search = TextEditingController();
  final _across = ScrollController();
  PipelineSort _sort = PipelineSort.nextStep;
  Attention? _attention;
  bool _snoozed = false;
  LeadStage _stage = LeadStage.contacted;

  /// The card that is moved with the keyboard, and the stage it is over.
  String? _held;
  LeadStage? _over;

  @override
  void dispose() {
    _search.dispose();
    _across.dispose();
    super.dispose();
  }

  void _say(String words) => SemanticsService.sendAnnouncement(
    View.of(context),
    words,
    Directionality.of(context),
  );

  KeyEventResult _key(KeyEvent event, Deal deal) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final s = Strings.of(context);
    final key = event.logicalKey;
    final lead = deal.lead;
    final held = _held == lead.id;
    int place(LeadStage stage) => _stages.indexOf(stage) + 1;
    if (!held) {
      if (key == LogicalKeyboardKey.keyM) {
        unawaited(chooseStage(context, ref, lead));
        return KeyEventResult.handled;
      }
      if (key != LogicalKeyboardKey.space) return KeyEventResult.ignored;
      setState(() {
        _held = lead.id;
        _over = lead.stage;
      });
      _say(
        s.pickedUp(
          lead.title,
          lead.stage.word(s),
          place(lead.stage),
          _stages.length,
        ),
      );
      return KeyEventResult.handled;
    }
    void drop() => setState(() => _held = _over = null);
    if (key == LogicalKeyboardKey.escape) {
      drop();
      _say(s.moveCancelled(lead.title, lead.stage.word(s)));
    } else if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.enter) {
      final to = _over!;
      drop();
      unawaited(moveLead(context, ref, lead, to));
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowLeft) {
      final step = key == LogicalKeyboardKey.arrowRight ? 1 : -1;
      final next = (_stages.indexOf(_over!) + step).clamp(
        0,
        _stages.length - 1,
      );
      setState(() => _over = _stages[next]);
      _say(s.overStage(_over!.word(s), next + 1, _stages.length));
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Future<void> _pickSort() async {
    final s = Strings.of(context);
    final sort = await showTapishDialog<PipelineSort>(
      context,
      (_) => ChoiceDialog<PipelineSort>(
        title: s.orderCards,
        options: {for (final sort in PipelineSort.values) sort: sort.word(s)},
      ),
    );
    if (sort != null && mounted) setState(() => _sort = sort);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final now = DateTime.now();
    final leads = ref.watch(myLeadsProvider);
    if (leads.hasError) {
      return StateMessage(
        icon: TapishIcons.error,
        title: s.couldNotLoad,
        action: s.tryAgain,
        onAction: () => ref.invalidate(myLeadsProvider),
      );
    }
    if (!leads.hasValue) {
      return SingleChildScrollView(child: ListSkeleton(label: s.startLoading));
    }
    final limit = ref.watch(myWorkspaceProvider).value?.quietDays ?? 7;
    final month = now.subtract(const Duration(days: 30));
    final mine = ref.watch(shownToMeProvider);
    final all = [
      for (final deal in ref.watch(dealsProvider))
        if (mine(deal.lead.assignedTo) &&
            (deal.lead.stage.isOpen ||
                ((deal.lead.stage == LeadStage.won ||
                        deal.lead.stage == LeadStage.lost) &&
                    deal.lead.stageAt.isAfter(month))))
          deal,
    ];
    final open = all.where((d) => d.lead.stage.isOpen).length;
    final asleep = all.where((d) => d.isSnoozed(now)).length;
    final counts = {
      for (final what in Attention.values)
        what: all.where((d) => needsAttention(d, what, now, limit)).length,
    };
    final shown = [
      for (final deal in all)
        if (deal.lead.matches(_search.text.trim()) &&
            (_snoozed || !deal.isSnoozed(now)) &&
            (_attention == null ||
                needsAttention(deal, _attention!, now, limit)))
          deal,
    ];
    final columns = {
      for (final stage in _stages)
        stage: sortDeals(
          [
            for (final deal in shown)
              if (deal.lead.stage == stage) deal,
          ],
          _sort,
          now,
        ),
    };
    final phone = WindowSize.of(context) == WindowSize.phone;
    final tools = Padding(
      padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: TapishSpace.s2,
        children: [
          if (counts.values.any((n) => n > 0))
            Wrap(
              spacing: TapishSpace.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.needsAttention,
                  style: TapishType.label.copyWith(color: context.colors.ink),
                ),
                for (final (what, words) in [
                  (
                    Attention.noNextStep,
                    s.noNextStepCount(counts[Attention.noNextStep]!),
                  ),
                  (
                    Attention.overdue,
                    s.overdueCount(counts[Attention.overdue]!),
                  ),
                  (Attention.quiet, s.quietCount(counts[Attention.quiet]!)),
                ])
                  if (counts[what]! > 0 || _attention == what)
                    PickChip(
                      text: words,
                      selected: _attention == what,
                      onPressed: () => setState(
                        () => _attention = _attention == what ? null : what,
                      ),
                    ),
              ],
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: TapishLayout.listPaneWidth,
            ),
            child: TapishField(
              label: s.searchPipeline,
              hint: s.searchPipeline,
              showLabel: false,
              icon: TapishIcons.search,
              controller: _search,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Wrap(
            spacing: TapishSpace.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: TapishSpace.s2,
            children: [
              if (ref.watch(teammatesProvider).isNotEmpty) const MineSwitch(),
              WordChip(
                text: _sort.word(s),
                spoken: s.sortIs(_sort.word(s)),
                icon: TapishIcons.sort,
                onPressed: _pickSort,
              ),
              if (asleep > 0)
                PickChip(
                  text: s.showSnoozed(asleep),
                  selected: _snoozed,
                  onPressed: () => setState(() => _snoozed = !_snoozed),
                ),
              WordChip(
                text: s.forecast,
                icon: TapishIcons.analytics,
                onPressed: () => context.go(Routes.forecast),
              ),
            ],
          ),
        ],
      ),
    );
    final header = ScreenHeader(title: s.pipeline, subtitle: s.leadCount(open));
    if (all.isEmpty) {
      return ListView(
        children: [
          header,
          if (ref.watch(teammatesProvider).isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: TapishSpace.s4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: MineSwitch(),
              ),
            ),
          StateMessage(
            icon: TapishIcons.pipeline,
            title: s.pipelineEmpty,
            text: s.pipelineEmptyText,
            action: s.goToLeads,
            onAction: () => context.go(Routes.myLeads),
          ),
        ],
      );
    }
    final none = shown.isEmpty
        ? StateMessage(
            title: s.noMatch,
            action: s.clearFilters,
            onAction: () => setState(() {
              _search.clear();
              _attention = null;
              _snoozed = asleep == all.length;
            }),
          )
        : null;
    final foot = MediaQuery.paddingOf(context).bottom + TapishSpace.s6;
    if (phone) {
      return ListView(
        padding: EdgeInsets.only(bottom: foot),
        children: [
          header,
          tools,
          const SizedBox(height: TapishSpace.s3),
          if (none != null)
            none
          else ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
              child: Row(
                spacing: TapishSpace.s2,
                children: [
                  for (final stage in _stages)
                    PickChip(
                      text: '${stage.word(s)} ${columns[stage]!.length}',
                      selected: stage == _stage,
                      onPressed: () => setState(() => _stage = stage),
                    ),
                ],
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (drag) {
                final speed = drag.primaryVelocity ?? 0;
                if (speed.abs() < 200) return;
                final next = _stages.indexOf(_stage) + (speed < 0 ? 1 : -1);
                if (next >= 0 && next < _stages.length) {
                  setState(() => _stage = _stages[next]);
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(TapishSpace.s4),
                child: _Column(
                  stage: _stage,
                  deals: columns[_stage]!,
                  card: (deal) => _card(deal, limit, drags: false),
                ),
              ),
            ),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        tools,
        const SizedBox(height: TapishSpace.s4),
        Expanded(
          child:
              none ??
              Scrollbar(
                controller: _across,
                child: ListView(
                  controller: _across,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: TapishSpace.s4,
                  ),
                  children: [
                    for (final stage in _stages)
                      SizedBox(
                        width: TapishLayout.boardColumnWidth,
                        child: DragTarget<Deal>(
                          onWillAcceptWithDetails: (drag) =>
                              drag.data.lead.stage != stage,
                          onAcceptWithDetails: (drag) =>
                              moveLead(context, ref, drag.data.lead, stage),
                          builder: (context, over, _) => _Column(
                            stage: stage,
                            deals: columns[stage]!,
                            over: over.isNotEmpty || _over == stage,
                            scrolls: true,
                            foot: foot,
                            card: (deal) => _card(deal, limit, drags: true),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
        ),
      ],
    );
  }

  Widget _card(Deal deal, int limit, {required bool drags}) {
    final card = DealCard(
      deal,
      quietLimit: limit,
      lifted: _held == deal.lead.id,
      onKey: (event) => _key(event, deal),
    );
    if (!drags) return card;
    return Draggable<Deal>(
      data: deal,
      // Up and down still scrolls the column on a touch screen.
      affinity: Axis.horizontal,
      maxSimultaneousDrags: 1,
      feedback: SizedBox(
        width: TapishLayout.boardColumnWidth - TapishSpace.s6,
        child: Material(
          type: MaterialType.transparency,
          child: FormatsScope(
            formats: Formats.of(context),
            child: DealCard(deal, quietLimit: limit, lifted: true),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: card),
      child: card,
    );
  }
}

/// One stage: its name, how many leads, their value, and the cards.
class _Column extends StatefulWidget {
  const _Column({
    required this.stage,
    required this.deals,
    required this.card,
    this.over = false,
    this.scrolls = false,
    this.foot = 0,
  });

  final LeadStage stage;
  final List<Deal> deals;
  final Widget Function(Deal deal) card;

  /// A card is held over it.
  final bool over;

  /// Its cards scroll by themselves, under the name.
  final bool scrolls;
  final double foot;

  @override
  State<_Column> createState() => _ColumnState();
}

class _ColumnState extends State<_Column> {
  static const _step = 30;
  int _most = _step;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final _Column(:stage, :deals) = widget;
    final ended = !stage.isOpen;
    final sums = totals([
      for (final deal in deals) deal.lead.wonValue ?? deal.lead.value,
    ]);
    final cards = [
      for (final deal in deals.take(_most))
        Padding(
          key: ValueKey(deal.lead.id),
          padding: const EdgeInsets.only(bottom: TapishSpace.s2),
          child: widget.card(deal),
        ),
      if (deals.length > _most)
        TapishButton(
          label: s.showMore(deals.length - _most),
          kind: ButtonKind.ghost,
          onPressed: () => setState(() => _most += _step),
        ),
      if (deals.isEmpty)
        Text(s.stageEmpty, style: TapishType.bodySm.copyWith(color: c.ink3)),
    ];
    final small = TapishType.bodySm.copyWith(color: c.ink2);
    return Container(
      margin: widget.scrolls
          ? const EdgeInsetsDirectional.only(end: TapishSpace.s3)
          : null,
      padding: widget.scrolls ? const EdgeInsets.all(TapishSpace.s2) : null,
      decoration: BoxDecoration(
        color: widget.over ? c.selectedWash : null,
        borderRadius: BorderRadius.circular(TapishRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Row(
              spacing: TapishSpace.s2,
              children: [
                TapishIcon(stage.glyph, size: TapishSize.glyph, color: c.ink),
                Flexible(
                  child: Text(
                    stage.word(s),
                    style: TapishType.headingSm.copyWith(color: c.ink),
                  ),
                ),
                CountBadge(deals.length),
              ],
            ),
          ),
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              if (ended) Text(s.lastThirty, style: small),
              for (final sum in sums.take(2))
                TabularText(f.money(sum), style: small),
              if (sums.length > 2)
                Text(s.moreCurrencies(sums.length - 2), style: small),
            ],
          ),
          Container(
            height: TapishStroke.emphasis,
            margin: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
            color: c.ruleInk,
          ),
          if (widget.scrolls)
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(bottom: widget.foot),
                children: cards,
              ),
            )
          else
            ...cards,
        ],
      ),
    );
  }
}
