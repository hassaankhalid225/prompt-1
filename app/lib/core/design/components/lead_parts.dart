import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension HeatBandWords on HeatBand {
  String word(Strings s) => switch (this) {
    HeatBand.cold => s.bandCold,
    HeatBand.mild => s.bandMild,
    HeatBand.warm => s.bandWarm,
    HeatBand.hot => s.bandHot,
  };
}

/// Glyph and word of a band, in the band's text colour.
class BandWord extends StatelessWidget {
  const BandWord(this.band, {super.key, this.prefix = '', this.quiet = false});

  final HeatBand band;
  final String prefix;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final color = quiet ? context.colors.ink2 : band.text(context.colors);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: TapishSpace.s1,
      children: [
        TapishIcon(band.glyph, color: color),
        Flexible(
          child: Overline(
            '$prefix${band.word(Strings.of(context))}',
            color: color,
          ),
        ),
      ],
    );
  }
}

/// The signature line: its length is the value, its weight and colour the band.
class ScoreLine extends StatelessWidget {
  const ScoreLine(this.score, {super.key});

  final int score;

  @override
  Widget build(BuildContext context) {
    final band = HeatBand.of(score);
    return MeaningLine(
      value: score / 100,
      color: band.line(context.colors),
      weight: band.weight,
    );
  }
}

/// A line whose length means something: a score, a share paid, time left.
class MeaningLine extends StatelessWidget {
  const MeaningLine({
    required this.value,
    super.key,
    this.color,
    this.weight = TapishStroke.progress,
    this.from = 0,
  });

  final double value;
  final double from;
  final double weight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: TapishMotion.of(context, TapishMotion.slow),
        curve: TapishMotion.curve,
        builder: (context, v, _) => CustomPaint(
          size: Size(double.infinity, math.max(weight, 4)),
          painter: _LinePainter(
            from: from,
            to: from + v,
            weight: weight,
            color: color ?? c.ink,
            rule: c.rule,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.from,
    required this.to,
    required this.weight,
    required this.color,
    required this.rule,
    required this.rtl,
    this.hatched = false,
  });

  final double from;
  final double to;
  final double weight;
  final Color color;
  final Color rule;
  final bool rtl;
  final bool hatched;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 1, size.width, 1),
      Paint()..color = rule,
    );
    final bar = Rect.fromLTRB(
      from * size.width,
      size.height - weight,
      to * size.width,
      size.height,
    );
    if (!hatched) {
      canvas.drawRect(bar, Paint()..color = color);
      return;
    }
    canvas
      ..save()
      ..clipRect(bar);
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = bar.left - weight; x < bar.right; x += 4) {
      canvas.drawLine(
        Offset(x, bar.bottom),
        Offset(x + weight, bar.top),
        stroke,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.from != from ||
      old.to != to ||
      old.color != color ||
      old.rule != rule ||
      old.weight != weight;
}

enum ScoreSize { hero, card, row, table }

/// A score: number, band word and glyph, read as one phrase.
class ScoreMark extends StatelessWidget {
  const ScoreMark(this.score, {super.key, this.size = ScoreSize.row});

  final int score;
  final ScoreSize size;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final band = HeatBand.of(score);
    final color = band.text(context.colors);
    final number = Text(
      '$score',
      style: switch (size) {
        ScoreSize.hero => TapishType.numeralHero,
        ScoreSize.card => TapishType.numeralLg,
        ScoreSize.row => TapishType.numeralMd,
        ScoreSize.table =>
          TapishType.numeralTable
              .copyWith(
                fontSize: 17,
                fontFeatures: const [FontFeature.tabularFigures()],
              )
              .weight(600),
      }.copyWith(color: color),
    );
    return Semantics(
      label: s.scoreSpoken(score, band.word(s)),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: size == ScoreSize.row
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [number, BandWord(band)],
      ),
    );
  }
}

/// The scale under the large score: where each band starts.
class ScoreScale extends StatelessWidget {
  const ScoreScale(this.score, {super.key});

  final int score;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final open = HeatBand.of(score);
    const starts = {
      HeatBand.cold: (0, 40),
      HeatBand.mild: (40, 60),
      HeatBand.warm: (60, 80),
      HeatBand.hot: (80, 100),
    };
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          ScoreLine(score),
          // With large text the four words do not fit on one row.
          if (!large)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final MapEntry(key: band, value: (from, to))
                    in starts.entries)
                  Expanded(
                    flex: to - from,
                    child: Container(
                      padding: EdgeInsetsDirectional.only(
                        start: from == 0 ? 0 : TapishSpace.s1,
                      ),
                      decoration: BoxDecoration(
                        border: BorderDirectional(
                          start: from == 0
                              ? BorderSide.none
                              : BorderSide(color: c.ruleStrong),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            band.word(s),
                            maxLines: 1,
                            style: TapishType.caption
                                .copyWith(
                                  color: band == open ? band.text(c) : c.ink2,
                                )
                                .weight(band == open ? 700 : 500),
                          ),
                          Text(
                            '$from–${to == 100 ? 100 : to - 1}',
                            maxLines: 1,
                            style: TapishType.caption.copyWith(color: c.ink3),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One row of the "why" ledger.
@immutable
class LedgerEntry {
  const LedgerEntry(
    this.label,
    this.reason,
    this.points, {
    this.value,
    this.action,
    this.onAction,
  });

  final String label;
  final String reason;

  /// Added when positive, taken away when negative.
  final int points;

  /// Shown in place of the points, for example "Capped at 20".
  final String? value;

  /// The words of a button under the reason.
  final String? action;
  final VoidCallback? onAction;
}

/// How the score adds up. Each bar starts where the last one ended.
class Ledger extends StatelessWidget {
  const Ledger({required this.score, required this.entries, super.key});

  final int score;
  final List<LedgerEntry> entries;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    var at = 0;
    final rows = <Widget>[];
    for (final e in entries) {
      final from = at;
      at += e.points;
      final minus = e.points < 0;
      final value =
          e.value ??
          switch (e.points) {
            > 0 => '+${e.points}',
            < 0 => '−${-e.points}',
            _ => '0',
          };
      final label = Text(
        e.label,
        style: TapishType.body.copyWith(color: c.ink).weight(600),
      );
      final reason = Text(
        e.reason,
        style: TapishType.body.copyWith(color: c.ink2),
      );
      rows.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: TapishSpace.s2h),
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TapishSpace.s3,
                children: [
                  if (large)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [label, reason],
                      ),
                    )
                  else ...[
                    SizedBox(width: 92, child: label),
                    Expanded(child: reason),
                  ],
                  Text(
                    value,
                    style: TapishType.numeralTable.copyWith(
                      color: minus ? c.crimson : c.ink,
                      fontVariations: const [FontVariation('wght', 600)],
                    ),
                  ),
                ],
              ),
            ),
            if (e.action case final action?)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TapishButton(
                  label: action,
                  kind: ButtonKind.secondary,
                  onPressed: e.onAction,
                ),
              ),
            const SizedBox(height: TapishSpace.s2h),
            CustomPaint(
              size: const Size(double.infinity, TapishStroke.ledger),
              painter: _LinePainter(
                from: math.max(0, math.min(from, at)) / 100,
                to: math.max(from, at) / 100,
                weight: e.points == 0 ? 0 : TapishStroke.ledger,
                color: minus ? c.crimson : c.ink,
                rule: c.rule,
                rtl: Directionality.of(context) == TextDirection.rtl,
                hatched: minus,
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: TapishSpace.s4,
          children: [
            Semantics(
              header: true,
              child: Overline(s.why(score), color: c.ink),
            ),
            Text(s.whyNote, style: TapishType.caption.copyWith(color: c.ink3)),
          ],
        ),
        const SizedBox(height: TapishSpace.s2),
        Container(height: TapishStroke.emphasis, color: c.ruleInk),
        ...rows,
        const SizedBox(height: TapishSpace.s3),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(s.total, style: TapishType.body.copyWith(color: c.ink2)),
            ScoreMark(score),
          ],
        ),
        const SizedBox(height: TapishSpace.s2),
        ScoreLine(score),
      ],
    );
  }
}

/// Counts per band, each cell a filter.
class BandFilter extends StatelessWidget {
  const BandFilter({
    required this.counts,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Map<HeatBand, int> counts;
  final HeatBand? value;
  final ValueChanged<HeatBand?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final all = counts.values.fold(0, (a, b) => a + b);
    Widget cell(HeatBand? band, int count) {
      final on = band == value;
      final color = band?.text(c) ?? c.ink;
      return Pressable(
        onPressed: () => onChanged(band),
        selected: on,
        minTarget: false,
        insetRing: true,
        label: s.bandSpoken(band?.word(s) ?? s.bandAll, count),
        excludeChild: true,
        builder: (context, state) => Container(
          constraints: const BoxConstraints(minHeight: TapishSize.row),
          color: on ? c.selectedWash : stateLayer(c, state),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TapishSpace.s1h,
                  TapishSpace.s2,
                  TapishSpace.half,
                  TapishSpace.s2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: TapishType.heading.copyWith(
                        color: count == 0 ? c.ink3 : c.ink,
                      ),
                    ),
                    Row(
                      spacing: TapishSpace.s1,
                      children: [
                        if (band != null) TapishIcon(band.glyph, color: color),
                        Flexible(
                          child: Text(
                            band?.word(s) ?? s.bandAll,
                            style: TapishType.caption
                                .copyWith(color: color)
                                .weight(on ? 800 : 600),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                height: on ? TapishStroke.ledger : band?.weight ?? 1,
                color: on ? c.ink : band?.line(c) ?? c.rule,
              ),
            ],
          ),
        ),
      );
    }

    final cells = [
      cell(null, all),
      for (final band in HeatBand.values.reversed)
        cell(band, counts[band] ?? 0),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        // Large text wraps to three and two cells.
        final perRow =
            MediaQuery.textScalerOf(context).scale(56) * 5 > box.maxWidth
            ? 3
            : 5;
        return Wrap(
          children: [
            for (final w in cells)
              SizedBox(
                width: (box.maxWidth / perRow).floorToDouble(),
                child: w,
              ),
          ],
        );
      },
    );
  }
}
