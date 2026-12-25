import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Where a lead is. Dismissed is not a step; it is a lead put aside.
enum LeadStage {
  fresh(TapishIcons.glyphStageNew),
  contacted(TapishIcons.glyphStageContacted),
  proposalSent(TapishIcons.glyphStageProposalSent),
  negotiating(TapishIcons.glyphStageNegotiating),
  won(TapishIcons.glyphStageWon),
  lost(TapishIcons.glyphStageLost),
  dismissed(TapishIcons.glyphStageLost);

  const LeadStage(this.glyph);

  final TapishIconData glyph;

  static const List<LeadStage> steps = [
    fresh,
    contacted,
    proposalSent,
    negotiating,
    won,
  ];

  String word(Strings s) => switch (this) {
    fresh => s.stageNew,
    contacted => s.stageContacted,
    proposalSent => s.stageProposalSent,
    negotiating => s.stageNegotiating,
    won => s.stageWon,
    lost => s.stageLost,
    dismissed => s.stageDismissed,
  };
}

/// An ink stamp: a double-ruled frame with a glyph and a word.
class StageStamp extends StatelessWidget {
  const StageStamp(this.stage, {super.key});

  final LeadStage stage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final word = stage.word(Strings.of(context));
    final won = stage == LeadStage.won;
    final closed = stage == LeadStage.lost || stage == LeadStage.dismissed;
    final color = won
        ? c.onInk
        : closed
        ? c.ink2
        : c.ink;
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TapishSpace.s1h,
        vertical: TapishSpace.half,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: TapishSpace.s1,
        children: [
          TapishIcon(stage.glyph, color: color),
          Flexible(
            child: Overline(
              word,
              color: color,
              struck: stage == LeadStage.lost,
            ),
          ),
        ],
      ),
    );
    BoxDecoration frame(double radius) => BoxDecoration(
      color: won ? c.ink : null,
      border: Border.all(color: closed ? c.ruleStrong : c.ink),
      borderRadius: BorderRadius.circular(radius),
    );
    if (closed || won) {
      return DecoratedBox(decoration: frame(TapishRadius.xs), child: row);
    }
    return Container(
      padding: const EdgeInsets.all(1),
      decoration: frame(TapishRadius.xs),
      child: DecoratedBox(decoration: frame(TapishRadius.s2xs), child: row),
    );
  }
}

/// The stage as glyph and word, for list rows.
class StageTag extends StatelessWidget {
  const StageTag(this.stage, {super.key});

  final LeadStage stage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (stage) {
      LeadStage.won => c.ink,
      LeadStage.dismissed => c.ink3,
      _ => c.ink2,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: TapishSpace.s1,
      children: [
        TapishIcon(stage.glyph, color: color),
        Flexible(
          child: Overline(
            stage.word(Strings.of(context)),
            color: color,
            struck: stage == LeadStage.lost,
          ),
        ),
      ],
    );
  }
}

/// The five steps from New to Won.
class StageStepper extends StatelessWidget {
  const StageStepper(this.stage, {super.key});

  final LeadStage stage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final at = LeadStage.steps.indexOf(stage);
    // A closed lead, or words too large for five columns: the stamp says it.
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    if (at < 0 || large) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: StageStamp(stage),
      );
    }
    return Semantics(
      label: s.stageSpoken(stage.word(s), at + 1),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, step) in LeadStage.steps.indexed)
            Expanded(
              child: Column(
                spacing: TapishSpace.s1,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: i <= at ? 2 : 1,
                          color: i == 0
                              ? Colors.transparent
                              : i <= at
                              ? c.ink
                              : c.ruleStrong,
                        ),
                      ),
                      Container(
                        width: TapishSize.step,
                        height: TapishSize.step,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < at ? c.ink : c.bg,
                          border: Border.all(
                            color: i <= at ? c.ink : c.ruleStrong,
                            width: i == at ? 3 : 1,
                          ),
                        ),
                        child: TapishIcon(
                          i < at ? TapishIcons.glyphCheck : step.glyph,
                          color: i < at
                              ? c.onInk
                              : i == at
                              ? c.ink
                              : c.ink3,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: i < at ? 2 : 1,
                          color: i == LeadStage.steps.length - 1
                              ? Colors.transparent
                              : i < at
                              ? c.ink
                              : c.ruleStrong,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    step.word(s),
                    textAlign: TextAlign.center,
                    style: TapishType.caption
                        .copyWith(color: i == at ? c.ink : c.ink2)
                        .weight(i == at ? 700 : 500),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

enum ReasonSign { plus, minus, flag }

/// Why a score moved. A reason against is plain text, not a disabled look.
class ReasonTag extends StatelessWidget {
  const ReasonTag(this.text, {super.key, this.sign = ReasonSign.plus});

  final String text;
  final ReasonSign sign;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (sign) {
      ReasonSign.plus => c.ink,
      ReasonSign.minus => c.ink2,
      ReasonSign.flag => c.crimson,
    };
    return Container(
      constraints: const BoxConstraints(minHeight: TapishSize.controlXs),
      padding: const EdgeInsets.symmetric(
        horizontal: TapishSpace.s2,
        vertical: TapishSpace.half,
      ),
      decoration: BoxDecoration(
        border: Border.all(
          color: sign == ReasonSign.flag ? c.crimson : c.ruleStrong,
          width: sign == ReasonSign.flag ? TapishStroke.emphasis : 1,
        ),
        borderRadius: BorderRadius.circular(TapishRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: TapishSpace.s1,
        children: [
          TapishIcon(switch (sign) {
            ReasonSign.plus => TapishIcons.glyphPlus,
            ReasonSign.minus => TapishIcons.glyphMinus,
            ReasonSign.flag => TapishIcons.glyphFlag,
          }, color: color),
          Flexible(
            child: Text(text, style: TapishType.caption.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// The notched crimson flag. Only for something overdue.
class OverdueFlag extends StatelessWidget {
  const OverdueFlag(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ClipPath(
      clipper: _Notch(Directionality.of(context)),
      child: Container(
        color: c.crimsonFill,
        constraints: const BoxConstraints(minHeight: TapishSize.controlXs),
        padding: const EdgeInsetsDirectional.only(
          start: TapishSpace.s4,
          end: TapishSpace.s2,
          top: TapishSpace.half,
          bottom: TapishSpace.half,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: TapishSpace.s1,
          children: [
            TapishIcon(TapishIcons.glyphDocOverdue, color: c.onCrimson),
            Flexible(child: Overline(text, color: c.onCrimson)),
          ],
        ),
      ),
    );
  }
}

class _Notch extends CustomClipper<Path> {
  const _Notch(this.direction);

  final TextDirection direction;

  @override
  Path getClip(Size size) {
    const depth = TapishSpace.s1h;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..lineTo(depth, size.height / 2)
      ..close();
    return direction == TextDirection.ltr
        ? path
        : path.transform(
            (Matrix4.identity()
                  ..translateByDouble(size.width, 0, 0, 1)
                  ..scaleByDouble(-1, 1, 1, 1))
                .storage,
          );
  }

  @override
  bool shouldReclip(_Notch old) => old.direction != direction;
}

/// "Written by AI" is dashed, because it is not final until a person approves
/// it. "From your template" is solid.
class OriginMark extends StatelessWidget {
  const OriginMark(this.text, {super.key, this.ai = true});

  final String text;
  final bool ai;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      painter: _FramePainter(c.ruleStrong, dashed: ai),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TapishSpace.s2,
          vertical: TapishSpace.s1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: TapishSpace.s1,
          children: [
            TapishIcon(
              ai ? TapishIcons.glyphAi : TapishIcons.glyphCheck,
              color: c.ink2,
            ),
            Flexible(child: Overline(text)),
          ],
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.color, {required this.dashed});

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(TapishRadius.xs),
        ).deflate(.5),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    if (!dashed) {
      canvas.drawPath(frame, paint);
      return;
    }
    for (final metric in frame.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 6) {
        canvas.drawPath(metric.extractPath(at, at + 3.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.color != color || old.dashed != dashed;
}

/// A count. Part of the spoken name of whatever carries it.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(
          minWidth: TapishSize.badge,
          minHeight: TapishSize.badge,
        ),
        padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s1),
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(TapishRadius.full),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            count > 99 ? '99+' : '$count',
            style: TapishType.caption.copyWith(color: c.onInk).weight(700),
          ),
        ),
      ),
    );
  }
}

/// A small chip that always shows its word: the Demo chip.
class WordChip extends StatelessWidget {
  const WordChip({
    required this.text,
    required this.onPressed,
    super.key,
    this.icon,
    this.spoken,
  });

  final String text;

  /// Read in place of [text].
  final String? spoken;
  final TapishIconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onPressed: onPressed,
      label: spoken,
      excludeChild: spoken != null,
      radius: TapishRadius.full,
      builder: (context, s) => Container(
        constraints: const BoxConstraints(minHeight: TapishSize.controlSm),
        padding: const EdgeInsets.symmetric(
          horizontal: TapishSpace.s3,
          vertical: TapishSpace.s1,
        ),
        decoration: BoxDecoration(
          color: Color.alphaBlend(stateLayer(c, s), c.surfaceRaised),
          border: Border.all(color: s.disabled ? c.disabledRule : c.ruleStrong),
          borderRadius: BorderRadius.circular(TapishRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: TapishSpace.s1h,
          children: [
            if (icon != null)
              TapishIcon(icon!, size: TapishSize.iconSm, color: c.ink2),
            Flexible(
              child: Text(
                text,
                style: TapishType.labelSm.copyWith(
                  color: s.disabled ? c.inkDisabled : c.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A choice in a group of chips. With [removes] it is an entry that a tap
/// takes out; with [adds] it is a suggestion that a tap adds.
class PickChip extends StatelessWidget {
  const PickChip({
    required this.text,
    required this.onPressed,
    super.key,
    this.selected,
    this.adds = false,
    this.removes = false,
    this.spoken,
  });

  final String text;
  final VoidCallback? onPressed;
  final bool? selected;
  final bool adds;
  final bool removes;

  /// Read in place of [text].
  final String? spoken;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final on = (selected ?? false) || removes;
    return Pressable(
      onPressed: onPressed,
      selected: selected,
      label: spoken,
      excludeChild: spoken != null,
      radius: TapishRadius.full,
      builder: (context, s) {
        final ink = s.disabled ? c.inkDisabled : c.ink;
        final icon = removes
            ? TapishIcons.close
            : adds
            ? TapishIcons.plus
            : on
            ? TapishIcons.check
            : null;
        return Container(
          constraints: const BoxConstraints(minHeight: TapishSize.controlMd),
          padding: const EdgeInsets.symmetric(
            horizontal: TapishSpace.s3,
            vertical: TapishSpace.s1h,
          ),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              stateLayer(c, s),
              on ? c.selectedWash : c.surfaceRaised,
            ),
            border: Border.all(
              color: s.disabled
                  ? c.disabledRule
                  : on
                  ? c.ink
                  : c.ruleStrong,
            ),
            borderRadius: BorderRadius.circular(TapishRadius.xl),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: TapishSpace.s1h,
            children: [
              if (icon != null && !removes)
                TapishIcon(icon, size: TapishSize.iconSm, color: ink),
              Flexible(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TapishType.label.copyWith(color: ink),
                ),
              ),
              if (removes)
                TapishIcon(icon!, size: TapishSize.iconSm, color: ink),
            ],
          ),
        );
      },
    );
  }
}
