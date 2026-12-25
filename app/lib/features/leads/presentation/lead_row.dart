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
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final large = MediaQuery.textScalerOf(context).scale(10) > 15;
    final quiet = lead.stage == LeadStage.dismissed;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lead.title,
          style: TapishType.headingSm.copyWith(color: quiet ? c.ink2 : c.ink),
        ),
        const SizedBox(height: TapishSpace.half),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1h,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: TapishSpace.half),
              child: TapishIcon(
                note == null ? sourceIcon(lead.source) : TapishIcons.calendar,
                size: TapishSize.iconSm,
                color: c.ink3,
              ),
            ),
            Flexible(
              child: Text(
                note ??
                    '${lead.origin} · ${Formats.of(context).age(s, lead.age)}',
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
            ),
          ],
        ),
        TabularText(
          leadValue(context, lead),
          style: TextStyle(color: lead.value == null ? c.ink3 : c.ink),
        ),
        const SizedBox(height: TapishSpace.s2),
        Wrap(
          spacing: TapishSpace.s2,
          runSpacing: TapishSpace.s1h,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StageTag(lead.stage),
            if (showReasons)
              if (lead.flags.where((f) => f.points > 0).firstOrNull
                  case final flag?)
                ReasonTag(flag.name, sign: ReasonSign.flag)
              else
                ReasonTag(lead.topReason.text),
          ],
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
                  child: ScoreMark(lead.score, size: ScoreSize.card),
                ),
                words,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TapishSpace.s4,
                  children: [
                    Expanded(child: words),
                    ScoreMark(lead.score),
                  ],
                ),
              const SizedBox(height: TapishSpace.s2h),
              ScoreLine(lead.score),
            ],
          ),
        ),
      ),
    );
  }
}
