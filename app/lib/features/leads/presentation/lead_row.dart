import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/leads/domain/lead.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String leadValue(BuildContext context, Lead lead) => switch (lead.value) {
  null => Strings.of(context).valueUnknown,
  final v when lead.monthly => Strings.of(
    context,
  ).perMonth(Formats.of(context).money(v)),
  final v => Formats.of(context).money(v),
};

TapishIconData sourceIcon(String source) => switch (source) {
  'Email' => TapishIcons.mail,
  'Web form' || 'Webhook' => TapishIcons.form,
  'Job board' => TapishIcons.briefcase,
  'Booking' => TapishIcons.calendar,
  'Shared' => TapishIcons.share,
  'Typed' => TapishIcons.edit,
  _ => TapishIcons.copy,
};

/// A lead in a list. The line under it is its score.
class LeadRow extends StatelessWidget {
  const LeadRow({
    required this.lead,
    required this.onPressed,
    super.key,
    this.selected = false,
    this.note,
    this.showReasons = true,
  });

  final Lead lead;
  final VoidCallback onPressed;
  final bool selected;

  /// Shown in place of the source, for example what is due today.
  final String? note;
  final bool showReasons;

  @override
  Widget build(BuildContext context) => LeadCard(
    title: lead.title,
    icon: note == null ? sourceIcon(lead.source) : TapishIcons.calendar,
    line:
        note ??
        '${lead.origin} · '
            '${Formats.of(context).age(Strings.of(context), lead.age)}',
    value: leadValue(context, lead),
    valueKnown: lead.value != null,
    score: lead.score,
    quiet: lead.stage == LeadStage.dismissed,
    selected: selected,
    onPressed: onPressed,
    tags: [
      StageTag(lead.stage),
      if (showReasons)
        if (lead.flags.where((f) => f.points > 0).firstOrNull case final flag?)
          ReasonTag(flag.name, sign: ReasonSign.flag)
        else
          ReasonTag(lead.topReason.text),
    ],
  );
}

/// How every lead looks in a list, in the demo and in the real app.
class LeadCard extends StatelessWidget {
  const LeadCard({
    required this.title,
    required this.icon,
    required this.line,
    required this.value,
    required this.valueKnown,
    required this.score,
    required this.tags,
    required this.selected,
    required this.onPressed,
    super.key,
    this.quiet = false,
  });

  final String title;
  final TapishIconData icon;
  final String line;
  final String value;
  final bool valueKnown;
  final int score;
  final List<Widget> tags;
  final bool selected;
  final bool quiet;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final large = MediaQuery.textScalerOf(context).scale(10) > 15;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TapishType.headingSm.copyWith(color: quiet ? c.ink2 : c.ink),
        ),
        const SizedBox(height: TapishSpace.half),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1h,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: TapishSpace.half),
              child: TapishIcon(icon, size: TapishSize.iconSm, color: c.ink3),
            ),
            Flexible(
              child: Text(
                line,
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
            ),
          ],
        ),
        TabularText(
          value,
          style: TextStyle(color: valueKnown ? c.ink : c.ink3),
        ),
        const SizedBox(height: TapishSpace.s2),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s1h,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: tags,
        ),
      ],
    );
    return Pressable(
      onPressed: onPressed,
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
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: TapishSpace.s4,
            end: TapishSpace.s4,
            top: TapishSpace.s3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (large) ...[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ScoreMark(score, size: ScoreSize.card),
                ),
                words,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TapishSpace.s4,
                  children: [
                    Expanded(child: words),
                    ScoreMark(score),
                  ],
                ),
              const SizedBox(height: TapishSpace.s2h),
              ScoreLine(score),
            ],
          ),
        ),
      ),
    );
  }
}
