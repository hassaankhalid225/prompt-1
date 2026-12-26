import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/demo/domain/workspace.dart';
import 'package:tapish/features/leads/domain/lead.dart';
import 'package:tapish/features/leads/presentation/lead_row.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// One lead: what it is, why it scored so, and the words that came in.
class LeadDetail extends StatelessWidget {
  const LeadDetail({
    required this.lead,
    required this.workspace,
    super.key,
    this.onBack,
  });

  final Lead? lead;
  final Workspace workspace;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final lead = this.lead;
    final back = onBack == null
        ? null
        : Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishIconButton(
              icon: TapishIcons.chevronStart,
              label: s.backToLeads,
              onPressed: onBack,
            ),
          );
    if (lead == null) {
      return ColoredBox(
        color: c.bg,
        child: Column(
          children: [
            ?back,
            Expanded(child: StateMessage(title: s.leadMissing)),
          ],
        ),
      );
    }
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    final original = lead.duplicateOf == null
        ? null
        : workspace.lead(lead.duplicateOf!);
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1,
      children: [
        Text(
          '${lead.source} · ${lead.origin} · ${Formats.of(context).age(s, lead.age)}',
          style: TapishType.bodySm.copyWith(color: c.ink2),
        ),
        Semantics(
          header: true,
          child: Text(
            lead.title,
            style: TapishType.title.copyWith(color: c.ink),
          ),
        ),
        TabularText(leadValue(context, lead), style: TapishType.headingSm),
        Text(
          [?lead.contact, lead.country ?? s.countryUnknown].join(' · '),
          style: TapishType.bodySm.copyWith(color: c.ink2),
        ),
      ],
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (large) ...[
          title,
          ScoreMark(lead.score),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s4,
            children: [
              Expanded(child: title),
              ScoreMark(lead.score, size: ScoreSize.hero),
            ],
          ),
        const SizedBox(height: TapishSpace.s4),
        ScoreScale(lead.score),
        const SizedBox(height: TapishSpace.s5),
        if (lead.marketplace != null) ...[
          TapishBanner(
            icon: TapishIcons.lock,
            title: s.marketplaceTitle,
            text: s.marketplaceText(lead.marketplace!),
          ),
          const SizedBox(height: TapishSpace.s4),
        ],
        if (original != null) ...[
          TapishBanner(
            kind: BannerKind.warning,
            title: s.duplicateTitle,
            text: s.duplicateText(original.title),
          ),
          const SizedBox(height: TapishSpace.s4),
        ],
        StageStepper(lead.stage),
        const SizedBox(height: TapishSpace.s3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: s.writeProposal,
            icon: TapishIcons.nib,
            onPressed: () =>
                context.go(Routes.proposal((lead: lead.id, demo: true))),
          ),
        ),
        const SizedBox(height: TapishSpace.s6),
        Ledger(score: lead.score, entries: _entries(s, lead)),
        const SizedBox(height: TapishSpace.s8),
        Semantics(header: true, child: Overline(s.theLead, color: c.ink)),
        Text(s.plainText, style: TapishType.caption.copyWith(color: c.ink3)),
        const SizedBox(height: TapishSpace.s2),
        SelectableText(
          lead.text,
          style: TapishType.bodyLg.copyWith(color: c.ink),
        ),
      ],
    );
    return ColoredBox(
      color: c.bg,
      child: Column(
        children: [
          ?back,
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                TapishSpace.s4,
                back == null ? TapishSpace.s6 : 0,
                TapishSpace.s4,
                MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: TapishLayout.readingWidth,
                  ),
                  child: body,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static List<LedgerEntry> _entries(Strings s, Lead lead) => [
    for (final p in lead.parts)
      LedgerEntry(
        switch (p.part) {
          ScorePart.budget => s.partBudget,
          ScorePart.skills => s.partSkills,
          ScorePart.client => s.partClient,
          ScorePart.clarity => s.partClarity,
          ScorePart.timing => s.partTiming,
          ScorePart.relationship => s.partRelationship,
        },
        p.text,
        p.points,
      ),
    if (lead.flags.isEmpty) LedgerEntry(s.redFlags, s.noneFound, 0),
    for (final f in lead.flags)
      LedgerEntry(
        s.redFlag,
        f.note == null ? f.name : '${f.name}. ${f.note}',
        -f.points,
      ),
    if (lead.capReason case final reason?)
      LedgerEntry(s.dealBreaker, reason, 0, value: s.cappedAt),
  ];
}
