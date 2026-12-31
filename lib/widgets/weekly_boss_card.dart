import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/realm_theme.dart';
import '../models/weekly_boss.dart';
import '../providers/dashboard_provider.dart';
import '../services/app_sounds.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import 'pixel/pixel_icon.dart';
import 'pixel/pixel_widgets.dart';
import 'pixel/rpg_frame.dart';

enum BossEmotion { taunting, enraged, shaken, defeated }

/// Frameless, borderless floating pixel-art Weekly Boss.
/// Floats directly on the canvas with a soft ground shadow, rotates through
/// cheeky taunts, displays ONE single clean HP bar + number, and reacts live
/// with sword-slash VFX + hit-shake during Focus sessions or when poked.
class WeeklyBossCard extends StatefulWidget {
  final int liveFocusElapsedMs;
  final bool liveBattleActive;
  final bool livePaused;
  final bool sessionJustStopped;
  final bool compactBattle;
  final bool landscapeBattle;
  final bool miniStrip;
  final VoidCallback? onTapBattle;

  const WeeklyBossCard({
    super.key,
    this.liveFocusElapsedMs = 0,
    this.liveBattleActive = false,
    this.livePaused = false,
    this.sessionJustStopped = false,
    this.compactBattle = false,
    this.landscapeBattle = false,
    this.miniStrip = false,
    this.onTapBattle,
  });

  @override
  State<WeeklyBossCard> createState() => _WeeklyBossCardState();
}

class _WeeklyBossCardState extends State<WeeklyBossCard>
    with TickerProviderStateMixin {
  WeeklyBossStatus? _status;
  int _lastSig = -1;
  int _lastLiveMinutes = 0;
  int _lastTotalDamage = -1;
  int _tauntIndex = 0;
  String? _floatingText;
  bool _animatingIdle = false;
  Timer? _tauntTimer;

  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final AnimationController _strike = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    if (!_inTest && !widget.miniStrip) {
      _tauntTimer = Timer.periodic(const Duration(seconds: 12), (_) {
        if (mounted) setState(() => _tauntIndex++);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = !_inTest &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (run != _animatingIdle) {
      _animatingIdle = run;
      if (run) {
        _idle.repeat();
      } else {
        _idle.stop();
        _idle.value = 0;
      }
    }

    final dash = context.watch<DashboardProvider?>();
    final sig = Object.hash(
      dash?.completedTasksCount,
      dash?.pendingTasksCount,
      dash?.upcomingTasks.length,
    );
    if (sig != _lastSig) {
      _lastSig = sig;
      _load();
    }
  }

  @override
  void didUpdateWidget(covariant WeeklyBossCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.livePaused && !oldWidget.livePaused) {
      setState(() => _tauntIndex++);
      _triggerStrike('HAHA!');
    } else if (widget.sessionJustStopped && !oldWidget.sessionJustStopped) {
      setState(() => _tauntIndex++);
      _triggerStrike('QUITTER!');
    }
    final mins = widget.liveFocusElapsedMs ~/ 60000;
    if (mins > _lastLiveMinutes) {
      final delta = (mins - _lastLiveMinutes) * 2;
      _lastLiveMinutes = mins;
      setState(() => _tauntIndex++);
      _triggerStrike('-$delta HP!');
    } else if (mins < _lastLiveMinutes) {
      _lastLiveMinutes = mins;
    }
  }

  void _triggerStrike(String popup) {
    if (!mounted) return;
    setState(() => _floatingText = popup);
    if (!_inTest && !MediaQuery.disableAnimationsOf(context)) {
      _strike.forward(from: 0);
    }
  }

  void _pokeBoss() {
    AppSounds.click();
    setState(() => _tauntIndex++);
    _triggerStrike(widget.liveBattleActive ? 'LOCK IN!' : 'HEY!');
  }

  @override
  void dispose() {
    _tauntTimer?.cancel();
    _idle.dispose();
    _strike.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final db = context.read<DatabaseService>();
      if (_inTest && db.databasePath == null) return;
      final status = await db.weeklyBossStatus();
      if (!mounted) return;
      final tookHit =
          _lastTotalDamage >= 0 && status.totalDamage > _lastTotalDamage;
      final delta = status.totalDamage - _lastTotalDamage;
      _lastTotalDamage = status.totalDamage;
      setState(() => _status = status);
      if (tookHit) _triggerStrike('-$delta HP!');
    } on ProviderNotFoundException {
      // Isolated widget tests without DatabaseService gracefully skip the boss.
    } catch (_) {
      // Best-effort weekly boss rollup; never block core screens.
    }
  }

  BossEmotion _emotionFor(double hpFraction, bool defeated) {
    if (defeated) return BossEmotion.defeated;
    if (hpFraction <= 0.25) return BossEmotion.shaken;
    if (hpFraction <= 0.60) return BossEmotion.enraged;
    return BossEmotion.taunting;
  }

  String _pick(List<String> lines) => lines[_tauntIndex % lines.length];

  String _bossLine(WeeklyBossSpec boss, BossEmotion emotion, int liveChipDmg) {
    if (emotion == BossEmotion.defeated) return boss.defeatedLine;
    if (widget.livePaused) return _pick(boss.pausedLines);
    if (widget.sessionJustStopped) return _pick(boss.stoppedLines);
    if (widget.liveBattleActive && liveChipDmg > 0) {
      return switch (emotion) {
        BossEmotion.shaken => _pick(boss.criticalLines),
        BossEmotion.enraged => _pick(boss.enragedLines),
        _ => 'Ow! -$liveChipDmg HP drained... stop focusing so hard!',
      };
    }
    return switch (emotion) {
      BossEmotion.shaken => _pick(boss.criticalLines),
      BossEmotion.enraged => _pick(boss.enragedLines),
      _ => _pick(boss.taunts),
    };
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    if (status == null) return const SizedBox.shrink();

    final palette = context.realm;
    final liveMinutes = widget.liveFocusElapsedMs ~/ 60000;
    final liveChipDmg = liveMinutes * 2;
    final effectiveDamage = status.totalDamage + liveChipDmg;
    final effectiveHp =
        (status.boss.maxHp - effectiveDamage).clamp(0, status.boss.maxHp);
    final hpFraction = status.boss.maxHp == 0
        ? 0.0
        : (effectiveHp / status.boss.maxHp).clamp(0.0, 1.0);
    final defeated = effectiveHp == 0;
    final emotion = _emotionFor(hpFraction, defeated);
    final accent = switch (emotion) {
      BossEmotion.defeated => palette.positive,
      BossEmotion.shaken => palette.warning,
      BossEmotion.enraged => palette.danger,
      BossEmotion.taunting => palette.danger,
    };

    // Single clean HP label — NEVER duplicate numbers!
    final singleHpLabel = defeated ? 'DEFEATED' : '$effectiveHp HP';

    // ── Authentic 16-Bit Mossy Dungeon-Stone Home Boss Bar (IDENTICAL to reference!) ──
    if (widget.miniStrip) {
      return InkWell(
        onTap: widget.onTapBattle ?? _pokeBoss,
        borderRadius: BorderRadius.circular(6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 62,
              height: 62,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/ui/stone_portrait.png',
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.none,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(9, 8, 9, 12),
                    child: Image.asset(
                      status.boss.asset,
                      fit: BoxFit.contain,
                      cacheWidth: 96,
                      filterQuality: FilterQuality.none,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: RpgFrame(
                style: RpgFrameStyle.stone,
                gemColor: status.boss.stoneAccent,
                padding: const EdgeInsets.fromLTRB(12, 11, 16, 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  status.boss.name.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: PixelFonts.label(
                                    size: 14,
                                    color: const Color(0xFFF4F1E8),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                flex: 0,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    singleHpLabel,
                                    maxLines: 1,
                                    style: PixelFonts.label(
                                      size: 14,
                                      color: defeated
                                          ? PixelColors.emerald
                                          : const Color(0xFFFFB84D),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          PixelProgressBar(
                            value: defeated ? 1.0 : hpFraction,
                            fillColor: defeated
                                ? PixelColors.emerald
                                : const Color(0xFFFFA93A),
                            height: 9,
                            segments: 18,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const PixelIcon(
                      Icons.chevron_right,
                      size: 18,
                      color: Color(0xFFFFB84D),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // ── Landscape-optimized frameless Boss Battle row ───────────────────────
    final spriteSize = widget.landscapeBattle
        ? 78.0
        : widget.compactBattle
            ? 92.0
            : 104.0;
    final tauntText = _bossLine(status.boss, emotion, liveChipDmg);

    return AnimatedBuilder(
      animation: _strike,
      builder: (_, child) {
        final shakeX = _strike.isAnimating
            ? math.sin(_strike.value * math.pi * 6) *
                (1 - _strike.value) *
                7.0
            : 0.0;
        return Transform.translate(offset: Offset(shakeX, 0), child: child);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _pokeBoss,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 2,
            vertical: widget.landscapeBattle ? 2 : 6,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _floatingSprite(
                    asset: status.boss.asset,
                    emotion: emotion,
                    size: spriteSize,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Annoying speech bubble — crisp, frameless tail feel
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: widget.landscapeBattle ? 6 : 8,
                          ),
                          decoration: BoxDecoration(
                            color: palette.bgCard,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.75),
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '“$tauntText”',
                            maxLines: widget.landscapeBattle ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                            style: PixelFonts.body(
                              size: 14,
                              color: defeated
                                  ? PixelColors.emerald
                                  : palette.textBright,
                            ),
                          ),
                        ),
                        SizedBox(height: widget.landscapeBattle ? 6 : 8),
                        // Boss Name + SINGLE HP Number
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                status.boss.name.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PixelFonts.label(
                                  size: 14,
                                  color: palette.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              singleHpLabel,
                              style: PixelFonts.label(size: 14, color: accent),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        // ONE single clean Boss HP bar
                        PixelProgressBar(
                          value: defeated ? 1.0 : hpFraction,
                          fillColor: accent,
                          height: widget.landscapeBattle ? 9 : 11,
                          segments: 16,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Floating damage / taunt popup bursting over the floating sprite
              Positioned(
                top: -4,
                left: spriteSize * 0.35,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _strike,
                    builder: (_, __) {
                      if (!_strike.isAnimating || _floatingText == null) {
                        return const SizedBox.shrink();
                      }
                      final t = _strike.value;
                      return Opacity(
                        opacity: (1 - t).clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, -24 * t),
                          child: Text(
                            _floatingText!,
                            style: PixelFonts.title(
                              size: 16,
                              color: palette.accent,
                            ).copyWith(
                              shadows: const [
                                Shadow(
                                  color: Colors.black,
                                  offset: Offset(1.5, 1.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Pure floating Boss PNG with animated bob, soft floor shadow, damage flash,
  /// and pixel sword slash overlay — ZERO border, ZERO box, ZERO background!
  Widget _floatingSprite({
    required String asset,
    required BossEmotion emotion,
    required double size,
  }) {
    final defeated = emotion == BossEmotion.defeated;
    final baseImage = Image.asset(
      asset,
      width: size,
      height: size,
      cacheWidth: (size * 2).round(),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none,
      color: defeated ? PixelColors.emerald.withValues(alpha: 0.35) : null,
      colorBlendMode: defeated ? BlendMode.srcATop : BlendMode.dst,
      errorBuilder: (_, __, ___) => SizedBox(width: size, height: size),
    );
    final staticSprite = defeated
        ? FadeTransition(
            opacity: const AlwaysStoppedAnimation<double>(0.65),
            child: baseImage,
          )
        : baseImage;

    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size + 8,
        child: AnimatedBuilder(
          animation: Listenable.merge([_idle, _strike]),
          child: staticSprite,
          builder: (_, cachedSprite) {
            final flash = _strike.isAnimating && _strike.value < 0.35;
            final bobSpeed = emotion == BossEmotion.enraged
                ? 4.0
                : emotion == BossEmotion.shaken
                    ? 8.0
                    : 2.0;
            final dx = _animatingIdle && emotion == BossEmotion.shaken
                ? math.sin(_idle.value * math.pi * 12) * 1.8
                : 0.0;
            final dy = _animatingIdle && !defeated
                ? math.sin(_idle.value * math.pi * bobSpeed) * 3.2
                : 0.0;
            final shadowScale = (1.0 - (-dy * 0.03)).clamp(0.75, 1.1);

            final img = flash
                ? ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      PixelColors.crimsonBright.withValues(alpha: 0.55),
                      BlendMode.srcATop,
                    ),
                    child: cachedSprite!,
                  )
                : cachedSprite!;

            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Soft floating ground shadow ellipse
                Positioned(
                  bottom: 1,
                  child: Transform.scale(
                    scaleX: shadowScale,
                    child: Container(
                      width: size * 0.62,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.32),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                // Floating pixel boss sprite
                Transform.translate(
                  offset: Offset(dx, dy - 3),
                  child: img,
                ),
                // Diagonal pixel sword slash across the Boss when hit!
                if (_strike.isAnimating && _strike.value < 0.65)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SlashPainter(
                          (_strike.value / 0.65).clamp(0.0, 1.0),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SlashPainter extends CustomPainter {
  final double progress;
  const _SlashPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFFFF6CC)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.square
      ..isAntiAlias = false;
    final x1 = size.width * 0.14;
    final y1 = size.height * 0.84;
    final x2 = x1 + (size.width * 0.72) * progress;
    final y2 = y1 - (size.height * 0.70) * progress;
    canvas.drawLine(Offset(x1, y1), Offset(x2, y2), p);
  }

  @override
  bool shouldRepaint(covariant _SlashPainter old) => old.progress != progress;
}
