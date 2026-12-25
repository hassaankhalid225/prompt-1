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
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/data/sync_engine.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/lead_form.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/features/sync/presentation/conflicts.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/sync/presentation/sync_mark.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum LeadTask { read, edit, add }

/// The leads of the signed-in person. The open lead, or a form, is beside the
/// list or in its place.
class MyLeadsScreen extends ConsumerStatefulWidget {
  const MyLeadsScreen({super.key, this.openId, this.task = LeadTask.read});

  final String? openId;
  final LeadTask task;

  @override
  ConsumerState<MyLeadsScreen> createState() => _MyLeadsScreenState();
}

class _MyLeadsScreenState extends ConsumerState<MyLeadsScreen> {
  final _search = TextEditingController();
  final GlobalKey _listKey = GlobalKey();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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

  Widget _list(BuildContext context, List<MyLead> all) {
    final s = Strings.of(context);
    final online = ref.watch(onlineProvider).value ?? true;
    final shown = [
      for (final lead in all)
        if (lead.matches(_search.text.trim())) lead,
    ];
    // Until everything was here once, an empty list says nothing.
    final loaded = ref.watch(leadsLoadedProvider).value ?? false;
    final loading =
        !loaded &&
        online &&
        switch (ref.watch(syncStatusProvider).phase) {
          SyncPhase.idle || SyncPhase.syncing => true,
          _ => false,
        };
    void add() => context.go(Routes.newLead);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ScreenHeader(
            title: s.leads,
            subtitle: all.isEmpty ? null : s.leadCount(all.length),
            mark: const SyncMark(),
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
        else if (shown.isEmpty)
          SliverToBoxAdapter(
            child: StateMessage(
              title: s.noMatch,
              action: s.clearSearch,
              onAction: () => setState(_search.clear),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.only(top: TapishSpace.s3),
            sliver: SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (context, i) =>
                  _Row(lead: shown[i], selected: shown[i].id == widget.openId),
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

class _Row extends StatelessWidget {
  const _Row({required this.lead, required this.selected});

  final MyLead lead;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final f = Formats.of(context);
    final age = f.age(s, DateTime.now().difference(lead.addedAt));
    return Pressable(
      onPressed: () => context.go(Routes.myLead(lead.id)),
      selected: selected,
      minTarget: false,
      insetRing: true,
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? c.selectedWash : stateLayer(c, state),
          border: BorderDirectional(
            start: BorderSide(
              color: selected ? c.selectedBar : Colors.transparent,
              width: TapishStroke.selected,
            ),
            bottom: BorderSide(color: c.rule),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TapishSpace.s4,
            vertical: TapishSpace.s3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                lead.title,
                style: TapishType.headingSm.copyWith(color: c.ink),
              ),
              Text(
                [?lead.clientName, age].join(' · '),
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
              if (lead.value case final value?) TabularText(f.money(value)),
              const SizedBox(height: TapishSpace.s2),
              Wrap(
                spacing: TapishSpace.s4,
                runSpacing: TapishSpace.s1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StageTag(lead.stage),
                  if (lead.waiting) const WaitingTag(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
