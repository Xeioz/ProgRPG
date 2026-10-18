import 'package:flutter/material.dart';

Path rpgOutlinePath(Rect r, double cut) => Path()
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

/// Shared stepped outline for Material cards, chips, app bars and buttons.
class RpgBorder extends OutlinedBorder {
  const RpgBorder(
      {super.side = const BorderSide(color: Color(0xffc99d63), width: 2)});
  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(6);
  @override
  RpgBorder copyWith({BorderSide? side}) => RpgBorder(side: side ?? this.side);
  @override
  ShapeBorder scale(double t) => RpgBorder(side: side.scale(t));
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      rpgOutlinePath(rect, 8);
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      rpgOutlinePath(rect.deflate(6), 6);
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false;
    canvas.drawPath(
        rpgOutlinePath(rect.deflate(1), 8),
        p
          ..color = const Color(0xff100f1b)
          ..strokeWidth = 2);
    canvas.drawPath(
        rpgOutlinePath(rect.deflate(3), 7),
        p
          ..color = side.color
          ..strokeWidth = side.width);
    canvas.drawPath(
        rpgOutlinePath(rect.deflate(5), 6),
        p
          ..color = Color.lerp(side.color, Colors.white, .25)!
          ..strokeWidth = 1);
  }
}
