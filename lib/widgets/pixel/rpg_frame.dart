import 'package:flutter/material.dart';
import '../../theme/pixel_theme.dart';

/// Resolution-independent stepped frames: artwork stays crisp at every density.
class RpgFrame extends StatelessWidget {
  final Widget child;
  final Color trim, background;
  final EdgeInsetsGeometry padding;
  final bool ornate;
  const RpgFrame(
      {super.key,
      required this.child,
      this.trim = const Color(0xffcbc7b4),
      this.background = const Color(0xff242037),
      this.padding = const EdgeInsets.all(12),
      this.ornate = false});
  @override
  Widget build(BuildContext context) => CustomPaint(
      foregroundPainter: _FramePainter(trim, ornate),
      child: ClipPath(
          clipper: _FrameClipper(),
          child: Material(
              color: background,
              child: Padding(padding: padding, child: child))));
}

Path _step(Rect r, double cut) => Path()
  ..moveTo(r.left + cut, r.top)
  ..lineTo(r.right - cut, r.top)
  ..lineTo(r.right - cut, r.top + cut / 2)
  ..lineTo(r.right - cut / 2, r.top + cut / 2)
  ..lineTo(r.right - cut / 2, r.top + cut)
  ..lineTo(r.right, r.top + cut)
  ..lineTo(r.right, r.bottom - cut)
  ..lineTo(r.right - cut / 2, r.bottom - cut)
  ..lineTo(r.right - cut / 2, r.bottom - cut / 2)
  ..lineTo(r.right - cut, r.bottom - cut / 2)
  ..lineTo(r.right - cut, r.bottom)
  ..lineTo(r.left + cut, r.bottom)
  ..lineTo(r.left + cut, r.bottom - cut / 2)
  ..lineTo(r.left + cut / 2, r.bottom - cut / 2)
  ..lineTo(r.left + cut / 2, r.bottom - cut)
  ..lineTo(r.left, r.bottom - cut)
  ..lineTo(r.left, r.top + cut)
  ..lineTo(r.left + cut / 2, r.top + cut)
  ..lineTo(r.left + cut / 2, r.top + cut / 2)
  ..lineTo(r.left + cut, r.top + cut / 2)
  ..close();

class _FrameClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _step(Offset.zero & size, 10);
  @override
  bool shouldReclip(_FrameClipper old) => false;
}

class _FramePainter extends CustomPainter {
  final Color trim;
  final bool ornate;
  _FramePainter(this.trim, this.ornate);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false;
    for (final layer in [
      (1.5, const Color(0xff100f1b), 3.0),
      (4.0, Color.lerp(trim, Colors.black, .35)!, 4.0),
      (6.0, trim, 2.0),
      (8.0, Color.lerp(trim, Colors.white, .3)!, 1.0),
      (10.0, const Color(0xff100f1b), 2.0),
    ]) {
      canvas.drawPath(
          _step(rect.deflate(layer.$1), 8),
          paint
            ..color = layer.$2
            ..strokeWidth = layer.$3);
    }
    if (ornate) {
      paint.style = PaintingStyle.fill;
      for (final x in [7.0, size.width - 17]) {
        for (final y in [7.0, size.height - 17]) {
          canvas.drawRect(Rect.fromLTWH(x, y, 10, 10), paint..color = trim);
          canvas.drawRect(Rect.fromLTWH(x + 3, y + 3, 4, 4),
              paint..color = const Color(0xff70502f));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      trim != old.trim || ornate != old.ornate;
}

class RpgIcon extends StatelessWidget {
  final String kind;
  final double size;
  final Color? color;
  const RpgIcon(this.kind, {super.key, this.size = 32, this.color});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _Sprite(kind, color))));
}

class _Sprite extends CustomPainter {
  final String kind;
  final Color? color;
  _Sprite(this.kind, this.color);
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 16, size.height / 16);
    final p = Paint()..isAntiAlias = false;
    void block(double x, double y, double w, double h, Color col) => c.drawRect(
        Rect.fromLTWH(x, y, w, h),
        p
          ..color = color == null || col == PixelColors.bgCanvas
              ? col
              : Color.lerp(col, color, .75)!);
    const gold = Color(0xffe8b85c),
        light = Color(0xfff1e3b5),
        blue = Color(0xff58add0);
    switch (kind) {
      case 'hero':
        block(4, 1, 8, 7, gold);
        block(5, 3, 2, 2, PixelColors.bgCanvas);
        block(9, 3, 2, 2, PixelColors.bgCanvas);
        block(6, 6, 4, 1, PixelColors.bgCanvas);
        block(3, 8, 10, 6, const Color(0xff668bc6));
        block(1, 9, 3, 4, gold);
        block(12, 9, 3, 4, gold);
        block(4, 14, 3, 2, const Color(0xff60507b));
        block(9, 14, 3, 2, const Color(0xff60507b));
      case 'folder':
        block(1, 4, 14, 11, const Color(0xff8b6637));
        block(2, 2, 6, 3, gold);
        block(2, 5, 12, 9, gold);
        block(2, 5, 12, 1, light);
      case 'book':
        block(2, 1, 12, 14, const Color(0xff3c7156));
        block(4, 2, 9, 11, const Color(0xff8bbe78));
        block(6, 5, 5, 1, light);
        block(6, 8, 5, 1, light);
        block(4, 13, 9, 1, light);
      case 'crystal':
        block(6, 1, 4, 2, light);
        block(4, 3, 8, 3, blue);
        block(3, 6, 10, 4, blue);
        block(5, 10, 6, 3, blue);
        block(7, 13, 2, 2, blue);
        block(5, 4, 2, 6, light);
      case 'timer':
        block(6, 0, 4, 2, gold);
        block(7, 2, 2, 2, gold);
        block(4, 4, 8, 1, light);
        block(2, 6, 2, 6, light);
        block(12, 6, 2, 6, light);
        block(4, 13, 8, 1, light);
        block(7, 6, 2, 4, gold);
        block(9, 9, 2, 2, gold);
      case 'stats':
        block(1, 10, 3, 5, const Color(0xffcc6871));
        block(6, 6, 3, 9, gold);
        block(11, 1, 3, 14, const Color(0xff8bbe78));
      case 'plus':
        block(6, 1, 4, 14, gold);
        block(1, 6, 14, 4, gold);
      case 'gear':
        block(5, 1, 6, 14, const Color(0xffac9cbf));
        block(1, 5, 14, 6, const Color(0xffac9cbf));
        block(3, 3, 10, 10, const Color(0xffac9cbf));
        block(6, 6, 4, 4, PixelColors.bgCanvas);
      default:
        for (var i = 0; i < 10; i++) {
          block(3.0 + i, 11.0 - i, 2, 2, light);
        }
        block(2, 9, 5, 2, gold);
        block(5, 12, 2, 3, gold);
        block(1, 13, 3, 3, const Color(0xff8b6637));
    }
  }

  @override
  bool shouldRepaint(_Sprite old) => old.kind != kind || old.color != color;
}
