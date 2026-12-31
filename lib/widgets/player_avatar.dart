import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/avatar_reward.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';
import 'pixel/rpg_frame.dart';

/// Grindable avatar aura border tiers unlocked automatically as the Hero levels up.
class AvatarAuraTier {
  final int tier;
  final int minLevel;
  final String name;
  final Color primary;
  final Color secondary;
  final Color particle;

  const AvatarAuraTier({
    required this.tier,
    required this.minLevel,
    required this.name,
    required this.primary,
    required this.secondary,
    required this.particle,
  });
}

const avatarAuraTiers = <AvatarAuraTier>[
  AvatarAuraTier(
    tier: 0,
    minLevel: 1,
    name: 'Bronze Novice',
    primary: Color(0xFFC99D63),
    secondary: Color(0xFF9C7644),
    particle: Color(0xFFE8C88E),
  ),
  AvatarAuraTier(
    tier: 1,
    minLevel: 5,
    name: 'Iron Shimmer',
    primary: Color(0xFFB8C7D9),
    secondary: Color(0xFF7B93B2),
    particle: Color(0xFFFFFFFF),
  ),
  AvatarAuraTier(
    tier: 2,
    minLevel: 10,
    name: 'Emerald Sprout',
    primary: Color(0xFF38B764),
    secondary: Color(0xFF207A48),
    particle: Color(0xFFA7F3D0),
  ),
  AvatarAuraTier(
    tier: 3,
    minLevel: 20,
    name: 'Arcane Sapphire',
    primary: Color(0xFF38B7E8),
    secondary: Color(0xFF6366F1),
    particle: Color(0xFFBAE6FD),
  ),
  AvatarAuraTier(
    tier: 4,
    minLevel: 30,
    name: 'Solar Sovereign',
    primary: Color(0xFFFFD166),
    secondary: Color(0xFFF59E0B),
    particle: Color(0xFFFFF3B0),
  ),
  AvatarAuraTier(
    tier: 5,
    minLevel: 40,
    name: 'Mythic Dragonflame',
    primary: Color(0xFFFF5C77),
    secondary: Color(0xFFF4B41B),
    particle: Color(0xFFFFE066),
  ),
];

AvatarAuraTier avatarAuraForLevel(int level) {
  var best = avatarAuraTiers.first;
  for (final t in avatarAuraTiers) {
    if (level >= t.minLevel) best = t;
  }
  return best;
}

AvatarAuraTier? nextAvatarAuraForLevel(int level) {
  for (final t in avatarAuraTiers) {
    if (level < t.minLevel) return t;
  }
  return null;
}

class PlayerAvatar extends StatefulWidget {
  final String id;
  final double size;
  final bool locked;
  final int? levelOverride;

  const PlayerAvatar({
    super.key,
    required this.id,
    this.size = 70,
    this.locked = false,
    this.levelOverride,
  });

  @override
  State<PlayerAvatar> createState() => _PlayerAvatarState();
}

class _PlayerAvatarState extends State<PlayerAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _aura = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  bool _running = false;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  int _resolveLevel(BuildContext context) {
    if (widget.levelOverride != null) return widget.levelOverride!;
    try {
      return context.select<GamificationProvider?, int>((g) => g?.level ?? 1);
    } catch (_) {
      return 1;
    }
  }

  void _syncAnimation(BuildContext context, int tier) {
    final shouldRun = !widget.locked &&
        tier > 0 &&
        !_inTest &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldRun == _running) return;
    _running = shouldRun;
    if (shouldRun) {
      _aura.repeat();
    } else {
      _aura.stop();
      _aura.value = 0;
    }
  }

  @override
  void dispose() {
    _aura.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final level = _resolveLevel(context);
    final aura = avatarAuraForLevel(level);
    _syncAnimation(context, aura.tier);

    final reward = avatarRewardFor(widget.id);
    final image = widget.id == 'default'
        ? const Padding(
            padding: EdgeInsets.all(4), child: RpgIcon('hero', size: 64))
        : reward == null
            ? Center(
                child: Text(
                  const {
                        'wizard_duck': '🦆',
                        'cyber_knight': '🤖',
                        'golden_slime': '💛',
                        'dragon_master': '🐉',
                      }[widget.id] ??
                      '🧑‍🦱',
                  style: TextStyle(fontSize: widget.size * .5),
                ),
              )
            : Image.asset(
                reward.asset,
                fit: BoxFit.contain,
                cacheWidth: (widget.size *
                        MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
                filterQuality: FilterQuality.none,
                color: widget.locked ? PixelColors.textMuted : null,
                colorBlendMode: widget.locked ? BlendMode.srcIn : null,
              );

    final trim = widget.locked ? PixelColors.textMuted : aura.primary;
    final frame = RpgFrame(
      trim: trim,
      ornate: !widget.locked && aura.tier >= 3,
      padding: EdgeInsets.all(widget.size < 56 ? 6 : 8),
      child: image,
    );

    return Semantics(
      label: widget.locked
          ? 'Locked avatar'
          : '${reward?.name ?? 'Player avatar'}, ${aura.name} border',
      image: true,
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: widget.locked || aura.tier == 0
              ? frame
              : AnimatedBuilder(
                  animation: _aura,
                  child: frame,
                  builder: (_, child) => Stack(
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: [
                      if (aura.tier >= 2)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color.lerp(
                                      aura.primary,
                                      aura.secondary,
                                      0.5 +
                                          0.5 *
                                              math.sin(
                                                  _aura.value * math.pi * 2),
                                    )!
                                        .withValues(
                                            alpha: aura.tier >= 4 ? 0.50 : 0.32),
                                    blurRadius: aura.tier >= 4 ? 14 : 9,
                                    spreadRadius: aura.tier >= 5 ? 2 : 0,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      child!,
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _AvatarAuraParticlePainter(
                              tier: aura,
                              t: _aura.value,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _AvatarAuraParticlePainter extends CustomPainter {
  final AvatarAuraTier tier;
  final double t;

  const _AvatarAuraParticlePainter({required this.tier, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = size.width;
    final h = size.height;
    final px = (w / 24).clamp(2.0, 3.5);

    // Tier 1+: Crisp pixel glint sweeping around the perimeter
    final perimeter = (w + h) * 2;
    void drawPerimeterSpark(double progress, Color color, double dotSize) {
      final d = (progress % 1.0) * perimeter;
      double x, y;
      if (d < w) {
        x = d;
        y = 2.0;
      } else if (d < w + h) {
        x = w - 2.0 - dotSize;
        y = d - w;
      } else if (d < 2 * w + h) {
        x = w - (d - w - h) - dotSize;
        y = h - 2.0 - dotSize;
      } else {
        x = 2.0;
        y = h - (d - 2 * w - h) - dotSize;
      }
      p.color = color;
      canvas.drawRect(Rect.fromLTWH(x, y, dotSize, dotSize), p);
    }

    drawPerimeterSpark(t, tier.particle, px);
    if (tier.tier >= 3) {
      drawPerimeterSpark(t + 0.5, tier.secondary, px);
      drawPerimeterSpark(t + 0.25, tier.primary, px * 0.85);
      drawPerimeterSpark(t + 0.75, tier.particle, px * 0.85);
    }

    // Tier 2+: Rising pixel motes / sparkles along left & right edges
    if (tier.tier >= 2) {
      final moteCount = tier.tier >= 5
          ? 8
          : tier.tier >= 4
              ? 6
              : 4;
      for (var i = 0; i < moteCount; i++) {
        final phase = (t + i / moteCount) % 1.0;
        final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
        final onLeft = i.isEven;
        final sway = math.sin((phase * 2 + i) * math.pi) * 3.0;
        final x = (onLeft ? -px * 0.4 : w - px * 0.6) + sway;
        final y = h * (0.90 - phase * 0.86);
        final c = i % 3 == 0 ? tier.particle : tier.primary;
        p.color = c.withValues(alpha: alpha);
        canvas.drawRect(Rect.fromLTWH(x, y, px, px), p);
      }
    }

    // Tier 4+: Pulsing pixel cross-star flares at corners
    if (tier.tier >= 4) {
      final corners = [
        Offset(4, 4),
        Offset(w - 6, 4),
        Offset(4, h - 6),
        Offset(w - 6, h - 6),
      ];
      for (var i = 0; i < corners.length; i++) {
        final pulse =
            0.35 + 0.65 * (0.5 + 0.5 * math.sin((t * 2 + i * 0.5) * math.pi));
        final c = i.isEven ? tier.particle : tier.secondary;
        p.color = c.withValues(alpha: pulse);
        final o = corners[i];
        canvas.drawRect(Rect.fromLTWH(o.dx - px, o.dy, px * 3, px), p);
        canvas.drawRect(Rect.fromLTWH(o.dx, o.dy - px, px, px * 3), p);
      }
    }

    // Tier 5 (Lvl 40+): Mythic Dragonflame rising crown embers across top
    if (tier.tier >= 5) {
      for (var i = 0; i < 5; i++) {
        final phase = (t * 1.4 + i * 0.21) % 1.0;
        final alpha = (1.0 - phase).clamp(0.0, 1.0);
        final x = w * (0.14 + i * 0.18) + math.sin(phase * 6 + i) * 2.5;
        final y = 2.0 - phase * 9.0;
        p.color = Color.lerp(tier.primary, tier.particle, phase)!
            .withValues(alpha: alpha);
        canvas.drawRect(Rect.fromLTWH(x, y, px, px), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarAuraParticlePainter old) =>
      old.t != t || old.tier.tier != tier.tier;
}
