import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/demo/presentation/with_workspace.dart';
import 'package:tapish/features/leads/domain/lead.dart';
import 'package:tapish/features/leads/presentation/lead_row.dart';
import 'package:tapish/features/shell/presentation/screen_header.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Leads from Contacted onward: columns side by side where there is room,
/// otherwise one stage under the other.
class PipelineScreen extends StatelessWidget {
  const PipelineScreen({super.key});

  static const List<LeadStage> _stages = [
    LeadStage.contacted,
    LeadStage.proposalSent,
    LeadStage.negotiating,
    LeadStage.won,
  ];

  @override
  Widget build(BuildContext context) => WithWorkspace(
    builder: (context, workspace) {
      final s = Strings.of(context);
      final byStage = {
        for (final stage in _stages)
          stage: [
            for (final l in filterLeads(workspace.leads))
              if (l.stage == stage) l,
          ],
      };
      final total = byStage.values.fold(0, (n, l) => n + l.length);
      return LayoutBuilder(
        builder: (context, box) {
          final board = box.maxWidth >= 720;
          final columns = [
            for (final MapEntry(:key, :value) in byStage.entries)
              _Column(stage: key, leads: value),
          ];
          final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
          final columnWidth = [
            TapishLayout.boardColumnWidth * scale,
            (box.maxWidth - TapishSpace.s4 * 5) / 4,
          ].reduce((a, b) => a > b ? a : b);
          return ListView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + TapishSpace.s6,
            ),
            children: [
              ScreenHeader(title: s.pipeline, subtitle: s.leadCount(total)),
              if (board)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: TapishSpace.s4,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: TapishSpace.s4,
                    children: [
                      for (final column in columns)
                        SizedBox(width: columnWidth, child: column),
                    ],
                  ),
                )
              else
                for (final column in columns)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      TapishSpace.s4,
                      TapishSpace.s3,
                      TapishSpace.s4,
                      TapishSpace.s4,
                    ),
                    child: column,
                  ),
            ],
          );
        },
      );
    },
  );
}

class _Column extends StatelessWidget {
  const _Column({required this.stage, required this.leads});

  final LeadStage stage;
  final List<Lead> leads;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s3,
      children: [
        Semantics(
          header: true,
          label: '${stage.word(s)}, ${s.leadCount(leads.length)}',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: StageStamp(stage)),
              Text(
                '${leads.length}',
                style: TapishType.heading.copyWith(color: c.ink),
              ),
            ],
          ),
        ),
        Container(height: TapishStroke.emphasis, color: c.ruleInk),
        if (leads.isEmpty)
          Text(s.stageEmpty, style: TapishType.body.copyWith(color: c.ink3)),
        for (final lead in leads) _DealCard(lead),
      ],
    );
  }
}

class _DealCard extends StatelessWidget {
  const _DealCard(this.lead);

  final Lead lead;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: () => context.go(Routes.lead(lead.id)),
      minTarget: false,
      radius: TapishRadius.lg,
      builder: (context, state) => Container(
        padding: const EdgeInsets.all(TapishSpace.s4),
        decoration: BoxDecoration(
          color: Color.alphaBlend(stateLayer(c, state), c.surfaceRaised),
          border: Border.all(color: state.hover ? c.ruleStrong : c.rule),
          borderRadius: BorderRadius.circular(TapishRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TapishSpace.s2,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TapishSpace.s3,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [?lead.contact, ?lead.country].join(', '),
                        style: TapishType.caption.copyWith(color: c.ink2),
                      ),
                      Text(
                        lead.title,
                        style: TapishType.headingSm.copyWith(color: c.ink),
                      ),
                    ],
                  ),
                ),
                ScoreMark(lead.score),
              ],
            ),
            TabularText(leadValue(context, lead)),
            ScoreLine(lead.score),
            if (lead.due != null)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s1h,
                children: [
                  TapishIcon(
                    TapishIcons.calendar,
                    size: TapishSize.iconSm,
                    color: c.ink2,
                  ),
                  Expanded(
                    child: Text(
                      lead.due!,
                      style: TapishType.caption.copyWith(color: c.ink2),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
