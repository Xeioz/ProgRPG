import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../pip_overlay.dart' show PipMood, PipMoodPainter;

/// Original code-drawn pixel spellbook companion (Pip).
/// Supports live moods and quantized retro idle floating with RepaintBoundary
/// isolation so Android stays silky-smooth.
class GuideCompanion extends StatefulWidget {
  final double size;
  final PipMood mood;
  const GuideCompanion({
    super.key,
    this.size = 60,
    this.mood = PipMood.greeting,
  });

  @override
  State<GuideCompanion> createState() => _GuideCompanionState();
}

class _GuideCompanionState extends State<GuideCompanion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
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
        child: RepaintBoundary(
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: AnimatedBuilder(
              animation: _idle,
              builder: (_, __) => Transform.translate(
                offset: Offset(
                  0,
                  _moving ? math.sin(_idle.value * math.pi * 2) * 3 : 0,
                ),
                child: CustomPaint(
                  painter: PipMoodPainter(
                    mood: widget.mood,
                    blink: _moving && _idle.value > .90,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
