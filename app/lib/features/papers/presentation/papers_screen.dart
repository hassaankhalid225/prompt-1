import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/features/papers/presentation/paper_parts.dart';
import 'package:tapish/features/papers/presentation/paper_words.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// A place with two lists.
class PlaceFrame extends StatelessWidget {
  const PlaceFrame({
    required this.title,
    required this.tabs,
    required this.at,
    required this.slivers,
    super.key,
  });

  final String title;

  /// The names of the lists by their paths.
  final Map<String, String> tabs;
  final String at;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(title: title),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TapishSpace.s4,
                0,
                TapishSpace.s4,
                TapishSpace.s4,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: TapishSegmented<String>(
                    options: tabs,
                    value: at,
                    onChanged: (path) => context.go(path),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      for (final sliver in slivers)
        SliverConstrainedCrossAxis(maxExtent: 960, sliver: sliver),
      SliverPadding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s6,
        ),
      ),
    ],
  );
}

Map<String, String> moneyTabs(Strings s) => {
  Routes.money: s.invoicesTab,
  Routes.schedules: s.schedulesTab,
};

Map<String, String> documentTabs(Strings s) => {
  Routes.documents: s.proposalsTab,
  Routes.contracts: s.contractsTab,
};

enum _Show { all, drafts, open, late, done }

/// PROP-01, CON-01 and INV-01.
class PapersScreen extends ConsumerStatefulWidget {
  const PapersScreen(this.kind, {super.key});

  final PaperKind kind;

  @override
  ConsumerState<PapersScreen> createState() => _PapersScreenState();
}

class _PapersScreenState extends ConsumerState<PapersScreen> {
  final _search = TextEditingController();
  _Show _show = _Show.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _in(_Show show, Paper p) => switch (show) {
    _Show.all => true,
    _Show.drafts => p.isDraft,
    _Show.open => p.isOut || p.status == PaperStatus.signed,
    _Show.late => p.status == PaperStatus.overdue,
    _Show.done => p.isOver,
  };

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final kind = widget.kind;
    final invoice = kind == PaperKind.invoice;
    final loaded = ref.watch(papersProvider);
    if (loaded.hasError) {
      return StateMessage(
        icon: TapishIcons.error,
        title: s.couldNotLoad,
        action: s.tryAgain,
        onAction: () => ref.invalidate(papersProvider),
      );
    }
    if (!loaded.hasValue) {
      return SingleChildScrollView(child: ListSkeleton(label: s.startLoading));
    }
    final who = <String, String>{
      for (final lead in ref.watch(myLeadsProvider).value ?? const <MyLead>[])
        lead.id: clientOf(lead),
      for (final c in ref.watch(clientsProvider).value ?? const <Client>[])
        c.id: c.name,
    };
    String name(Paper p) => who[p.clientId] ?? who[p.leadId] ?? p.toName;
    final all = [
      for (final p in loaded.requireValue)
        if (p.kind == kind) p,
    ];
    final typed = _search.text.trim().toLowerCase();
    final shown = [
      for (final p in all)
        if (_in(_show, p) &&
            [
              p.title,
              ?p.number,
              name(p),
            ].any((t) => t.toLowerCase().contains(typed)))
          p,
    ]..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    final out = totals([
      for (final p in all)
        if (p.isOut) p.balance,
    ]);
    final late = totals([
      for (final p in all)
        if (p.status == PaperStatus.overdue) p.balance,
    ]);
    final year = DateTime.now().year;
    final paid = totals([
      for (final p in all)
        if (p.status == PaperStatus.paid && p.paidOn?.year == year) p.paid,
    ]);
    void add() => context.go(Routes.newPaper(kind));
    return PlaceFrame(
      title: invoice ? s.moneyPlace : s.documentsPlace,
      tabs: invoice ? moneyTabs(s) : documentTabs(s),
      at: Routes.papers(kind),
      slivers: [
        if (all.isEmpty)
          SliverToBoxAdapter(
            child: StateMessage(
              icon: kind.icon,
              title: s.papersNone(kind.word(s)),
              text: switch (kind) {
                PaperKind.proposal => s.proposalsNoneText,
                PaperKind.contract => s.contractsNoneText,
                PaperKind.invoice => s.invoicesNoneText,
              },
              action: s.newPaperOf(kind.word(s)),
              onAction: add,
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s4,
                children: [
                  if (invoice)
                    Wrap(
                      spacing: TapishSpace.s8,
                      runSpacing: TapishSpace.s3,
                      children: [
                        MoneyFigure(s.figureOpen, out),
                        MoneyFigure(s.overdue, late, alarm: true),
                        MoneyFigure(s.figurePaid('$year'), paid),
                      ],
                    ),
                  Wrap(
                    spacing: TapishSpace.s3,
                    runSpacing: TapishSpace.s3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TapishButton(
                        label: s.newPaperOf(kind.word(s)),
                        icon: TapishIcons.plus,
                        onPressed: add,
                      ),
                      SizedBox(
                        width: 280,
                        child: TapishField(
                          label: s.searchPapers,
                          hint: s.searchPapers,
                          showLabel: false,
                          icon: TapishIcons.search,
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: TapishSpace.s2,
                    runSpacing: TapishSpace.s2,
                    children: [
                      for (final (show, label) in [
                        (_Show.all, s.bandAll),
                        (_Show.drafts, s.showDrafts),
                        (_Show.open, s.showOpen),
                        if (invoice) (_Show.late, s.overdue),
                        (_Show.done, invoice ? s.showPaid : s.projectDone),
                      ])
                        PickChip(
                          text:
                              '$label ${all.where((p) => _in(show, p)).length}',
                          selected: _show == show,
                          onPressed: () => setState(() => _show = show),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SliverPadding(padding: EdgeInsets.only(top: TapishSpace.s3)),
          if (shown.isEmpty)
            SliverToBoxAdapter(
              child: StateMessage(
                title: s.papersNoMatch,
                action: s.clearFilters,
                onAction: () => setState(() {
                  _search.clear();
                  _show = _Show.all;
                }),
              ),
            ),
          SliverList.builder(
            itemCount: shown.length,
            itemBuilder: (context, i) => PaperRow(
              shown[i],
              key: ValueKey(shown[i].id),
              who: name(shown[i]),
            ),
          ),
        ],
      ],
    );
  }
}

/// A name with an amount for each currency. Currencies are never added up.
class MoneyFigure extends StatelessWidget {
  const MoneyFigure(this.name, this.amounts, {super.key, this.alarm = false});

  final String name;
  final List<Money> amounts;
  final bool alarm;

  @override
  Widget build(BuildContext context) {
    final f = Formats.of(context);
    final c = context.colors;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Overline(name),
          for (final amount in amounts)
            TabularText(
              f.money(amount),
              style: TapishType.heading.copyWith(
                color: alarm ? c.crimson : c.ink,
              ),
            ),
          if (amounts.isEmpty)
            Text('–', style: TapishType.heading.copyWith(color: c.ink3)),
        ],
      ),
    );
  }
}

/// The papers of a client or a lead, on its page.
class PapersPanel extends ConsumerWidget {
  const PapersPanel({super.key, this.clientId, this.leadId});

  final String? clientId;
  final String? leadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final papers = [
      for (final p in ref.watch(papersProvider).value ?? const <Paper>[])
        if (clientId != null ? p.clientId == clientId : p.leadId == leadId) p,
    ]..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        Semantics(
          header: true,
          child: Overline(s.documentsPlace, color: c.ink),
        ),
        if (papers.isEmpty)
          Text(
            s.papersNoneHere,
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
        for (final p in papers.take(8))
          MenuRow(
            label: p.title.isEmpty ? paperName(s, p) : p.title,
            icon: p.kind.icon,
            detail: [
              p.number ?? p.kind.title(s),
              p.status.word(s),
              f.money(p.amount),
            ].join(' · '),
            onPressed: () => context.go(Routes.paper(p)),
          ),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s2,
          children: [
            for (final kind in [
              PaperKind.proposal,
              if (clientId != null) ...[PaperKind.contract, PaperKind.invoice],
            ])
              TapishButton(
                label: s.newPaperOf(kind.word(s)),
                icon: TapishIcons.plus,
                kind: ButtonKind.secondary,
                onPressed: () => context.go(
                  Routes.newPaper(kind, client: clientId, lead: leadId),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
