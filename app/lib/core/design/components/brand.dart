import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';

/// The warming T: its crossbar grows heavier toward its end, and the last
/// third is ember. The only place the brand ember appears.
class BrandSymbol extends StatelessWidget {
  const BrandSymbol({super.key, this.size = 32});

  static const _ember = Color(0xFFE2540A);

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      children: [
        TapishIcon(
          const TapishIconData('symbol', 24, [
            TapishIconPath(
              'M3 8.6 15.2 5.482V10H3zM10.4 10h3.2v10.5h-3.2z',
              stroke: 0,
              fill: true,
            ),
          ]),
          size: size,
          color: context.colors.ink,
        ),
        TapishIcon(
          const TapishIconData('symbol-ember', 24, [
            TapishIconPath('M15.2 5.482 21 4V10h-5.8z', stroke: 0, fill: true),
          ]),
          size: size,
          color: _ember,
        ),
      ],
    ),
  );
}
