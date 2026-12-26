import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';

/// How every lead looks in a list.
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
