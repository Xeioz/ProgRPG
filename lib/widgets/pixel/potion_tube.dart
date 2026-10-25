import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'pixel_motion.dart';

/// Chart values remain numeric; only their visual vessel changes.
class PotionTube extends StatelessWidget {
  final List<double> fractions;
  final List<Color> colors;
  final bool selected;
  final double height;
  const PotionTube(
      {super.key,
      required this.fractions,
      required this.colors,
      this.selected = false,
      this.height = 120});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox(
          width: 38,
          height: height,
          child: PixelValues(
              values: fractions,
              builder: (context, values, phase) => CustomPaint(
                  painter: _PotionPainter(
                      values,
                      colors,
                      selected,
                      phase > .8 &&
                          phase < 1 &&
                          fractions.any((v) => v > 0))))));
}

class _PotionPainter extends CustomPainter {
  final List<double> fractions;
  final List<Color> colors;
  final bool selected;
  final bool sparkle;
  _PotionPainter(this.fractions, this.colors, this.selected, this.sparkle);
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 14, size.height / 48);
    final p = Paint()..isAntiAlias = false;
    void block(double x, double y, double w, double h, Color color) =>
        c.drawRect(Rect.fromLTWH(x, y, w, h), p..color = color);
    final outline = Path()
      ..moveTo(4, 7)
      ..lineTo(10, 7)
      ..lineTo(10, 10)
      ..lineTo(12, 10)
      ..lineTo(12, 42)
      ..lineTo(11, 45)
      ..lineTo(9, 47)
      ..lineTo(5, 47)
      ..lineTo(3, 45)
      ..lineTo(2, 42)
      ..lineTo(2, 10)
      ..lineTo(4, 10)
      ..close();
    c.drawPath(outline, p..color = const Color(0xff10111b));
    block(3, 11, 8, 32, const Color(0xff202b3e));
    block(4, 42, 6, 3, const Color(0xff202b3e));
    c.save();
    c.clipPath(outline);
    double cursor = 44;
    for (var i = 0; i < fractions.length; i++) {
      final amount =
          (fractions[i].clamp(0, 1) * 32).clamp(0, cursor - 11).toDouble();
      if (amount <= 0) continue;
      block(3, cursor - amount, 8, amount, colors[i]);
      block(4, cursor - amount, 6, 1, Color.lerp(colors[i], Colors.white, .4)!);
      for (final offset in [3.0, 9.0, 17.0, 25.0]) {
        if (offset < amount) {
          block(offset == 9 ? 8 : 5, cursor - offset, 1, 1,
              Color.lerp(colors[i], Colors.white, .6)!);
        }
      }
      cursor -= amount;
    }
    c.restore();
    if (sparkle) {
      block(11, 4, 3, 1, const Color(0xffffd45c));
      block(12, 3, 1, 3, const Color(0xffffd45c));
    }
    c.drawPath(
        outline,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color =
              selected ? const Color(0xfff4b41b) : const Color(0xff95bfd8));
    p.style = PaintingStyle.fill;
    block(4, 12, 1, 29, const Color(0xffd1eaf1));
    block(4, 43, 1, 1, const Color(0xffd1eaf1));
    block(3, 6, 8, 2, const Color(0xffb6d7e5));
    block(4, 1, 6, 5, const Color(0xff936338));
    block(4, 1, 6, 1, const Color(0xffc68e51));
    block(5, 3, 1, 1, const Color(0xff62412c));
    block(8, 4, 2, 1, const Color(0xff62412c));
  }

  @override
  bool shouldRepaint(_PotionPainter old) =>
      sparkle != old.sparkle ||
      selected != old.selected ||
      !listEquals(fractions, old.fractions) ||
      !listEquals(colors, old.colors);
}
