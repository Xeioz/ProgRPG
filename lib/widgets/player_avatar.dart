import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/avatar_reward.dart';
import '../models/realm_theme.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';
import 'pixel/rpg_frame.dart';

/// Grindable ornate pixel-art avatar frames unlocked as the Hero levels up.
class AvatarAuraTier {
  final int tier;
  final int minLevel;
  final String name;
  final String frameAsset;
  final Color primary;
  final Color secondary;
  final Color particle;

  const AvatarAuraTier({
    required this.tier,
    required this.minLevel,
    required this.name,
    required this.frameAsset,
    required this.primary,
    required this.secondary,
    required this.particle,
  });
}

const avatarAuraTiers = <AvatarAuraTier>[
  AvatarAuraTier(
    tier: 0,
    minLevel: 1,
    name: 'Stitched Parchment',
    frameAsset: 'assets/frames/frame_lvl1_parchment.png',
    primary: Color(0xFFD6B585),
    secondary: Color(0xFF9E7B52),
    particle: Color(0xFFFFEBC8),
  ),
  AvatarAuraTier(
    tier: 1,
    minLevel: 5,
    name: 'Braided Rope',
    frameAsset: 'assets/frames/frame_lvl5_rope.png',
    primary: Color(0xFFC9965B),
    secondary: Color(0xFF8C5D32),
    particle: Color(0xFFFFDDA6),
  ),
  AvatarAuraTier(
    tier: 2,
    minLevel: 10,
    name: 'Emerald Vines',
    frameAsset: 'assets/frames/frame_lvl10_vine.png',
    primary: Color(0xFF34D364),
    secondary: Color(0xFF1A8F44),
    particle: Color(0xFFA7F3B5),
  ),
  AvatarAuraTier(
    tier: 3,
    minLevel: 20,
    name: 'Arcane Crystal',
    frameAsset: 'assets/frames/frame_lvl20_crystal.png',
    primary: Color(0xFF38D4FF),
    secondary: Color(0xFF2563EB),
    particle: Color(0xFFD8F6FF),
  ),
  AvatarAuraTier(
    tier: 4,
    minLevel: 30,
    name: 'Winged Crown',
    frameAsset: 'assets/frames/frame_lvl30_crown.png',
    primary: Color(0xFFFFC83D),
    secondary: Color(0xFFFF8811),
    particle: Color(0xFFFFF5B8),
  ),
  AvatarAuraTier(
    tier: 5,
    minLevel: 40,
    name: 'Mythic Dragonflame',
    frameAsset: 'assets/frames/frame_lvl40_mythic.png',
    primary: Color(0xFFFF4D6D),
    secondary: Color(0xFFFFB703),
    particle: Color(0xFFFFE899),
  ),
];

/// Signature particle & aura tint synced to each individual avatar's class theme.
class AvatarSyncPalette {
  final Color glow;
  final Color spark;
  const AvatarSyncPalette(this.glow, this.spark);
}

AvatarSyncPalette avatarSyncPaletteFor(String avatarId) => switch (avatarId) {
      'milestone_adventurer' =>
        const AvatarSyncPalette(Color(0xFFF59E0B), Color(0xFF6EE7B7)),
      'milestone_ranger' =>
        const AvatarSyncPalette(Color(0xFF34D399), Color(0xFF5EEAD4)),
      'milestone_mage' =>
        const AvatarSyncPalette(Color(0xFFFF6B35), Color(0xFFD8B4FE)),
      'milestone_knight' =>
        const AvatarSyncPalette(Color(0xFFA78BFA), Color(0xFF7DD3FC)),
      'milestone_guardian' =>
        const AvatarSyncPalette(Color(0xFFFF4D6D), Color(0xFFFFE066)),
      _ => const AvatarSyncPalette(Color(0xFFF4B41B), Color(0xFF7DD3FC)),
    };

AvatarAuraTier avatarAuraForLevel(int level, {int? selectedTier}) {
  if (selectedTier != null &&
      selectedTier >= 0 &&
      selectedTier < avatarAuraTiers.length) {
    final chosen = avatarAuraTiers[selectedTier];
    if (level >= chosen.minLevel) return chosen;
  }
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
    duration: const Duration(milliseconds: 2600),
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

  int? _resolveSelectedBorderTier(BuildContext context) {
    if (widget.levelOverride != null) return null;
    try {
      return context.select<GamificationProvider?, int?>(
        (g) => g?.equippedBorderTier,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final level = _resolveLevel(context);
    final selectedTier = _resolveSelectedBorderTier(context);
    final aura = avatarAuraForLevel(level, selectedTier: selectedTier);
    final sync = avatarSyncPaletteFor(widget.id);
    final palette = context.realm;
    _syncAnimation(context, aura.tier);

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final innerInset = widget.size * 0.17;
    final avatarExtent = (widget.size - innerInset * 2).clamp(24.0, 200.0);

    final reward = avatarRewardFor(widget.id);
    final Widget rawPortrait = widget.id == 'default'
        ? Padding(
            padding: const EdgeInsets.all(2),
            child: RpgIcon('hero', size: avatarExtent * 0.88),
          )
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
                  style: TextStyle(fontSize: avatarExtent * 0.55),
                ),
              )
            : Image.asset(
                reward.asset,
                width: avatarExtent,
                height: avatarExtent,
                fit: BoxFit.contain,
                cacheWidth: (avatarExtent * dpr).ceil(),
                filterQuality: FilterQuality.none,
                color: widget.locked ? PixelColors.textMuted : null,
                colorBlendMode: widget.locked ? BlendMode.srcIn : null,
              );

    // Subtle heroic shimmer tint on the avatar at Lvl 30+ (matching golden crown glow!)
    final Widget portrait = (!widget.locked && aura.tier >= 4)
        ? ColorFiltered(
            colorFilter: ColorFilter.mode(
              Color.lerp(aura.primary, sync.glow, 0.35)!.withValues(alpha: 0.16),
              BlendMode.srcATop,
            ),
            child: rawPortrait,
          )
        : rawPortrait;

    final Widget frameArt = Image.asset(
      aura.frameAsset,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      cacheWidth: (widget.size * dpr * 1.4).ceil(),
      filterQuality: FilterQuality.none,
      color: widget.locked ? PixelColors.textMuted.withValues(alpha: 0.72) : null,
      colorBlendMode: widget.locked ? BlendMode.srcATop : BlendMode.dst,
      errorBuilder: (_, __, ___) => RpgFrame(
        trim: widget.locked ? PixelColors.textMuted : aura.primary,
        padding: const EdgeInsets.all(6),
        child: const SizedBox.expand(),
      ),
    );

    final innerBg = Color.lerp(
      palette.bgCardDark,
      widget.locked ? palette.bgCanvas : sync.glow,
      widget.locked ? 0.0 : (0.06 + aura.tier * 0.03),
    )!;

    Widget buildComposite(double t) {
      final breath = (!widget.locked && aura.tier >= 2 && _running)
          ? 1.0 + math.sin(t * math.pi * 2) * (aura.tier >= 4 ? 0.028 : 0.014)
          : 1.0;
      final glowColor = Color.lerp(
        aura.primary,
        sync.glow,
        0.35 + 0.25 * math.sin(t * math.pi * 2),
      )!;

      return Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Radiant tier + avatar-synced outer aura glow behind frame (zero-blur GPU-fast radial!)
          if (!widget.locked && aura.tier >= 2)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        glowColor.withValues(
                          alpha: aura.tier >= 4 ? 0.42 : 0.28,
                        ),
                        glowColor.withValues(alpha: 0.0),
                      ],
                      stops: const [0.45, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          // Portrait window backdrop + character sprite inside the hollow frame
          Positioned(
            left: innerInset,
            right: innerInset,
            top: innerInset,
            bottom: innerInset,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: ColoredBox(
                color: innerBg,
                child: Center(child: portrait),
              ),
            ),
          ),
          // Crisp ornate pixel-art frame PNG gently breathing on higher tiers
          Transform.scale(
            scale: breath,
            child: frameArt,
          ),
          // Moving avatar-synced pixel particles & sparkles
          if (!widget.locked)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _AvatarAuraParticlePainter(
                    tier: aura,
                    sync: sync,
                    t: t,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return Semantics(
      label: widget.locked
          ? 'Locked avatar'
          : '${reward?.name ?? 'Player avatar'}, ${aura.name} border',
      image: true,
      child: RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: widget.locked || !_running
              ? buildComposite(0.0)
              : AnimatedBuilder(
                  animation: _aura,
                  builder: (_, __) => buildComposite(_aura.value),
                ),
        ),
      ),
    );
  }
}

class _AvatarAuraParticlePainter extends CustomPainter {
  final AvatarAuraTier tier;
  final AvatarSyncPalette sync;
  final double t;

  const _AvatarAuraParticlePainter({
    required this.tier,
    required this.sync,
    required this.t,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = size.width;
    final h = size.height;
    final px = (w / 26).clamp(2.0, 3.4);

    void drawSparkleCross(double cx, double cy, Color color, double s) {
      p.color = color;
      canvas.drawRect(Rect.fromLTWH(cx - s, cy, s * 3, s), p);
      canvas.drawRect(Rect.fromLTWH(cx, cy - s, s, s * 3), p);
    }

    void drawPerimeterRunner(double progress, Color color, double dotSize) {
      final inset = w * 0.10;
      final bw = w - inset * 2;
      final bh = h - inset * 2;
      final perimeter = (bw + bh) * 2;
      final d = (progress % 1.0) * perimeter;
      double x, y;
      if (d < bw) {
        x = inset + d;
        y = inset;
      } else if (d < bw + bh) {
        x = w - inset - dotSize;
        y = inset + (d - bw);
      } else if (d < 2 * bw + bh) {
        x = w - inset - (d - bw - bh) - dotSize;
        y = h - inset - dotSize;
      } else {
        x = inset;
        y = h - inset - (d - 2 * bw - bh) - dotSize;
      }
      p.color = color;
      canvas.drawRect(Rect.fromLTWH(x, y, dotSize, dotSize), p);
    }

    // Tier 0 (Lvl 1 Parchment): Gentle warm dust motes drifting softly
    if (tier.tier == 0) {
      for (var i = 0; i < 3; i++) {
        final phase = (t + i / 3.0) % 1.0;
        final alpha = math.sin(phase * math.pi) * 0.65;
        final x = w * (0.2 + i * 0.3) + math.sin(phase * 4 + i) * 3;
        final y = h * (0.85 - phase * 0.65);
        p.color = Color.lerp(tier.particle, sync.spark, 0.35)!
            .withValues(alpha: alpha);
        canvas.drawRect(Rect.fromLTWH(x, y, px * 0.85, px * 0.85), p);
      }
      return;
    }

    // Tier 1 (Lvl 5 Rope): Travelling metallic/golden glint along knots + avatar spark
    if (tier.tier == 1) {
      drawPerimeterRunner(t, tier.particle, px);
      drawPerimeterRunner(t + 0.5, sync.spark, px * 0.9);
      return;
    }

    // Tier 2 (Lvl 10 Emerald Vines): Floating glowing pixel leaves & spores around frame
    if (tier.tier == 2) {
      for (var i = 0; i < 8; i++) {
        final phase = (t + i / 8.0) % 1.0;
        final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
        final angle = (i * 0.85) + phase * 1.4;
        final onSide = i % 3 != 0;
        final x = onSide
            ? (i.isEven ? w * 0.04 : w * 0.92) + math.sin(angle * 2) * 5.0
            : w * (0.22 + (i * 0.17) % 0.56) + math.cos(angle * 2) * 4.0;
        final y = h * (0.95 - phase * 1.02);
        final leafColor = i % 3 == 0 ? sync.spark : tier.primary;
        p.color = leafColor.withValues(alpha: alpha);
        canvas.drawRect(Rect.fromLTWH(x, y, px * 1.15, px * 0.85), p);
        p.color = tier.particle.withValues(alpha: alpha * 0.8);
        canvas.drawRect(Rect.fromLTWH(x + px * 0.35, y - px * 0.3, px * 0.6, px * 0.6), p);
      }
      return;
    }

    // Tier 3 (Lvl 20 Arcane Crystal): Orbiting diamond star crosses + rune trail
    if (tier.tier == 3) {
      drawPerimeterRunner(t, tier.particle, px * 1.1);
      drawPerimeterRunner(t + 0.25, sync.spark, px);
      drawPerimeterRunner(t + 0.5, tier.primary, px * 1.1);
      drawPerimeterRunner(t + 0.75, sync.glow, px);
      for (var i = 0; i < 5; i++) {
        final ang = (t * math.pi * 2) + i * (math.pi * 2 / 5);
        final rx = w * 0.48;
        final ry = h * 0.48;
        final cx = w / 2 + math.cos(ang) * rx;
        final cy = h / 2 + math.sin(ang) * ry;
        final pulse = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * 6 + i));
        drawSparkleCross(
          cx,
          cy,
          (i.isEven ? tier.particle : sync.spark).withValues(alpha: pulse),
          px * 0.75,
        );
      }
      return;
    }

    // Tier 4 & 5 (Lvl 30 Winged Crown & Lvl 40+ Mythic Dragonflame):
    // Radiant rising embers, wing shimmer sparkles, and pulsing crown star flares!
    final emberCount = tier.tier >= 5 ? 12 : 9;
    for (var i = 0; i < emberCount; i++) {
      final phase = (t * 1.25 + i / emberCount) % 1.0;
      final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
      final spread = (i / emberCount);
      final x = w * (0.06 + spread * 0.88) + math.sin(phase * 7 + i) * 4.0;
      final y = h * (0.94 - phase * 1.04);
      final color = i % 3 == 0
          ? sync.spark
          : Color.lerp(tier.primary, tier.particle, phase)!;
      p.color = color.withValues(alpha: alpha);
      canvas.drawRect(Rect.fromLTWH(x, y, px, px), p);
    }

    // Crown & wing-tip pulsing star flares
    final flarePoints = [
      Offset(w * 0.50, h * 0.04),
      Offset(w * 0.05, h * 0.28),
      Offset(w * 0.95, h * 0.28),
      Offset(w * 0.50, h * 0.95),
    ];
    for (var i = 0; i < flarePoints.length; i++) {
      final pulse =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin((t * 2 + i * 0.5) * math.pi));
      final pt = flarePoints[i];
      drawSparkleCross(
        pt.dx,
        pt.dy,
        (i.isEven ? tier.particle : sync.spark).withValues(alpha: pulse),
        px * 0.85,
      );
    }

    if (tier.tier >= 5) {
      drawPerimeterRunner(t * 1.5, sync.glow, px * 1.15);
      drawPerimeterRunner(-t * 1.5 + 0.5, tier.particle, px * 1.15);
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarAuraParticlePainter old) =>
      (old.t * 30).floor() != (t * 30).floor() ||
      old.tier.tier != tier.tier ||
      old.sync.glow != sync.glow;
}
