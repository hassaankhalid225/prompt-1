import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/icon.dart';
import 'package:tapish/core/design/icons.g.dart';
import 'package:tapish/core/design/tokens.g.dart';

export 'package:tapish/core/design/icon.dart';
export 'package:tapish/core/design/icons.g.dart';
export 'package:tapish/core/design/tokens.g.dart';

/// Paper (light) and Coal (dark).
abstract final class TapishTheme {
  static final ThemeData paper = _build(TapishColors.paper, Brightness.light);
  static final ThemeData coal = _build(TapishColors.coal, Brightness.dark);

  static ThemeData _build(TapishColors c, Brightness brightness) {
    final scheme =
        (brightness == Brightness.light
                ? const ColorScheme.light()
                : const ColorScheme.dark())
            .copyWith(
              primary: c.action,
              onPrimary: c.onAction,
              surface: c.bg,
              onSurface: c.ink,
              error: c.crimson,
              onError: c.onCrimson,
              outline: c.ruleStrong,
              outlineVariant: c.rule,
            );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      fontFamily: 'SchibstedGrotesk',
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      extensions: [c],
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.ink,
        selectionColor: c.ink.withValues(alpha: .18),
        selectionHandleColor: c.ink,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.inverse,
          borderRadius: BorderRadius.circular(TapishRadius.sm),
        ),
        textStyle: TapishType.caption.copyWith(color: c.onInverse),
        waitDuration: const Duration(milliseconds: 400),
      ),
    );
  }
}

/// Fixed times. Movement uses [TapishMotion.of] so that reduced motion turns
/// it into a cut.
abstract final class TapishMotion {
  static const fast = Duration(milliseconds: 140);
  static const base = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 360);
  static const curve = Cubic(.2, 0, 0, 1);

  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

extension TapishThemeContext on BuildContext {
  TapishColors get colors => Theme.of(this).extension<TapishColors>()!;

  /// The one soft shadow: raised cards and floating bars.
  List<BoxShadow> get elevation => Theme.of(this).brightness == Brightness.light
      ? const [
          BoxShadow(
            color: Color.fromRGBO(20, 24, 31, .05),
            offset: Offset(0, 1),
            blurRadius: 2,
          ),
          BoxShadow(
            color: Color.fromRGBO(20, 24, 31, .26),
            offset: Offset(0, 12),
            blurRadius: 28,
            spreadRadius: -14,
          ),
        ]
      : const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, .8),
            offset: Offset(0, 16),
            blurRadius: 32,
            spreadRadius: -16,
          ),
        ];
}

extension TapishTextStyle on TextStyle {
  /// The same role in another weight.
  TextStyle weight(double value) => copyWith(
    fontVariations: [
      FontVariation('wght', value),
      ...?fontVariations?.where((v) => v.axis != 'wght'),
    ],
  );
}

/// The four heat bands. A band is never shown by colour alone.
enum HeatBand {
  cold(1.5, TapishIcons.glyphHeatCold),
  mild(2, TapishIcons.glyphHeatMild),
  warm(3, TapishIcons.glyphHeatWarm),
  hot(4, TapishIcons.glyphHeatHot);

  const HeatBand(this.weight, this.glyph);

  factory HeatBand.of(int score) => switch (score) {
    >= 80 => hot,
    >= 60 => warm,
    >= 40 => mild,
    _ => cold,
  };

  final double weight;
  final TapishIconData glyph;

  Color line(TapishColors c) => switch (this) {
    cold => c.heatColdLine,
    mild => c.heatMildLine,
    warm => c.heatWarmLine,
    hot => c.heatHotLine,
  };

  Color text(TapishColors c) => switch (this) {
    cold => c.heatColdText,
    mild => c.heatMildText,
    warm => c.heatWarmText,
    hot => c.heatHotText,
  };
}
