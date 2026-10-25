import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Original code-drawn pixel spellbook: no external art or runtime downloads.
class GuideCompanion extends StatefulWidget {
  final double size;
  const GuideCompanion({super.key, this.size = 60});
  @override
  State<GuideCompanion> createState() => _GuideCompanionState();
}

class _GuideCompanionState extends State<GuideCompanion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));
  bool _moving = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moving = !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (moving == _moving) return;
    _moving = moving;
    if (moving) {
      _idle.repeat();
    } else {
      _idle.stop();
      _idle.value = 0;
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
      label: 'Pip, your pixel spellbook guide',
      image: true,
      child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
              animation: _idle,
              builder: (_, __) => Transform.translate(
                  offset: Offset(
                      0, _moving ? math.sin(_idle.value * math.pi * 2) * 3 : 0),
                  child: CustomPaint(
                      painter: _BookPainter(_moving && _idle.value > .90))))));
}

class _BookPainter extends CustomPainter {
  final bool blink;
  _BookPainter(this.blink);
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 20, size.height / 20);
    final p = Paint()..isAntiAlias = false;
    void rect(double x, double y, double w, double h, int color) =>
        c.drawRect(Rect.fromLTWH(x, y, w, h), p..color = Color(color));
    rect(4, 17, 12, 1, 0x5538b7e8);
    rect(2, 4, 16, 11, 0xff100f1b);
    rect(3, 3, 14, 13, 0xff100f1b);
    rect(3, 4, 14, 11, 0xff926648);
    rect(4, 4, 12, 10, 0xff584181);
    rect(4, 4, 2, 10, 0xff38294f);
    rect(6, 4, 9, 1, 0xffad82be);
    rect(4, 14, 12, 1, 0xffdfc9a0);
    rect(5, 13, 11, 1, 0xfffaf0cf);
    rect(7, 7, 2, blink ? 1 : 2, 0xff66d8ee);
    rect(12, 7, 2, blink ? 1 : 2, 0xff66d8ee);
    rect(9, 10, 3, 1, 0xfff2ce82);
    rect(16, 8, 2, 3, 0xfff2ce82);
    rect(1, 2, 1, 3, 0xfff2ce82);
    rect(0, 3, 3, 1, 0xfff2ce82);
    rect(18, 1, 1, 3, 0xff38b7e8);
    rect(17, 2, 3, 1, 0xff38b7e8);
    c.restore();
  }

  @override
  bool shouldRepaint(_BookPainter old) => old.blink != blink;
}
