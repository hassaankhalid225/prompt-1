import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';

/// The small-capitals label. Read by a screen reader in its normal form.
class Overline extends StatelessWidget {
  const Overline(this.text, {super.key, this.color, this.struck = false});

  final String text;
  final Color? color;
  final bool struck;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    semanticsLabel: text,
    style: TapishType.overline.copyWith(
      color: color ?? context.colors.ink2,
      decoration: struck ? TextDecoration.lineThrough : null,
      decorationThickness: TapishStroke.emphasis,
    ),
  );
}

/// A number or amount that lines up in a column. Tabular figures are applied
/// to the digits only, so the commas and points keep their natural width.
class TabularText extends StatelessWidget {
  const TabularText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (final m in RegExp(r'\d+|\D+').allMatches(text))
          TextSpan(
            text: m[0],
            style: RegExp(r'\d').hasMatch(m[0]!)
                ? const TextStyle(fontFeatures: [FontFeature.tabularFigures()])
                : null,
          ),
      ],
    ),
    semanticsLabel: text,
    textAlign: textAlign,
    style: TapishType.numeralTable
        .copyWith(color: context.colors.ink)
        .merge(style),
  );
}
