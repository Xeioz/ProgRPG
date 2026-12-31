import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../models/weekly_boss.dart';
import '../services/app_sounds.dart';
import '../theme/pixel_theme.dart';
import 'pip_overlay.dart';
import 'pixel/pixel_widgets.dart';

enum BossAmbushAction { counter, dodge }

/// Frameless, borderless dramatic Boss Ambush popup shown on app open when
/// unfinished Main Quests are waiting. Each of the 3 bosses pops out directly
/// onto the screen with its own unique attack-pose art & attack animation:
/// - Iron Moss Golem: seismic forward fist-smash zoom + earthquake shake
/// - Crimson Void Drake: diagonal aerial inferno swoop-dive + flame slash burst
/// - Phantom Rune Lich: levitating arcane hex surge + crackling lightning arcs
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
        barrierColor: const Color(0xDD0A0912),
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => BossAmbushDialog(
          boss: boss,
          mainQuest: mainQuest,
          unfinishedCount: unfinishedCount,
          overdue: overdue,
        ),
        transitionBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: child,
        ),
      );

  @override
  State<BossAmbushDialog> createState() => _BossAmbushDialogState();
}

class _BossAmbushDialogState extends State<BossAmbushDialog>
    with TickerProviderStateMixin {
  late final AnimationController _attack = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 920),
  );
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final AnimationController _counter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  bool _countered = false;
  int _pokeHits = 0;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    if (!_inTest) {
      _attack.forward().then((_) {
        if (mounted) _idle.repeat();
      });
    } else {
      _attack.value = 1.0;
    }
  }

  @override
  void dispose() {
    _attack.dispose();
    _idle.dispose();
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
      return 'AMBUSH!! $q is OVERDUE! Did you think I wouldn\'t notice?!';
    }
    final extra = widget.unfinishedCount > 1
        ? ' (${widget.unfinishedCount} Main Quests waiting!)'
        : '';
    return 'AMBUSH!! $q is still unfinished$extra — take THIS!!';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final screenW = MediaQuery.sizeOf(context).width;
    final bossSize = (screenW * 0.78).clamp(220.0, 310.0);

    final bossSprite = Image.asset(
      widget.boss.attackAsset,
      width: bossSize,
      height: bossSize,
      cacheWidth: (bossSize * 1.8).round(),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none,
      errorBuilder: (_, __, ___) => Image.asset(
        widget.boss.asset,
        width: bossSize * 0.8,
        height: bossSize * 0.8,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
      ),
    );

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([_attack, _idle, _counter]),
            child: bossSprite,
            builder: (_, cachedBoss) {
              final a = _attack.value;
              final idleVal = _idle.value;

              // Unique attack choreography per Boss!
              double entryDx = 0;
              double entryDy = 0;
              double entryScale = 1.0;
              double shakeMag = 0;
              double impactWindow = 0;

              if (widget.boss.id == 'void_drake') {
                // Crimson Void Drake: diagonal swoop dive from upper-right!
                final dive = Curves.easeOutBack.transform((a / 0.55).clamp(0.0, 1.0));
                entryDx = (1.0 - dive) * 78.0;
                entryDy = (1.0 - dive) * -86.0 +
                    math.sin(idleVal * math.pi * 2) * 5.0;
                entryScale = 0.65 + dive * 0.42;
                if (a > 0.55) {
                  entryScale = 1.07 - ((a - 0.55) / 0.45) * 0.07;
                }
                impactWindow = a >= 0.34 && a <= 0.80 ? (a - 0.34) / 0.46 : 0.0;
                shakeMag = a >= 0.34 && a <= 0.70
                    ? (1.0 - (a - 0.34) / 0.36) * 10.0
                    : 0.0;
              } else if (widget.boss.id == 'rune_lich') {
                // Phantom Rune Lich: eerie levitating surge + crackling phase!
                final surge = Curves.easeOutCubic.transform((a / 0.50).clamp(0.0, 1.0));
                entryDy = (1.0 - surge) * -48.0 +
                    math.sin(idleVal * math.pi * 2) * 7.0;
                entryDx = math.cos(idleVal * math.pi * 2) * 3.0;
                entryScale = 0.72 + surge * 0.34;
                if (a > 0.50) {
                  entryScale = 1.06 - ((a - 0.50) / 0.50) * 0.06;
                }
                impactWindow = a >= 0.30 && a <= 0.85 ? (a - 0.30) / 0.55 : 0.0;
                shakeMag = a >= 0.32 && a <= 0.66
                    ? (1.0 - (a - 0.32) / 0.34) * 8.0
                    : 0.0;
              } else {
                // Iron Moss Golem: heavy seismic fist-smash forward lunge!
                if (a < 0.36) {
                  final p = Curves.easeInExpo.transform(a / 0.36);
                  entryScale = 0.50 + p * 0.68;
                } else if (a < 0.68) {
                  final p = (a - 0.36) / 0.32;
                  entryScale = 1.18 - p * 0.18;
                }
                entryDy = math.sin(idleVal * math.pi * 2) * 3.5;
                impactWindow = a >= 0.34 && a <= 0.78 ? (a - 0.34) / 0.44 : 0.0;
                shakeMag = a >= 0.34 && a <= 0.74
                    ? (1.0 - (a - 0.34) / 0.40) * 14.0
                    : 0.0;
              }

              final shakeX = math.sin(a * math.pi * 16) * shakeMag;
              final shakeY = math.cos(a * math.pi * 13) * (shakeMag * 0.5);
              final counterShake = _counter.isAnimating
                  ? math.sin(_counter.value * math.pi * 9) *
                      (1 - _counter.value) *
                      12.0
                  : 0.0;
              final counterFlash =
                  _counter.isAnimating && _counter.value < 0.45;
              final impactFlash = a >= 0.33 && a <= 0.52
                  ? math.sin(((a - 0.33) / 0.19) * math.pi) * 0.24
                  : 0.0;

              final attackGlow = switch (widget.boss.id) {
                'void_drake' => const Color(0xFFFF6B35),
                'rune_lich' => const Color(0xFF66D8EE),
                _ => const Color(0xFFFFB347),
              };

              return Stack(
                fit: StackFit.expand,
                children: [
                  if (impactFlash > 0.01)
                    IgnorePointer(
                      child: ColoredBox(
                        color: attackGlow.withValues(alpha: impactFlash),
                      ),
                    ),
                  Transform.translate(
                    offset: Offset(shakeX, shakeY),
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // FRAMELESS, BORDERLESS floating Boss mid-attack!
                            GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: _tapBossCounter,
                              child: SizedBox(
                                width: bossSize,
                                height: bossSize,
                                child: Stack(
                                  alignment: Alignment.center,
                                  clipBehavior: Clip.none,
                                  children: [
                                    if (impactWindow > 0 && impactWindow < 1)
                                      Positioned.fill(
                                        child: CustomPaint(
                                          painter: _BossAttackFxPainter(
                                            bossId: widget.boss.id,
                                            progress: impactWindow,
                                            color: attackGlow,
                                          ),
                                        ),
                                      ),
                                    Transform.translate(
                                      offset: Offset(
                                        entryDx + counterShake,
                                        entryDy,
                                      ),
                                      child: Transform.scale(
                                        scale: entryScale,
                                        child: counterFlash
                                            ? ColorFiltered(
                                                colorFilter: ColorFilter.mode(
                                                  Colors.white
                                                      .withValues(alpha: 0.55),
                                                  BlendMode.srcATop,
                                                ),
                                                child: cachedBoss!,
                                              )
                                            : cachedBoss!,
                                      ),
                                    ),
                                    if (_counter.isAnimating &&
                                        _counter.value < 0.72)
                                      Positioned.fill(
                                        child: CustomPaint(
                                          painter: _CounterSlashPainter(
                                            (_counter.value / 0.72)
                                                .clamp(0.0, 1.0),
                                          ),
                                        ),
                                      ),
                                    if (_counter.isAnimating)
                                      Positioned(
                                        top: 8 - _counter.value * 26,
                                        child: Text(
                                          _countered ? 'COUNTER!' : 'WHACK!',
                                          style: PixelFonts.title(
                                            size: 18,
                                            color: PixelColors.emerald,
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
                            const SizedBox(height: 12),
                            // Folded crimson & gold 16-bit ribbon banner (IDENTICAL to reference!)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 340),
                              child: _PixelAmbushRibbon(
                                message: _ambushLine(),
                                accent: widget.overdue
                                    ? const Color(0xFFFF5C77)
                                    : const Color(0xFFE07A5F),
                              ),
                            ),
                            const SizedBox(height: 18),
                            // Chunky 3D emerald STRIKE BACK button (IDENTICAL to reference!)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 230),
                              child: PixelButton(
                                label: 'STRIKE BACK',
                                color: PixelColors.emerald,
                                textColor: Colors.white,
                                filled: true,
                                onPressed: _onStrikeBack,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: _onDodge,
                              child: Text(
                                'DODGE',
                                style: PixelFonts.label(
                                  size: 13,
                                  color: palette.isLight
                                      ? const Color(0xFFD8D0C0)
                                      : const Color(0xFFB4ADBF),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 16-bit folded crimson/maroon scroll ribbon banner matching Image 2.
class _PixelAmbushRibbon extends StatelessWidget {
  final String message;
  final Color accent;

  const _PixelAmbushRibbon({required this.message, required this.accent});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RibbonTailPainter(accent),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF2B1321),
          border: Border.all(color: accent, width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0xAA000000),
              offset: Offset(0, 6),
              blurRadius: 12,
            ),
          ],
        ),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: PixelFonts.body(
            size: 16,
            color: const Color(0xFFFDF5E6),
          ).copyWith(height: 1.45),
        ),
      ),
    );
  }
}

class _RibbonTailPainter extends CustomPainter {
  final Color accent;
  const _RibbonTailPainter(this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = const Color(0xFF3E182B)
      ..isAntiAlias = false;
    final trim = Paint()
      ..color = accent
      ..isAntiAlias = false;

    final topY = 12.0;
    final tailH = size.height - 6.0;
    // Left folded ribbon tail
    canvas.drawRect(Rect.fromLTWH(0, topY, 16, tailH - 6), fill);
    canvas.drawRect(Rect.fromLTWH(0, topY + tailH - 9, 16, 3), trim);
    canvas.drawRect(Rect.fromLTWH(0, topY, 16, 2), trim);
    // Right folded ribbon tail
    canvas.drawRect(
        Rect.fromLTWH(size.width - 16, topY, 16, tailH - 6), fill);
    canvas.drawRect(
        Rect.fromLTWH(size.width - 16, topY + tailH - 9, 16, 3), trim);
    canvas.drawRect(Rect.fromLTWH(size.width - 16, topY, 16, 2), trim);
  }

  @override
  bool shouldRepaint(covariant _RibbonTailPainter old) => old.accent != accent;
}

class _BossAttackFxPainter extends CustomPainter {
  final String bossId;
  final double progress;
  final Color color;

  const _BossAttackFxPainter({
    required this.bossId,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final p = Paint()
      ..color = color.withValues(alpha: alpha * 0.9)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false;

    if (bossId == 'rune_lich') {
      // Arcane hex rings + jagged cyan lightning bolts
      final r = 40.0 + progress * 90.0;
      canvas.drawCircle(center, r, p);
      for (var i = 0; i < 6; i++) {
        final ang = i * (math.pi / 3) + progress * 0.8;
        final a1 = center + Offset(math.cos(ang) * 35, math.sin(ang) * 35);
        final mid = center +
            Offset(
              math.cos(ang + 0.14) * (65 + progress * 40),
              math.sin(ang + 0.14) * (65 + progress * 40),
            );
        final end = center +
            Offset(
              math.cos(ang) * (95 + progress * 55),
              math.sin(ang) * (95 + progress * 55),
            );
        canvas.drawLine(a1, mid, p);
        canvas.drawLine(mid, end, p);
      }
    } else if (bossId == 'void_drake') {
      // Triple fiery claw slash arcs
      final slash = Paint()
        ..color = const Color(0xFFFFD166).withValues(alpha: alpha)
        ..strokeWidth = 4.5
        ..isAntiAlias = false;
      for (var i = -1; i <= 1; i++) {
        final dy = i * 26.0;
        final start = Offset(size.width * 0.85, size.height * 0.18 + dy);
        final end = Offset(
          size.width * (0.85 - 0.70 * progress),
          size.height * (0.18 + 0.65 * progress) + dy,
        );
        canvas.drawLine(start, end, slash);
      }
    } else {
      // Iron Moss Golem: seismic starburst shockwave + flying pixel boulders
      final r = 36.0 + progress * 86.0;
      canvas.drawCircle(center, r, p);
      final spark = Paint()
        ..color = const Color(0xFFFFE066).withValues(alpha: alpha)
        ..strokeWidth = 3.5
        ..isAntiAlias = false;
      for (var i = 0; i < 8; i++) {
        final ang = i * (math.pi / 4);
        final inner = 32.0 + progress * 34.0;
        final outer = 58.0 + progress * 68.0;
        canvas.drawLine(
          center + Offset(math.cos(ang) * inner, math.sin(ang) * inner),
          center + Offset(math.cos(ang) * outer, math.sin(ang) * outer),
          spark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BossAttackFxPainter old) =>
      old.progress != progress || old.bossId != bossId;
}

class _CounterSlashPainter extends CustomPainter {
  final double progress;
  const _CounterSlashPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFFFF6CC)
      ..strokeWidth = 5.0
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
