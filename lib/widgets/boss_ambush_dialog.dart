import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../models/weekly_boss.dart';
import '../services/app_sounds.dart';
import '../theme/pixel_theme.dart';
import 'pip_overlay.dart';
import 'pixel/pixel_widgets.dart';
import 'pixel/rpg_frame.dart';

enum BossAmbushAction { counter, dodge }

/// Interactive Boss Ambush popup shown on app open when unfinished Main Quests
/// are waiting. The Boss lunges in with an animated punch + screen shake +
/// impact shockwave, and the player can tap the Boss or COUNTER STRIKE to slash
/// back before jumping straight into the quest.
class BossAmbushDialog extends StatefulWidget {
  final WeeklyBossSpec boss;
  final Task mainQuest;
  final int unfinishedCount;
  final bool overdue;

  const BossAmbushDialog({
    super.key,
    required this.boss,
    required this.mainQuest,
    required this.unfinishedCount,
    required this.overdue,
  });

  static Future<BossAmbushAction?> show(
    BuildContext context, {
    required WeeklyBossSpec boss,
    required Task mainQuest,
    required int unfinishedCount,
    required bool overdue,
  }) =>
      showGeneralDialog<BossAmbushAction>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Dismiss boss ambush',
        barrierColor: Colors.black.withValues(alpha: 0.72),
        transitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, __, ___) => BossAmbushDialog(
          boss: boss,
          mainQuest: mainQuest,
          unfinishedCount: unfinishedCount,
          overdue: overdue,
        ),
        transitionBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
            ),
            child: child,
          ),
        ),
      );

  @override
  State<BossAmbushDialog> createState() => _BossAmbushDialogState();
}

class _BossAmbushDialogState extends State<BossAmbushDialog>
    with TickerProviderStateMixin {
  late final AnimationController _attack = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  late final AnimationController _counter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  bool _countered = false;
  int _pokeHits = 0;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    if (!_inTest) {
      _attack.forward();
    } else {
      _attack.value = 1.0;
    }
  }

  @override
  void dispose() {
    _attack.dispose();
    _counter.dispose();
    super.dispose();
  }

  void _tapBossCounter() {
    AppSounds.click();
    setState(() {
      _pokeHits++;
    });
    if (!_inTest && !MediaQuery.disableAnimationsOf(context)) {
      _counter.forward(from: 0);
    }
  }

  Future<void> _onStrikeBack() async {
    if (_countered) return;
    AppSounds.click();
    setState(() => _countered = true);
    if (!_inTest && !MediaQuery.disableAnimationsOf(context)) {
      await _counter.forward(from: 0);
    }
    notifyPipCelebration(
      'WHOA! Nice counter-attack! Let\'s crush "${widget.mainQuest.title}"!',
    );
    if (mounted) Navigator.of(context).pop(BossAmbushAction.counter);
  }

  void _onDodge() {
    AppSounds.click();
    Navigator.of(context).pop(BossAmbushAction.dodge);
  }

  String _ambushLine() {
    final q = widget.mainQuest.title;
    if (_pokeHits >= 2) {
      return 'OW! Stop poking me and go finish "$q" already!!';
    }
    if (_pokeHits == 1) {
      return 'HEY! Fighting back?! Prove it by clearing "$q"!';
    }
    if (widget.overdue) {
      return 'SMASH!! "$q" is OVERDUE! Did you think I wouldn\'t notice?!';
    }
    final extra = widget.unfinishedCount > 1
        ? ' (${widget.unfinishedCount} Main Quests waiting!)'
        : '';
    return 'AMBUSH!! "$q" is still unfinished$extra — take THIS!!';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_attack, _counter]),
              builder: (_, __) {
                final a = _attack.value;
                // Boss lunges in (0..0.38), punches impact at 0.38..0.68, settles 0.68..1.0
                final impactWindow =
                    a >= 0.32 && a <= 0.78 ? (a - 0.32) / 0.46 : 0.0;
                final shakeMag = a >= 0.32 && a <= 0.72
                    ? (1.0 - (a - 0.32) / 0.40) * 11.0
                    : 0.0;
                final shakeX = math.sin(a * math.pi * 14) * shakeMag;
                final shakeY = math.cos(a * math.pi * 11) * (shakeMag * 0.45);
                final flashAlpha = a >= 0.32 && a <= 0.56
                    ? math.sin(((a - 0.32) / 0.24) * math.pi) * 0.35
                    : 0.0;

                // Boss sprite lunge + counter knockback
                final lungeScale = a < 0.35
                    ? 0.85 + (a / 0.35) * 0.35
                    : a < 0.60
                        ? 1.20 - ((a - 0.35) / 0.25) * 0.20
                        : 1.0;
                final counterShake = _counter.isAnimating
                    ? math.sin(_counter.value * math.pi * 8) *
                        (1 - _counter.value) *
                        10.0
                    : 0.0;
                final counterFlash =
                    _counter.isAnimating && _counter.value < 0.45;

                return Transform.translate(
                  offset: Offset(shakeX, shakeY),
                  child: Material(
                    color: Colors.transparent,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        RpgFrame(
                          ornate: true,
                          trim: _countered
                              ? palette.positive
                              : widget.overdue
                                  ? palette.danger
                                  : palette.warning,
                          background: palette.bgCard,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    widget.overdue
                                        ? 'BOSS AMBUSH · OVERDUE!'
                                        : 'BOSS AMBUSH!',
                                    style: PixelFonts.title(
                                      size: 14,
                                      color: palette.danger,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              // Interactive Boss Arena (tap Boss to counter-poke!)
                              Center(
                                child: GestureDetector(
                                  onTap: _tapBossCounter,
                                  child: SizedBox(
                                    width: 144,
                                    height: 122,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      clipBehavior: Clip.none,
                                      children: [
                                        if (impactWindow > 0 &&
                                            impactWindow < 1)
                                          Positioned.fill(
                                            child: CustomPaint(
                                              painter: _ImpactBurstPainter(
                                                progress: impactWindow,
                                                color: palette.danger,
                                              ),
                                            ),
                                          ),
                                        Transform.translate(
                                          offset: Offset(counterShake, 0),
                                          child: Transform.scale(
                                            scale: lungeScale,
                                            child: Image.asset(
                                              widget.boss.asset,
                                              width: 108,
                                              height: 108,
                                              cacheWidth: 216,
                                              fit: BoxFit.contain,
                                              filterQuality: FilterQuality.none,
                                              color: counterFlash
                                                  ? palette.accent
                                                      .withValues(alpha: 0.6)
                                                  : null,
                                              colorBlendMode: counterFlash
                                                  ? BlendMode.srcATop
                                                  : BlendMode.dst,
                                            ),
                                          ),
                                        ),
                                        if (_counter.isAnimating &&
                                            _counter.value < 0.7)
                                          Positioned.fill(
                                            child: CustomPaint(
                                              painter: _CounterSlashPainter(
                                                (_counter.value / 0.7)
                                                    .clamp(0.0, 1.0),
                                              ),
                                            ),
                                          ),
                                        if (impactWindow > 0.05 &&
                                            impactWindow < 0.85)
                                          Positioned(
                                            top: 4 - impactWindow * 16,
                                            child: Text(
                                              'SMASH!',
                                              style: PixelFonts.title(
                                                size: 16,
                                                color: palette.warning,
                                              ).copyWith(
                                                shadows: const [
                                                  Shadow(
                                                    color: Colors.black,
                                                    offset: Offset(2, 2),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        if (_counter.isAnimating)
                                          Positioned(
                                            top: 2 - _counter.value * 22,
                                            child: Text(
                                              _countered
                                                  ? 'COUNTER!'
                                                  : 'WHACK!',
                                              style: PixelFonts.title(
                                                size: 15,
                                                color: palette.positive,
                                              ).copyWith(
                                                shadows: const [
                                                  Shadow(
                                                    color: Colors.black,
                                                    offset: Offset(2, 2),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Text(
                                'Tap ${widget.boss.name} to hit back!',
                                textAlign: TextAlign.center,
                                style: PixelFonts.body(
                                  size: 12,
                                  color: palette.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.bgCanvas,
                                  border: Border.all(
                                    color: palette.danger,
                                    width: 1.5,
                                  ),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  '“${_ambushLine()}”',
                                  textAlign: TextAlign.center,
                                  style: PixelFonts.body(
                                    size: 14,
                                    color: palette.textBright,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: PixelButton(
                                      label: 'DODGE',
                                      color: palette.border,
                                      onPressed: _onDodge,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: PixelButton(
                                      label: 'STRIKE BACK',
                                      color: palette.positive,
                                      onPressed: _onStrikeBack,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (flashAlpha > 0.01)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: palette.danger
                                      .withValues(alpha: flashAlpha),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ImpactBurstPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _ImpactBurstPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final p = Paint()
      ..color = color.withValues(alpha: alpha * 0.85)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false;

    final r = 18.0 + progress * 54.0;
    canvas.drawRect(
      Rect.fromCenter(center: center, width: r * 2, height: r * 1.5),
      p,
    );

    final rayPaint = Paint()
      ..color = const Color(0xFFFFD166).withValues(alpha: alpha)
      ..strokeWidth = 3.0
      ..isAntiAlias = false;
    for (var i = 0; i < 8; i++) {
      final angle = i * (math.pi / 4);
      final inner = 16.0 + progress * 22.0;
      final outer = 30.0 + progress * 44.0;
      canvas.drawLine(
        center + Offset(math.cos(angle) * inner, math.sin(angle) * inner),
        center + Offset(math.cos(angle) * outer, math.sin(angle) * outer),
        rayPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ImpactBurstPainter old) =>
      old.progress != progress;
}

class _CounterSlashPainter extends CustomPainter {
  final double progress;
  const _CounterSlashPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFFFF6CC)
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.square
      ..isAntiAlias = false;
    final x1 = size.width * 0.12;
    final y1 = size.height * 0.85;
    final x2 = x1 + (size.width * 0.76) * progress;
    final y2 = y1 - (size.height * 0.72) * progress;
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), p);
  }

  @override
  bool shouldRepaint(covariant _CounterSlashPainter old) =>
      old.progress != progress;
}
