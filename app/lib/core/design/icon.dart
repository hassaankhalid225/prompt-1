import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:path_parsing/path_parsing.dart';

/// One path of an icon, in the coordinates of the icon's grid.
@immutable
class TapishIconPath {
  const TapishIconPath(
    this.data, {
    required this.stroke,
    this.fill = false,
    this.evenOdd = false,
  });

  final String data;
  final double stroke;
  final bool fill;
  final bool evenOdd;
}

/// An icon drawn for this product: 24 grid for icons, 12 grid for glyphs.
@immutable
class TapishIconData {
  const TapishIconData(this.name, this.grid, this.paths);

  final String name;
  final double grid;
  final List<TapishIconPath> paths;
}

/// Draws a [TapishIconData] in the current text colour. It is decoration
/// unless a [label] is given.
class TapishIcon extends StatelessWidget {
  const TapishIcon(this.icon, {super.key, this.size, this.color, this.label});

  final TapishIconData icon;
  final double? size;
  final Color? color;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style;
    final side = size ?? (icon.grid == 12 ? 12.0 : 20.0);
    final paint = CustomPaint(
      size: Size.square(side),
      painter: _IconPainter(
        icon,
        color ?? style.color ?? const Color(0xFF14181F),
      ),
    );
    return label == null
        ? ExcludeSemantics(child: paint)
        : Semantics(label: label, image: true, child: paint);
  }
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.icon, this.color);

  static final _cache = <String, ui.Path>{};

  final TapishIconData icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / icon.grid);
    for (final p in icon.paths) {
      final path = _cache.putIfAbsent(p.data, () {
        final proxy = _PathProxy();
        writeSvgPathDataToPath(p.data, proxy);
        return proxy.path;
      })..fillType = p.evenOdd ? PathFillType.evenOdd : PathFillType.nonZero;
      if (p.fill) canvas.drawPath(path, Paint()..color = color);
      if (p.stroke > 0) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = p.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.icon != icon || old.color != color;
}

class _PathProxy extends PathProxy {
  final path = ui.Path();

  @override
  void close() => path.close();

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}
