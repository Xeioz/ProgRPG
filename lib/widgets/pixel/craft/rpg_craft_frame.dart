import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/pixel_theme.dart';
import 'rpg_craft_palette.dart';
import 'rpg_pixel_canvas.dart';

/// All 7 cohesive 16-bit craft material styles shared across ProgRPG's screens.
enum RpgCraftStyle {
  /// Deep indigo interior + tiled braided rope + ornate gold filigree + 4 sapphire gems.
  indigoRope,

  /// Carved warm mahogany wood plank + gold rails + riveted/sapphire corners.
  carvedWood,

  /// Dark recessed mahogany sub-box + gold trim + ornate gold corner triangles ("Next action:").
  woodInset,

  /// Rolled royal navy & gold scroll rods framing an indigo quest body (Major Quest).
  royalScroll,

  /// Stitched tan parchment tacked on wood clips with nail & leaf (Side Quests).
  bountyParchment,

  /// Weathered dungeon stone masonry with organic pixel moss tufts (Weekly Boss).
  mossyStone,

  /// Deep crimson diamond-damask velvet framed in wood, vines & 4 sapphire gems (Boss Ambush).
  ambushCrimson,

  /// Warm cream parchment speech bubble with crisp pointer tail (Timer Boss taunt).
  parchmentSpeech,
}

/// Distortion-free 16-bit pixel-grid RPG frame.
/// Every edge tiles cleanly and every corner clasp/gem/vine renders at 1:1 scale.
class RpgCraftFrame extends StatelessWidget {
  final Widget child;
  final RpgCraftStyle style;
  final EdgeInsetsGeometry padding;
  final bool withVines;
  final bool hangingVines;
  final bool sapphireCorners;
  final bool braided;
  final bool warmOak;
  final Color? backgroundOverride;
  final Color? accentGemColor;
  final bool speechTailLeft;

  const RpgCraftFrame({
    super.key,
    required this.child,
    this.style = RpgCraftStyle.indigoRope,
    this.padding = const EdgeInsets.all(14),
    this.withVines = false,
    this.hangingVines = false,
    this.sapphireCorners = true,
    this.braided = true,
    this.warmOak = false,
    this.backgroundOverride,
    this.accentGemColor,
    this.speechTailLeft = true,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    return RepaintBoundary(
      child: CustomPaint(
        isComplex: true,
        willChange: false,
        painter: _CraftFrameBgPainter(
          style: style,
          pal: pal,
          backgroundOverride: backgroundOverride,
          warmOak: warmOak,
          speechTailLeft: speechTailLeft,
        ),
        foregroundPainter: _CraftFrameFgPainter(
          style: style,
          pal: pal,
          withVines: withVines,
          hangingVines: hangingVines,
          sapphireCorners: sapphireCorners,
          braided: braided,
          accentGemColor: accentGemColor,
          speechTailLeft: speechTailLeft,
        ),
        child: RepaintBoundary(
          child: Material(
            color: Colors.transparent,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class _CraftFrameBgPainter extends CustomPainter {
  final RpgCraftStyle style;
  final RpgCraftPalette pal;
  final Color? backgroundOverride;
  final bool warmOak;
  final bool speechTailLeft;

  const _CraftFrameBgPainter({
    required this.style,
    required this.pal,
    required this.backgroundOverride,
    required this.warmOak,
    required this.speechTailLeft,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 6 || h < 6) return;

    switch (style) {
      case RpgCraftStyle.indigoRope:
        // Soft drop shadow beneath frame
        pc.fill(2, h - 1, w - 2, 1, Colors.black.withValues(alpha: 0.45));
        pc.drawIndigoInterior(3, 3, w - 6, h - 6, pal,
            overrideBg: backgroundOverride);
      case RpgCraftStyle.carvedWood:
        pc.fill(2, h - 1, w - 2, 1, Colors.black.withValues(alpha: 0.45));
        pc.fill(0, 0, w, h, pal.outline);
        pc.drawWoodPlank(2, 2, w - 4, h - 4, pal, warmOak: warmOak);
      case RpgCraftStyle.woodInset:
        pc.fill(0, 0, w, h, pal.outline);
        pc.fill(1, 1, w - 2, h - 2, pal.insetBg);
        // Subtle inner recessed shadow & paper/wood texture harmonized per realm
        pc.fill(2, 2, w - 4, 2, pal.insetShadow);
        pc.fill(2, 2, 2, h - 4, pal.insetShadow);
        for (int gy = 5; gy < h - 3; gy += 4) {
          pc.fill(3, gy, math.max(1, w - 6), 1,
              Color.lerp(pal.insetBg, pal.insetShadow, 0.25)!);
        }
      case RpgCraftStyle.royalScroll:
        pc.drawIndigoInterior(3, 5, w - 6, h - 10, pal,
            overrideBg: backgroundOverride);
      case RpgCraftStyle.bountyParchment:
        pc.fill(1, 1, w - 2, h - 2, pal.outline);
        pc.fill(2, 2, w - 4, h - 4, backgroundOverride ?? pal.bountyBase);
        // Subtle parchment fiber grain
        for (int gy = 4; gy < h - 4; gy += 3) {
          pc.fill(4, gy, w - 8, 1,
              Color.lerp(pal.bountyBase, pal.bountyLight, 0.28)!);
        }
        // Top & bottom subtle shadow edge
        pc.fill(2, 2, w - 4, 2, pal.bountyDark);
        pc.fill(2, h - 4, w - 4, 2, pal.bountyDark);
      case RpgCraftStyle.mossyStone:
        pc.drawMossyStone(0, 0, w, h, pal, withMoss: false);
      case RpgCraftStyle.ambushCrimson:
        pc.fill(2, h - 1, w - 2, 1, Colors.black.withValues(alpha: 0.55));
        pc.drawDamaskCrimson(3, 3, w - 6, h - 6, pal);
      case RpgCraftStyle.parchmentSpeech:
        final bodyLeft = speechTailLeft ? 5 : 1;
        final bodyW = w - 6;
        pc.fill(bodyLeft, 1, bodyW, h - 2, pal.outline);
        pc.fill(bodyLeft + 1, 2, bodyW - 2, h - 4, pal.speechCream);
        // Parchment warm edge shading
        pc.fill(bodyLeft + 1, 2, bodyW - 2, 1, const Color(0xFFF6E8C8));
        pc.fill(bodyLeft + 1, h - 3, bodyW - 2, 1, pal.speechEdge);
        pc.fill(bodyLeft + 1, 2, 1, h - 4, pal.speechEdge);
        pc.fill(bodyLeft + bodyW - 2, 2, 1, h - 4, pal.speechEdge);
        // Left-pointing speech tail aimed at Boss
        if (speechTailLeft) {
          final midY = h ~/ 2;
          pc.fill(bodyLeft - 4, midY, 5, 1, pal.outline);
          pc.fill(bodyLeft - 3, midY - 1, 4, 3, pal.outline);
          pc.fill(bodyLeft - 2, midY - 2, 3, 5, pal.outline);
          pc.fill(bodyLeft - 2, midY, 4, 1, pal.speechCream);
          pc.fill(bodyLeft - 1, midY - 1, 3, 3, pal.speechCream);
          pc.dot(bodyLeft - 1, midY + 1, pal.speechEdge);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _CraftFrameBgPainter old) =>
      old.style != style ||
      old.pal != pal ||
      old.backgroundOverride != backgroundOverride ||
      old.warmOak != warmOak ||
      old.speechTailLeft != speechTailLeft;
}

class _CraftFrameFgPainter extends CustomPainter {
  final RpgCraftStyle style;
  final RpgCraftPalette pal;
  final bool withVines;
  final bool hangingVines;
  final bool sapphireCorners;
  final bool braided;
  final Color? accentGemColor;
  final bool speechTailLeft;

  const _CraftFrameFgPainter({
    required this.style,
    required this.pal,
    required this.withVines,
    required this.hangingVines,
    required this.sapphireCorners,
    required this.braided,
    required this.accentGemColor,
    required this.speechTailLeft,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 8 || h < 8) return;

    switch (style) {
      case RpgCraftStyle.indigoRope:
        _paintIndigoRopeBorder(pc, w, h);
      case RpgCraftStyle.carvedWood:
        _paintCarvedWoodBorder(pc, w, h);
      case RpgCraftStyle.woodInset:
        _paintWoodInsetBorder(pc, w, h);
      case RpgCraftStyle.royalScroll:
        _paintRoyalScrollBorder(pc, w, h);
      case RpgCraftStyle.bountyParchment:
        _paintBountyParchmentBorder(pc, w, h);
      case RpgCraftStyle.mossyStone:
        _paintMossOverlay(pc, w, h);
      case RpgCraftStyle.ambushCrimson:
        _paintAmbushCrimsonBorder(pc, w, h);
      case RpgCraftStyle.parchmentSpeech:
        _paintSpeechCorners(pc, w, h);
    }
  }

  void _paintIndigoRopeBorder(PixelCanvas pc, int w, int h) {
    // Tiled braided rope on all 4 sides between corner clasps
    final inset = 6;
    if (braided) {
      pc.drawTiledRopeH(inset, w - inset, 1, pal);
      pc.drawTiledRopeH(inset, w - inset, h - 4, pal);
      pc.drawTiledRopeV(1, inset, h - inset, pal);
      pc.drawTiledRopeV(w - 4, inset, h - inset, pal);
    } else {
      pc.fill(inset, 0, w - inset * 2, 1, pal.outline);
      pc.fill(inset, 1, w - inset * 2, 1, pal.goldBright);
      pc.fill(inset, 2, w - inset * 2, 1, pal.goldMid);
      pc.fill(inset, 3, w - inset * 2, 1, pal.goldShadow);
      pc.fill(inset, h - 4, w - inset * 2, 1, pal.goldShadow);
      pc.fill(inset, h - 3, w - inset * 2, 1, pal.goldMid);
      pc.fill(inset, h - 2, w - inset * 2, 1, pal.goldDark);
      pc.fill(inset, h - 1, w - inset * 2, 1, pal.outline);
      pc.fill(0, inset, 1, h - inset * 2, pal.outline);
      pc.fill(1, inset, 1, h - inset * 2, pal.goldBright);
      pc.fill(2, inset, 1, h - inset * 2, pal.goldMid);
      pc.fill(3, inset, 1, h - inset * 2, pal.goldShadow);
      pc.fill(w - 4, inset, 1, h - inset * 2, pal.goldShadow);
      pc.fill(w - 3, inset, 1, h - inset * 2, pal.goldMid);
      pc.fill(w - 2, inset, 1, h - inset * 2, pal.goldDark);
      pc.fill(w - 1, inset, 1, h - inset * 2, pal.outline);
    }

    // Crisp inner gold hairline frame
    pc.fill(4, 4, w - 8, 1, pal.goldDark.withValues(alpha: 0.55));
    pc.fill(4, h - 5, w - 8, 1, pal.goldDark.withValues(alpha: 0.55));

    // Organic wrapping vines circling along the rails + subtle corner vines
    if (withVines && w >= 24 && h >= 18) {
      final reach = math.min(13, (h ~/ 2) - 1);
      pc.drawCornerVine(0, 0, 1, 1, pal, maxReach: reach);
      pc.drawCornerVine(w - 1, 0, -1, 1, pal, maxReach: reach);
      pc.drawCornerVine(0, h - 1, 1, -1, pal, maxReach: reach);
      pc.drawCornerVine(w - 1, h - 1, -1, -1, pal, maxReach: reach);
      // Circling vine coils wrapping around the horizontal & vertical rails
      pc.drawWrappingVineH(12, w - 12, 1, pal, topRail: true);
      pc.drawWrappingVineH(12, w - 12, h - 4, pal, topRail: false);
      pc.drawWrappingVineV(1, 10, h - 10, pal, leftRail: true);
      pc.drawWrappingVineV(w - 4, 10, h - 10, pal, leftRail: false);
    }

    // Graceful draping hanging vines ONLY when card explicitly has breathing room
    if (hangingVines && w >= 90 && h >= 44) {
      final drapeLen = math.min(18, (h * 0.30).round());
      pc.drawHangingVineCluster(w - 22, 4, drapeLen, pal);
    }

    // 4 1:1 ornate filigree clasps + sapphire corner gems
    if (w >= 20 && h >= 18) {
      pc.drawCornerFiligree(0, 0, 1, 1, pal, withSapphire: sapphireCorners);
      pc.drawCornerFiligree(w - 1, 0, -1, 1, pal,
          withSapphire: sapphireCorners);
      pc.drawCornerFiligree(0, h - 1, 1, -1, pal,
          withSapphire: sapphireCorners);
      pc.drawCornerFiligree(w - 1, h - 1, -1, -1, pal,
          withSapphire: sapphireCorners);
    }
  }

  void _paintCarvedWoodBorder(PixelCanvas pc, int w, int h) {
    final inset = 6;
    if (braided && w > 24 && h > 16) {
      pc.drawTiledRopeH(inset, w - inset, 1, pal);
      pc.drawTiledRopeH(inset, w - inset, h - 4, pal);
      pc.fill(0, inset, 1, h - inset * 2, pal.outline);
      pc.fill(1, inset, 1, h - inset * 2, pal.goldBright);
      pc.fill(2, inset, 1, h - inset * 2, pal.goldMid);
      pc.fill(3, inset, 1, h - inset * 2, pal.woodDeep);
      pc.fill(w - 4, inset, 1, h - inset * 2, pal.woodDeep);
      pc.fill(w - 3, inset, 1, h - inset * 2, pal.goldMid);
      pc.fill(w - 2, inset, 1, h - inset * 2, pal.goldDark);
      pc.fill(w - 1, inset, 1, h - inset * 2, pal.outline);
    } else {
      // Clean beveled gold trim
      pc.fill(0, 0, w, 1, pal.outline);
      pc.fill(1, 1, w - 2, 1, pal.goldBright);
      pc.fill(1, 2, w - 2, 1, pal.goldDark);
      pc.fill(1, h - 3, w - 2, 1, pal.goldMid);
      pc.fill(1, h - 2, w - 2, 1, pal.goldShadow);
      pc.fill(0, h - 1, w, 1, pal.outline);
      pc.fill(0, 0, 1, h, pal.outline);
      pc.fill(1, 1, 1, h - 2, pal.goldMid);
      pc.fill(w - 2, 1, 1, h - 2, pal.goldDark);
      pc.fill(w - 1, 0, 1, h, pal.outline);
    }

    if (withVines && w >= 28 && h >= 18) {
      pc.drawCornerVine(0, 0, 1, 1, pal, maxReach: 11);
      pc.drawCornerVine(w - 1, 0, -1, 1, pal, maxReach: 11);
      pc.drawCornerVine(0, h - 1, 1, -1, pal, maxReach: 11);
      pc.drawCornerVine(w - 1, h - 1, -1, -1, pal, maxReach: 11);
      pc.drawWrappingVineH(14, w - 14, 1, pal, topRail: true);
      pc.drawWrappingVineH(14, w - 14, h - 4, pal, topRail: false);
    }
    if (hangingVines && w >= 90 && h >= 44) {
      final drapeLen = math.min(15, (h * 0.25).round());
      pc.drawHangingVineCluster(w - 20, 4, drapeLen, pal);
    }

    if (w >= 18 && h >= 14) {
      if (sapphireCorners) {
        pc.drawCornerGem(0, 0, pal);
        pc.drawCornerGem(w - 7, 0, pal);
        pc.drawCornerGem(0, h - 7, pal);
        pc.drawCornerGem(w - 7, h - 7, pal);
      } else {
        pc.drawRivetedCorner(0, 0, pal);
        pc.drawRivetedCorner(w - 7, 0, pal);
        pc.drawRivetedCorner(0, h - 7, pal);
        pc.drawRivetedCorner(w - 7, h - 7, pal);
      }
    }
  }

  void _paintWoodInsetBorder(PixelCanvas pc, int w, int h) {
    // Crisp bronze/gold border
    pc.fill(0, 0, w, 1, pal.outline);
    pc.fill(0, h - 1, w, 1, pal.outline);
    pc.fill(0, 0, 1, h, pal.outline);
    pc.fill(w - 1, 0, 1, h, pal.outline);
    pc.fill(1, 1, w - 2, 1, pal.goldMid);
    pc.fill(1, h - 2, w - 2, 1, pal.goldDark);
    pc.fill(1, 1, 1, h - 2, pal.goldMid);
    pc.fill(w - 2, 1, 1, h - 2, pal.goldDark);

    // 4 gold filigree corner triangles
    if (w >= 16 && h >= 14) {
      pc.drawInsetCornerTriangle(1, 1, 1, 1, pal);
      pc.drawInsetCornerTriangle(w - 2, 1, -1, 1, pal);
      pc.drawInsetCornerTriangle(1, h - 2, 1, -1, pal);
      pc.drawInsetCornerTriangle(w - 2, h - 2, -1, -1, pal);
    }
  }

  void _paintRoyalScrollBorder(PixelCanvas pc, int w, int h) {
    // Vertical parchment-gold side borders
    pc.fill(2, 5, 1, h - 10, pal.outline);
    pc.fill(3, 5, 1, h - 10, pal.goldBright);
    pc.fill(4, 5, 1, h - 10, pal.goldMid);
    pc.fill(5, 5, 1, h - 10, pal.goldShadow);

    pc.fill(w - 6, 5, 1, h - 10, pal.goldShadow);
    pc.fill(w - 5, 5, 1, h - 10, pal.goldMid);
    pc.fill(w - 4, 5, 1, h - 10, pal.goldBright);
    pc.fill(w - 3, 5, 1, h - 10, pal.outline);

    // Top & bottom cylindrical royal-navy rolled scroll rods
    void drawScrollRod(int ry) {
      // Gold finial end-caps
      pc.fill(0, ry + 1, 4, 4, pal.outline);
      pc.fill(1, ry + 2, 2, 2, pal.goldBright);
      pc.fill(w - 4, ry + 1, 4, 4, pal.outline);
      pc.fill(w - 3, ry + 2, 2, 2, pal.goldBright);

      // Rolled scroll shaft
      pc.fill(3, ry, w - 6, 6, pal.outline);
      pc.fill(4, ry + 1, w - 8, 1, const Color(0xFF535494));
      pc.fill(4, ry + 2, w - 8, 2, const Color(0xFF393A73));
      pc.fill(4, ry + 4, w - 8, 1, const Color(0xFF23244C));

      // Gold ring bands near each end of the roll
      for (final rx in [5, 7, w - 9, w - 7]) {
        pc.fill(rx, ry + 1, 1, 4, pal.goldMid);
        pc.dot(rx, ry + 1, pal.goldGlow);
        pc.dot(rx, ry + 4, pal.goldShadow);
      }
    }

    drawScrollRod(0);
    drawScrollRod(h - 6);

    // Small gold corner filigree accents inside the scroll body
    if (w >= 24 && h >= 24) {
      pc.drawInsetCornerTriangle(5, 6, 1, 1, pal);
      pc.drawInsetCornerTriangle(w - 6, 6, -1, 1, pal);
      pc.drawInsetCornerTriangle(5, h - 7, 1, -1, pal);
      pc.drawInsetCornerTriangle(w - 6, h - 7, -1, -1, pal);
    }
  }

  void _paintBountyParchmentBorder(PixelCanvas pc, int w, int h) {
    // Carved wood outer border
    pc.fill(0, 0, w, 1, pal.outline);
    pc.fill(0, h - 1, w, 1, pal.outline);
    pc.fill(0, 0, 1, h, pal.outline);
    pc.fill(w - 1, 0, 1, h, pal.outline);
    pc.fill(1, 1, w - 2, 2, pal.woodMid);
    pc.fill(1, h - 3, w - 2, 2, pal.woodDark);
    pc.fill(1, 1, 2, h - 2, pal.woodMid);
    pc.fill(w - 3, 1, 2, h - 2, pal.woodDark);

    // Stitched parchment dashed border inside
    for (int sx = 5; sx < w - 5; sx += 4) {
      pc.fill(sx, 4, 2, 1, pal.bountyDark);
      pc.fill(sx, h - 5, 2, 1, pal.bountyDark);
    }
    for (int sy = 6; sy < h - 6; sy += 4) {
      pc.fill(4, sy, 1, 2, pal.bountyDark);
      pc.fill(w - 5, sy, 1, 2, pal.bountyDark);
    }

    // Top-left carved wooden corner tab + metallic pixel nail
    pc.fill(0, 0, 8, 8, pal.outline);
    pc.drawWoodPlank(1, 1, 6, 6, pal);
    pc.fill(3, 3, 3, 3, pal.stoneOutline);
    pc.fill(3, 3, 2, 2, pal.stoneHighlight);
    pc.dot(4, 4, pal.stoneMid);

    // Top-right carved wooden corner tab + crisp emerald leaf
    pc.fill(w - 8, 0, 8, 8, pal.outline);
    pc.drawWoodPlank(w - 7, 1, 6, 6, pal);
    pc.dot(w - 5, 4, pal.vineDark);
    pc.dot(w - 4, 3, pal.vineMid);
    pc.dot(w - 3, 2, pal.vineBright);
    pc.dot(w - 4, 4, pal.vineMid);
    pc.dot(w - 3, 3, pal.vineBright);
    // Bottom-left & bottom-right small wood corner anchor caps
    pc.fill(0, h - 6, 6, 6, pal.outline);
    pc.drawWoodPlank(1, h - 5, 4, 4, pal);
    pc.fill(w - 6, h - 6, 6, 6, pal.outline);
    pc.drawWoodPlank(w - 5, h - 5, 4, 4, pal);
  }

  void _paintMossOverlay(PixelCanvas pc, int w, int h) {
    // Organic pixel moss tufts over stone border
    void mossCluster(int mx, int my, int mw, int mh) {
      for (int iy = 0; iy < mh; iy++) {
        for (int ix = 0; ix < mw; ix++) {
          final edge = ix == 0 || iy == 0 || ix == mw - 1 || iy == mh - 1;
          if (edge && (ix + iy) % 2 == 0) continue;
          final c = iy == 0
              ? pal.vineBright
              : (ix + iy) % 3 == 0
                  ? pal.vineDark
                  : pal.vineMid;
          pc.dot(mx + ix, my + iy, c);
        }
      }
    }

    mossCluster(1, 0, math.min(7, math.max(4, w ~/ 5)), 3);
    if (w > 22) {
      mossCluster(w - 11, 0, 10, 4);
      mossCluster(w - 4, 3, 3, math.min(9, math.max(3, h - 6)));
      mossCluster(w - 10, h - 3, 9, 3);
    }
    mossCluster(1, h - 3, math.min(6, math.max(3, w ~/ 5)), 2);
  }

  void _paintAmbushCrimsonBorder(PixelCanvas pc, int w, int h) {
    // Carved oak outer rail
    pc.fill(0, 0, w, 1, pal.outline);
    pc.fill(0, h - 1, w, 1, pal.outline);
    pc.fill(0, 0, 1, h, pal.outline);
    pc.fill(w - 1, 0, 1, h, pal.outline);

    pc.drawWoodPlank(1, 1, w - 2, 3, pal, warmOak: true);
    pc.drawWoodPlank(1, h - 4, w - 2, 3, pal, warmOak: true);
    pc.drawWoodPlank(1, 4, 3, h - 8, pal, warmOak: true);
    pc.drawWoodPlank(w - 4, 4, 3, h - 8, pal, warmOak: true);

    // Gold inner edge trim
    pc.fill(4, 4, w - 8, 1, pal.goldDark);
    pc.fill(4, h - 5, w - 8, 1, pal.goldDark);
    pc.fill(4, 4, 1, h - 8, pal.goldDark);
    pc.fill(w - 5, 4, 1, h - 8, pal.goldDark);

    // Lush emerald vines wrapping sides & corners
    if (w >= 26 && h >= 22) {
      pc.drawCornerVine(0, 0, 1, 1, pal);
      pc.drawCornerVine(w - 1, 0, -1, 1, pal);
      pc.drawCornerVine(0, h - 1, 1, -1, pal);
      pc.drawCornerVine(w - 1, h - 1, -1, -1, pal);
    }

    // 4 sapphire corner clasps
    pc.drawCornerGem(0, 0, pal);
    pc.drawCornerGem(w - 7, 0, pal);
    pc.drawCornerGem(0, h - 7, pal);
    pc.drawCornerGem(w - 7, h - 7, pal);
  }

  void _paintSpeechCorners(PixelCanvas pc, int w, int h) {
    final left = speechTailLeft ? 5 : 1;
    final right = w - 2;
    // Tiny wood-brown corner vine twigs on the right corners like Timer ref
    pc.dot(right - 2, 2, pal.woodMid);
    pc.dot(right - 1, 3, pal.woodMid);
    pc.dot(right - 3, 2, pal.woodWarm);
    pc.dot(right - 2, h - 3, pal.woodMid);
    pc.dot(right - 1, h - 4, pal.woodMid);
    pc.dot(left + 2, 2, pal.woodMid);
    pc.dot(left + 1, 3, pal.woodMid);
  }

  @override
  bool shouldRepaint(covariant _CraftFrameFgPainter old) =>
      old.style != style ||
      old.pal != pal ||
      old.withVines != withVines ||
      old.hangingVines != hangingVines ||
      old.sapphireCorners != sapphireCorners ||
      old.braided != braided ||
      old.accentGemColor != accentGemColor ||
      old.speechTailLeft != speechTailLeft;
}

/// Seamless composite frame for the Home Priority Quest Card:
/// Carved mahogany plank header with top-center shield emblem + sapphire seam +
/// deep indigo body framed in antique gold filigree.
class RpgPriorityFrame extends StatelessWidget {
  final Widget header;
  final Widget body;
  final EdgeInsetsGeometry bodyPadding;

  const RpgPriorityFrame({
    super.key,
    required this.header,
    required this.body,
    this.bodyPadding = const EdgeInsets.fromLTRB(16, 14, 16, 16),
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    return RepaintBoundary(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Carved wood plank header band
              CustomPaint(
                isComplex: true,
                willChange: false,
                painter: _PriorityHeaderPainter(pal),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
                  child: header,
                ),
              ),
              // Seamless indigo body card fused directly beneath the header rail
              CustomPaint(
                isComplex: true,
                willChange: false,
                painter: _PriorityBodyBgPainter(pal),
                foregroundPainter: _PriorityBodyFgPainter(pal),
                child: RepaintBoundary(
                  child: Material(
                    color: Colors.transparent,
                    child: Padding(padding: bodyPadding, child: body),
                  ),
                ),
              ),
            ],
          ),
          // Top-center carved shield/cross emblem overlapping top edge
          Positioned(
            top: -6,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 22,
                  child: CustomPaint(painter: _ShieldEmblemPainter(pal)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityHeaderPainter extends CustomPainter {
  final RpgCraftPalette pal;
  const _PriorityHeaderPainter(this.pal);

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 14 || h < 10) return;

    pc.fill(0, 0, w, h, pal.outline);
    pc.drawWoodPlank(2, 2, w - 4, h - 4, pal, warmOak: false);

    // Top & bottom beveled gold trim
    pc.fill(6, 1, w - 12, 1, pal.goldBright);
    pc.fill(6, 2, w - 12, 1, pal.goldDark);
    pc.fill(2, h - 3, w - 4, 1, pal.goldMid);
    pc.fill(2, h - 2, w - 4, 1, pal.goldShadow);

    // Side gold rails
    pc.fill(1, 5, 1, h - 7, pal.goldMid);
    pc.fill(w - 2, 5, 1, h - 7, pal.goldDark);

    // Top brass riveted corners
    pc.drawRivetedCorner(0, 0, pal);
    pc.drawRivetedCorner(w - 7, 0, pal);

    // Small sapphire seam jewel centered on the bottom divider rail
    final midX = w ~/ 2;
    pc.fill(midX - 2, h - 4, 5, 4, pal.outline);
    pc.fill(midX - 1, h - 3, 3, 2, pal.goldMid);
    pc.dot(midX, h - 3, pal.gemBright);
    pc.dot(midX, h - 2, pal.gemMid);

    // Corner filigree tabs hugging bottom-left & bottom-right of header
    pc.fill(1, h - 4, 5, 3, pal.goldMid);
    pc.dot(2, h - 3, pal.goldBright);
    pc.fill(w - 6, h - 4, 5, 3, pal.goldMid);
    pc.dot(w - 3, h - 3, pal.goldBright);
  }

  @override
  bool shouldRepaint(covariant _PriorityHeaderPainter old) => old.pal != pal;
}

class _PriorityBodyBgPainter extends CustomPainter {
  final RpgCraftPalette pal;
  const _PriorityBodyBgPainter(this.pal);

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 8 || h < 8) return;
    pc.drawIndigoInterior(2, 0, w - 4, h - 3, pal);
  }

  @override
  bool shouldRepaint(covariant _PriorityBodyBgPainter old) => old.pal != pal;
}

class _PriorityBodyFgPainter extends CustomPainter {
  final RpgCraftPalette pal;
  const _PriorityBodyFgPainter(this.pal);

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 14 || h < 12) return;

    // Left & right crisp double-gold side rails
    pc.fill(0, 0, 1, h - 5, pal.outline);
    pc.fill(1, 0, 1, h - 5, pal.goldMid);
    pc.fill(2, 0, 1, h - 5, pal.goldDark);
    pc.fill(w - 3, 0, 1, h - 5, pal.goldDark);
    pc.fill(w - 2, 0, 1, h - 5, pal.goldMid);
    pc.fill(w - 1, 0, 1, h - 5, pal.outline);

    // Bottom braided rope rail + tasteful vines + sapphire corner clasps
    pc.drawTiledRopeH(6, w - 6, h - 4, pal);
    if (w >= 24 && h >= 18) {
      pc.drawCornerVine(0, h - 1, 1, -1, pal, maxReach: 11);
      pc.drawCornerVine(w - 1, h - 1, -1, -1, pal, maxReach: 11);
    }
    pc.drawCornerFiligree(0, h - 1, 1, -1, pal, withSapphire: true);
    pc.drawCornerFiligree(w - 1, h - 1, -1, -1, pal, withSapphire: true);
  }

  @override
  bool shouldRepaint(covariant _PriorityBodyFgPainter old) => old.pal != pal;
}

class _ShieldEmblemPainter extends CustomPainter {
  final RpgCraftPalette pal;
  const _ShieldEmblemPainter(this.pal);

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    pc.drawShieldEmblem(pc.cols(size.width) ~/ 2, 0, pal);
  }

  @override
  bool shouldRepaint(covariant _ShieldEmblemPainter old) => old.pal != pal;
}

/// Crimson-and-gold jeweled quest type badge ("MAIN", "SIDE", "DAILY").
class RpgJeweledBadge extends StatelessWidget {
  final String label;
  final Color fill;
  final Color highlight;
  final Color textColor;

  const RpgJeweledBadge({
    super.key,
    required this.label,
    required this.fill,
    required this.highlight,
    this.textColor = const Color(0xFFFFF5DC),
  });

  factory RpgJeweledBadge.main(RpgCraftPalette pal) => RpgJeweledBadge(
        label: 'MAIN',
        fill: pal.crimsonMid,
        highlight: pal.crimsonBright,
      );

  factory RpgJeweledBadge.side(RpgCraftPalette pal) => RpgJeweledBadge(
        label: 'SIDE',
        fill: const Color(0xFF1D4E7A),
        highlight: const Color(0xFF2E79B8),
      );

  factory RpgJeweledBadge.daily(RpgCraftPalette pal) => RpgJeweledBadge(
        label: 'DAILY',
        fill: pal.emeraldDark,
        highlight: pal.emeraldMid,
      );

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    return CustomPaint(
      painter: _JeweledBadgePainter(pal: pal, fill: fill, highlight: highlight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        child: Text(
          label,
          style: PixelFonts.label(size: 13, color: textColor).copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            shadows: const [
              Shadow(color: Colors.black87, offset: Offset(0, 1.5)),
            ],
          ),
        ),
      ),
    );
  }
}

class _JeweledBadgePainter extends CustomPainter {
  final RpgCraftPalette pal;
  final Color fill;
  final Color highlight;
  const _JeweledBadgePainter({
    required this.pal,
    required this.fill,
    required this.highlight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 10 || h < 8) return;

    // Stepped octagonal shield pill silhouette
    pc.fill(2, 0, w - 4, h, pal.outline);
    pc.fill(1, 1, w - 2, h - 2, pal.outline);
    pc.fill(0, 2, w, h - 4, pal.outline);

    // Gold border ring
    pc.fill(2, 1, w - 4, h - 2, pal.goldMid);
    pc.fill(1, 2, w - 2, h - 4, pal.goldMid);
    pc.fill(2, 1, w - 4, 1, pal.goldBright);
    pc.fill(2, h - 2, w - 4, 1, pal.goldShadow);

    // Velvet / jewel fill
    pc.fill(3, 2, w - 6, h - 4, fill);
    pc.fill(3, 2, w - 6, 1, highlight);

    // Left & right side diamond studs
    final midY = h ~/ 2;
    pc.dot(1, midY, pal.goldGlow);
    pc.dot(w - 2, midY, pal.goldGlow);
  }

  @override
  bool shouldRepaint(covariant _JeweledBadgePainter old) =>
      old.pal != pal || old.fill != fill || old.highlight != highlight;
}

/// Crisp fixed-aspect section header flourishes (`QUESTS`, `DAILY QUESTS`, `MAJOR QUEST`).
class RpgSectionHeader extends StatelessWidget {
  final String title;
  final bool crowned;
  final bool woodBanner;
  final Widget? trailing;

  const RpgSectionHeader({
    super.key,
    required this.title,
    this.crowned = false,
    this.woodBanner = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;

    if (woodBanner) {
      return Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 256),
            child: CustomPaint(
              painter: _WoodSectionRibbonPainter(pal, crowned: crowned),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  42,
                  crowned ? 17 : 9,
                  42,
                  11,
                ),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: PixelFonts.title(
                    size: 14.5,
                    color: pal.isLight ? const Color(0xFF241306) : pal.goldGlow,
                  ).copyWith(
                    height: 1.0,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                    shadows: [
                      Shadow(
                        color: pal.woodTextShadow,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (trailing != null)
            Positioned(
              right: 0,
              child: trailing!,
            ),
        ],
      );
    }

    // Minimalist gold-and-leaf flourish divider (`QUESTS`, `DATA & PROFILE`)
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxTextWidth = math.max(48.0, constraints.maxWidth - 88.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Container(
                  height: 2,
                  color: pal.goldDark.withValues(alpha: 0.48),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 16,
                height: 12,
                child: CustomPaint(
                  painter: _LeafFlourishPainter(pal, pointingLeft: true),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxTextWidth),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    title,
                    maxLines: 1,
                    textHeightBehavior: const TextHeightBehavior(
                      applyHeightToFirstAscent: false,
                      applyHeightToLastDescent: false,
                    ),
                    style: PixelFonts.title(size: 14, color: pal.woodTextGold)
                        .copyWith(
                      height: 1.0,
                      letterSpacing: 1.4,
                      shadows: [
                        Shadow(
                          color: pal.woodTextShadow,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 16,
                height: 12,
                child: CustomPaint(
                  painter: _LeafFlourishPainter(pal, pointingLeft: false),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 2,
                  color: pal.goldDark.withValues(alpha: 0.48),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LeafFlourishPainter extends CustomPainter {
  final RpgCraftPalette pal;
  final bool pointingLeft;
  const _LeafFlourishPainter(this.pal, {required this.pointingLeft});

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final midY = pc.rows(size.height) ~/ 2;
    pc.drawLeafFlourish(pointingLeft ? w - 1 : 0, midY, pointingLeft, pal);
  }

  @override
  bool shouldRepaint(covariant _LeafFlourishPainter old) =>
      old.pal != pal || old.pointingLeft != pointingLeft;
}

class _WoodSectionRibbonPainter extends CustomPainter {
  final RpgCraftPalette pal;
  final bool crowned;
  const _WoodSectionRibbonPainter(this.pal, {required this.crowned});

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 40 || h < 12) return;

    final top = crowned ? 6 : 2;
    final barH = h - top - 2;
    final left = 13;
    final right = w - 13;
    final barW = right - left;

    // Carved medieval wooden tavern signboard body
    pc.fill(left, top, barW, barH, pal.outline);
    pc.drawWoodPlank(left + 1, top + 1, barW - 2, barH - 2, pal);

    // Finished double-beveled bronze/gold top & bottom signboard rails
    pc.fill(left + 2, top + 1, barW - 4, 1, pal.goldBright);
    pc.fill(left + 2, top + 2, barW - 4, 1, pal.goldDark);
    pc.fill(left + 2, top + barH - 3, barW - 4, 1, pal.goldMid);
    pc.fill(left + 2, top + barH - 2, barW - 4, 1, pal.goldShadow);

    // Finished gold beveled corner end-caps on all 4 corners (no raw cut-off corners!)
    void endCap(int cx, int cy) {
      pc.fill(cx, cy, 4, 4, pal.outline);
      pc.fill(cx + 1, cy + 1, 2, 2, pal.goldMid);
      pc.dot(cx + 1, cy + 1, pal.goldGlow);
    }

    endCap(left, top);
    endCap(right - 4, top);
    endCap(left, top + barH - 4);
    endCap(right - 4, top + barH - 4);

    // Lush curving gold scrollwork & woody vine branches embracing BOTH ends!
    final midY = top + barH ~/ 2;
    pc.drawSignboardScrollBranch(left + 1, midY, true, pal);
    pc.drawSignboardScrollBranch(right - 2, midY, false, pal);

    // Seated royal golden crown + sparkle stars for MAIN QUESTS
    if (crowned) {
      pc.drawCrownEmblem(w ~/ 2, 0, pal);
    }
  }

  @override
  bool shouldRepaint(covariant _WoodSectionRibbonPainter old) =>
      old.pal != pal || old.crowned != crowned;
}

/// Thin antique-bronze ornamental row divider with diamond accents (Menu list).
class RpgOrnamentalDivider extends StatelessWidget {
  const RpgOrnamentalDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    return SizedBox(
      height: 8,
      width: double.infinity,
      child: CustomPaint(painter: _OrnamentalDividerPainter(pal)),
    );
  }
}

class _OrnamentalDividerPainter extends CustomPainter {
  final RpgCraftPalette pal;
  const _OrnamentalDividerPainter(this.pal);

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final midY = pc.rows(size.height) ~/ 2;
    if (w < 10) return;
    pc.fill(2, midY, w - 4, 1, pal.goldDark.withValues(alpha: 0.6));
    // Diamond studs at left & right ends
    for (final dx in [2, w - 4]) {
      pc.dot(dx, midY, pal.goldBright);
      pc.dot(dx + 1, midY - 1, pal.goldMid);
      pc.dot(dx + 1, midY + 1, pal.goldMid);
      pc.dot(dx + 2, midY, pal.goldBright);
    }
  }

  @override
  bool shouldRepaint(covariant _OrnamentalDividerPainter old) => old.pal != pal;
}
