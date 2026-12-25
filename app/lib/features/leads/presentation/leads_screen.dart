import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/demo/domain/workspace.dart';
import 'package:tapish/features/demo/presentation/with_workspace.dart';
import 'package:tapish/features/leads/domain/lead.dart';
import 'package:tapish/features/leads/presentation/lead_detail.dart';
import 'package:tapish/features/leads/presentation/lead_row.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/features/shell/presentation/shell.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The lead list, and the open lead beside it or in its place.
class LeadsScreen extends StatefulWidget {
  const LeadsScreen({super.key, this.openId});

  final String? openId;

  @override
  State<LeadsScreen> createState() => _LeadsScreenState();
}

class _LeadsScreenState extends State<LeadsScreen> {
  final _search = TextEditingController();
  final GlobalKey _listKey = GlobalKey();
  HeatBand? _band;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _search.clear();
    _band = null;
  });

  @override
  Widget build(BuildContext context) => WithWorkspace(
    builder: (context, workspace) {
      final twoPane = WindowSize.of(context).twoPane;
      final list = KeyedSubtree(
        key: _listKey,
        child: _list(context, workspace),
      );
      final id = widget.openId;
      final detail = id == null
          ? null
          : LeadDetail(
              key: ValueKey(id),
              lead: workspace.lead(id),
              workspace: workspace,
              onBack: twoPane ? null : () => context.go(Routes.leads),
            );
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
            Expanded(
              child:
                  detail ?? StateMessage(title: Strings.of(context).chooseItem),
            ),
          ],
        );
      }
      return PopScope(
        canPop: detail == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go(Routes.leads);
        },
        child: Stack(
          children: [
            // Kept alive under the open lead, so the list keeps its place.
            Offstage(offstage: detail != null, child: list),
            ?detail,
          ],
        ),
      );
    },
  );

  Widget _list(BuildContext context, Workspace workspace) {
    final s = Strings.of(context);
    final all = filterLeads(workspace.leads, query: _search.text);
    final shown = filterLeads(all, band: _band);
    final counts = {
      for (final b in HeatBand.values) b: all.where((l) => l.band == b).length,
    };
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ScreenHeader(
            title: s.leads,
            subtitle: s.leadCount(workspace.leads.length),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s4),
          sliver: SliverToBoxAdapter(
            child: Column(
              spacing: TapishSpace.s3,
              children: [
                TapishField(
                  label: s.searchLeads,
                  hint: s.searchLeads,
                  showLabel: false,
                  icon: TapishIcons.search,
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                ),
                BandFilter(
                  counts: counts,
                  value: _band,
                  onChanged: (b) => setState(() => _band = b),
                ),
              ],
            ),
          ),
        ),
        if (shown.isEmpty)
          SliverToBoxAdapter(
            child: StateMessage(
              title: s.noMatch,
              action: s.clearFilters,
              onAction: _clear,
            ),
          )
        else
          SliverList.builder(
            itemCount: shown.length,
            itemBuilder: (context, i) => LeadRow(
              lead: shown[i],
              selected: shown[i].id == widget.openId,
              onPressed: () => context.go(Routes.lead(shown[i].id)),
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
