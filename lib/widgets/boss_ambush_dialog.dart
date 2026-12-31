import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../models/weekly_boss.dart';
import '../services/app_sounds.dart';
import '../theme/pixel_theme.dart';
import 'pip_overlay.dart';
import 'pixel/craft/rpg_craft.dart';

enum BossAmbushAction { counter, dodge }

/// Dramatic frameless Boss Ambush overlay matching Reference #2:
/// The Boss's attack sprite bursts straight over the dimmed Home UI with
/// golden impact arcs & debris sparks, anchored above a crimson velvet damask
/// ambush box (wood/vine/sapphire trim), scared Pip peeking over the right
/// corner, and chunky 3D chiseled-stone DODGE / emerald STRIKE BACK buttons.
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
        barrierColor: Colors.black.withValues(alpha: 0.45),
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => BossAmbushDialog(
          boss: boss,
          mainQuest: mainQuest,
          unfinishedCount: unfinishedCount,
          overdue: overdue,
        ),
        transitionBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(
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
    duration: const Duration(milliseconds: 880),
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
    setState(() => _pokeHits++);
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
    return 'AMBUSH!! $q is still unfinished$extra — take THIS!!';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final craft = context.craft;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 368),
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_attack, _counter]),
              builder: (_, __) {
                final a = _attack.value;
                final impactWindow =
                    a >= 0.30 && a <= 0.78 ? (a - 0.30) / 0.48 : 0.0;
                final shakeMag = a >= 0.30 && a <= 0.70
                    ? (1.0 - (a - 0.30) / 0.40) * 10.0
                    : 0.0;
                final shakeX = math.sin(a * math.pi * 14) * shakeMag;
                final shakeY = math.cos(a * math.pi * 11) * (shakeMag * 0.4);

                final lungeScale = a < 0.35
                    ? 0.84 + (a / 0.35) * 0.28
                    : a < 0.62
                        ? 1.12 - ((a - 0.35) / 0.27) * 0.12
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Frameless Dramatic Boss Attack Burst!
                        Center(
                          child: GestureDetector(
                            onTap: _tapBossCounter,
                            child: SizedBox(
                              width: 248,
                              height: 224,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  // Ambient golden impact slash arcs framing the Boss attack
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: CustomPaint(
                                        painter: _AmbushSlashAuraPainter(
                                          impactProgress: impactWindow,
                                          goldColor: craft.goldGlow,
                                          dangerColor: palette.danger,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Transform.translate(
                                    offset: Offset(counterShake, 0),
                                    child: Transform.scale(
                                      scale: lungeScale,
                                      child: Image.asset(
                                        widget.boss.attackAsset,
                                        width: 214,
                                        height: 214,
                                        cacheWidth: 428,
                                        fit: BoxFit.contain,
                                        filterQuality: FilterQuality.none,
                                        color: counterFlash
                                            ? craft.goldGlow
                                                .withValues(alpha: 0.55)
                                            : null,
                                        colorBlendMode: counterFlash
                                            ? BlendMode.srcATop
                                            : BlendMode.dst,
                                        errorBuilder: (_, __, ___) =>
                                            Image.asset(
                                          widget.boss.asset,
                                          width: 180,
                                          height: 180,
                                          fit: BoxFit.contain,
                                          filterQuality: FilterQuality.none,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_counter.isAnimating &&
                                      _counter.value < 0.72)
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: CustomPaint(
                                          painter: _CounterSlashPainter(
                                            (_counter.value / 0.72)
                                                .clamp(0.0, 1.0),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (_counter.isAnimating)
                                    Positioned(
                                      top: 6 - _counter.value * 22,
                                      child: Text(
                                        _countered ? 'COUNTER!' : 'WHACK!',
                                        style: PixelFonts.title(
                                          size: 16,
                                          color: craft.emeraldLight,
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
                        const SizedBox(height: 6),
                        // 2. Crimson Velvet Damask Ambush Box + Scared Pip peeking
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            RpgCraftFrame(
                              style: RpgCraftStyle.ambushCrimson,
                              padding:
                                  const EdgeInsets.fromLTRB(18, 14, 18, 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.overdue
                                        ? 'BOSS AMBUSH · OVERDUE!'
                                        : 'BOSS AMBUSH!',
                                    textAlign: TextAlign.center,
                                    style: PixelFonts.label(
                                      size: 12.5,
                                      color: craft.goldGlow,
                                    ).copyWith(
                                      letterSpacing: 1.0,
                                      shadows: const [
                                        Shadow(
                                          color: Colors.black87,
                                          offset: Offset(0, 1.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _ambushLine(),
                                    textAlign: TextAlign.center,
                                    style: PixelFonts.body(
                                      size: 15.5,
                                      color: const Color(0xFFFFF8EE),
                                    ).copyWith(
                                      fontWeight: FontWeight.w700,
                                      height: 1.45,
                                      shadows: const [
                                        Shadow(
                                          color: Colors.black87,
                                          offset: Offset(0, 1.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Scared Pip nervously peeking over the right corner
                            const Positioned(
                              right: -12,
                              bottom: -14,
                              child: IgnorePointer(
                                child: SizedBox(
                                  width: 46,
                                  height: 46,
                                  child: CustomPaint(
                                    painter: PipMoodPainter(
                                      mood: PipMood.scared,
                                      blink: false,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // 3. Chunky 3D Stone DODGE + 3D Emerald STRIKE BACK
                        Row(
                          children: [
                            Expanded(
                              child: RpgCraftButton(
                                label: 'DODGE',
                                style: RpgButtonStyle.chiseledStone,
                                fontSize: 15,
                                onPressed: _onDodge,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: RpgCraftButton(
                                label: 'STRIKE BACK',
                                style: RpgButtonStyle.emerald3D,
                                fontSize: 15,
                                onPressed: _onStrikeBack,
                              ),
                            ),
                          ],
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

class _AmbushSlashAuraPainter extends CustomPainter {
  final double impactProgress;
  final Color goldColor;
  final Color dangerColor;

  const _AmbushSlashAuraPainter({
    required this.impactProgress,
    required this.goldColor,
    required this.dangerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.52);
    final burst = impactProgress > 0 && impactProgress < 1
        ? (1.0 - impactProgress)
        : 0.55;

    // Dramatic warm golden action arcs around the attacking boss
    final arcPaint = Paint()
      ..color = goldColor.withValues(alpha: 0.45 * burst + 0.22)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center + const Offset(-14, 0), radius: 82),
      -math.pi * 0.85,
      math.pi * 0.52,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center + const Offset(10, -4), radius: 86),
      -math.pi * 0.22,
      math.pi * 0.48,
      false,
      arcPaint,
    );

    // Crisp pixel spark flecks radiating outward
    final sparkPaint = Paint()
      ..color = goldColor.withValues(alpha: 0.85)
      ..isAntiAlias = false;
    const sparks = [
      Offset(-78, -42),
      Offset(84, -36),
      Offset(-88, 18),
      Offset(82, 24),
      Offset(-54, -76),
      Offset(62, -68),
      Offset(-64, 58),
      Offset(66, 52),
    ];
    for (final s in sparks) {
      final pos = center + s;
      canvas.drawRect(Rect.fromCenter(center: pos, width: 4, height: 4), sparkPaint);
    }

    if (impactProgress > 0 && impactProgress < 1) {
      final ring = Paint()
        ..color = dangerColor.withValues(alpha: (1 - impactProgress) * 0.65)
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(center, 44 + impactProgress * 64, ring);
    }
  }

  @override
  bool shouldRepaint(covariant _AmbushSlashAuraPainter old) =>
      old.impactProgress != impactProgress;
}

class _CounterSlashPainter extends CustomPainter {
  final double progress;
  const _CounterSlashPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFFFF6CC)
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.square
      ..isAntiAlias = false;
    final x1 = size.width * 0.14;
    final y1 = size.height * 0.84;
    final x2 = x1 + (size.width * 0.72) * progress;
    final y2 = y1 - (size.height * 0.70) * progress;
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), p);
  }

  @override
  bool shouldRepaint(covariant _CounterSlashPainter old) =>
      old.progress != progress;
}
