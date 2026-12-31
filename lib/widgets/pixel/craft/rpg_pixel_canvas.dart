import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'rpg_craft_palette.dart';

/// Pixel-grid drawing helper snapped to clean virtual pixel units (`px = 2.0`),
/// guaranteeing razor-sharp 16-bit edges, seamlessly tiled ropes/grain/stone,
/// and 1:1 unstretched corner ornaments at every phone size and DPR.
class PixelCanvas {
  final Canvas canvas;
  final double px;
  final Paint _paint = Paint()..isAntiAlias = false;

  PixelCanvas(this.canvas, {this.px = 2.0});

  int cols(double width) => math.max(1, (width / px).floor());
  int rows(double height) => math.max(1, (height / px).floor());

  void dot(int x, int y, Color c) {
    _paint.color = c;
    canvas.drawRect(Rect.fromLTWH(x * px, y * px, px, px), _paint);
  }

  void fill(int x, int y, int w, int h, Color c) {
    if (w <= 0 || h <= 0) return;
    _paint.color = c;
    canvas.drawRect(Rect.fromLTWH(x * px, y * px, w * px, h * px), _paint);
  }

  void fillRect(Rect r, Color c) {
    if (r.width <= 0 || r.height <= 0) return;
    _paint.color = c;
    canvas.drawRect(r, _paint);
  }

  void _drawPath(Path p, Color c) {
    _paint.color = c;
    canvas.drawPath(p, _paint);
  }

  /// Draws a seamlessly repeating horizontal braided rope (3px tall in grid units)
  /// with warm 6-unit intertwined diagonal twists — color-batched into 4 Paths
  /// for silky 60-120 FPS rendering on mobile GPUs.
  void drawTiledRopeH(
    int startX,
    int endX,
    int y,
    RpgCraftPalette pal, {
    bool withOutline = true,
  }) {
    if (endX <= startX) return;
    if (withOutline) {
      fill(startX, y - 1, endX - startX, 1, pal.outline);
      fill(startX, y + 3, endX - startX, 1, pal.outline);
    }
    final pShadow = Path();
    final pDark = Path();
    final pMid = Path();
    final pBright = Path();
    final y0 = y * px;
    final y1 = (y + 1) * px;
    final y2 = (y + 2) * px;

    for (int x = startX; x < endX; x++) {
      final p = (x - startX) % 6;
      final lx = x * px;
      if (p == 0) {
        pShadow.addRect(Rect.fromLTWH(lx, y0, px, px));
        pDark.addRect(Rect.fromLTWH(lx, y1, px, px));
        pMid.addRect(Rect.fromLTWH(lx, y2, px, px));
      } else if (p == 1) {
        pDark.addRect(Rect.fromLTWH(lx, y0, px, px));
        pMid.addRect(Rect.fromLTWH(lx, y1, px, px));
        pBright.addRect(Rect.fromLTWH(lx, y2, px, px));
      } else if (p == 2) {
        pMid.addRect(Rect.fromLTWH(lx, y0, px, px));
        pBright.addRect(Rect.fromLTWH(lx, y1, px, px));
        pMid.addRect(Rect.fromLTWH(lx, y2, px, px));
      } else if (p == 3) {
        pBright.addRect(Rect.fromLTWH(lx, y0, px, px));
        pMid.addRect(Rect.fromLTWH(lx, y1, px, px));
        pDark.addRect(Rect.fromLTWH(lx, y2, px, px));
      } else if (p == 4) {
        pMid.addRect(Rect.fromLTWH(lx, y0, px, px));
        pDark.addRect(Rect.fromLTWH(lx, y1, px, px));
        pShadow.addRect(Rect.fromLTWH(lx, y2, px, px));
      } else {
        pShadow.addRect(Rect.fromLTWH(lx, y0, px, px * 2));
        pDark.addRect(Rect.fromLTWH(lx, y2, px, px));
      }
    }
    _drawPath(pShadow, pal.goldShadow);
    _drawPath(pDark, pal.goldDark);
    _drawPath(pMid, pal.goldMid);
    _drawPath(pBright, pal.goldBright);
  }

  /// Draws a seamlessly repeating vertical braided rope (3px wide in grid units)
  /// — color-batched into 4 Paths for zero mobile draw-call overhead.
  void drawTiledRopeV(
    int x,
    int startY,
    int endY,
    RpgCraftPalette pal, {
    bool withOutline = true,
  }) {
    if (endY <= startY) return;
    if (withOutline) {
      fill(x - 1, startY, 1, endY - startY, pal.outline);
      fill(x + 3, startY, 1, endY - startY, pal.outline);
    }
    final pShadow = Path();
    final pDark = Path();
    final pMid = Path();
    final pBright = Path();
    final x0 = x * px;
    final x1 = (x + 1) * px;
    final x2 = (x + 2) * px;

    for (int y = startY; y < endY; y++) {
      final p = (y - startY) % 6;
      final ty = y * px;
      if (p == 0) {
        pShadow.addRect(Rect.fromLTWH(x0, ty, px, px));
        pDark.addRect(Rect.fromLTWH(x1, ty, px, px));
        pMid.addRect(Rect.fromLTWH(x2, ty, px, px));
      } else if (p == 1) {
        pDark.addRect(Rect.fromLTWH(x0, ty, px, px));
        pMid.addRect(Rect.fromLTWH(x1, ty, px, px));
        pBright.addRect(Rect.fromLTWH(x2, ty, px, px));
      } else if (p == 2) {
        pMid.addRect(Rect.fromLTWH(x0, ty, px, px));
        pBright.addRect(Rect.fromLTWH(x1, ty, px, px));
        pMid.addRect(Rect.fromLTWH(x2, ty, px, px));
      } else if (p == 3) {
        pBright.addRect(Rect.fromLTWH(x0, ty, px, px));
        pMid.addRect(Rect.fromLTWH(x1, ty, px, px));
        pDark.addRect(Rect.fromLTWH(x2, ty, px, px));
      } else if (p == 4) {
        pMid.addRect(Rect.fromLTWH(x0, ty, px, px));
        pDark.addRect(Rect.fromLTWH(x1, ty, px, px));
        pShadow.addRect(Rect.fromLTWH(x2, ty, px, px));
      } else {
        pShadow.addRect(Rect.fromLTWH(x0, ty, px * 2, px));
        pDark.addRect(Rect.fromLTWH(x2, ty, px, px));
      }
    }
    _drawPath(pShadow, pal.goldShadow);
    _drawPath(pDark, pal.goldDark);
    _drawPath(pMid, pal.goldMid);
    _drawPath(pBright, pal.goldBright);
  }

  /// Faceted 4x4 grid-unit sapphire (or realm) gem in a 6x6 gold bezel.
  void drawCornerGem(
    int x,
    int y,
    RpgCraftPalette pal, {
    Color? gemMidOverride,
    Color? gemBrightOverride,
    Color? gemDarkOverride,
  }) {
    final gDark = gemDarkOverride ?? pal.gemDark;
    final gMid = gemMidOverride ?? pal.gemMid;
    final gBright = gemBrightOverride ?? pal.gemBright;

    // 7x7 outer ink + gold clasp
    fill(x, y, 7, 7, pal.outline);
    fill(x + 1, y + 1, 5, 5, pal.goldMid);
    fill(x + 1, y + 1, 5, 1, pal.goldBright);
    fill(x + 1, y + 1, 1, 5, pal.goldBright);
    fill(x + 1, y + 5, 5, 1, pal.goldShadow);
    fill(x + 5, y + 1, 1, 5, pal.goldShadow);

    // 3x3 faceted jewel center
    fill(x + 2, y + 2, 3, 3, gMid);
    dot(x + 2, y + 2, pal.gemSpec);
    dot(x + 3, y + 2, gBright);
    dot(x + 2, y + 3, gBright);
    dot(x + 4, y + 3, gDark);
    dot(x + 3, y + 4, gDark);
    dot(x + 4, y + 4, gDark);
  }

  /// Ornate gold filigree corner curl extending inward from a corner clasp.
  /// [dx] = +1 for left corners, -1 for right corners.
  /// [dy] = +1 for top corners, -1 for bottom corners.
  void drawCornerFiligree(
    int cornerX,
    int cornerY,
    int dx,
    int dy,
    RpgCraftPalette pal, {
    bool withSapphire = true,
  }) {
    // Draw main clasp box anchored at (cornerX, cornerY) going inward by (dx, dy)
    final bx = dx > 0 ? cornerX : cornerX - 6;
    final by = dy > 0 ? cornerY : cornerY - 6;
    if (withSapphire) {
      drawCornerGem(bx, by, pal);
    } else {
      drawRivetedCorner(bx, by, pal);
    }

    // Gold scroll bracket arms along horizontal & vertical edges
    for (int i = 7; i <= 11; i++) {
      dot(cornerX + dx * i, cornerY + dy * 1, pal.goldBright);
      dot(cornerX + dx * i, cornerY + dy * 2, pal.goldMid);
      dot(cornerX + dx * i, cornerY + dy * 3, pal.goldShadow);

      dot(cornerX + dx * 1, cornerY + dy * i, pal.goldBright);
      dot(cornerX + dx * 2, cornerY + dy * i, pal.goldMid);
      dot(cornerX + dx * 3, cornerY + dy * i, pal.goldShadow);
    }

    // Tiny inward decorative curl flourish
    dot(cornerX + dx * 7, cornerY + dy * 4, pal.goldMid);
    dot(cornerX + dx * 8, cornerY + dy * 4, pal.goldBright);
    dot(cornerX + dx * 8, cornerY + dy * 5, pal.goldDark);
    dot(cornerX + dx * 4, cornerY + dy * 7, pal.goldMid);
    dot(cornerX + dx * 4, cornerY + dy * 8, pal.goldBright);
    dot(cornerX + dx * 5, cornerY + dy * 8, pal.goldDark);

    // Diagonal inner filigree accent
    dot(cornerX + dx * 6, cornerY + dy * 6, pal.goldBright);
    dot(cornerX + dx * 7, cornerY + dy * 6, pal.goldDark);
    dot(cornerX + dx * 6, cornerY + dy * 7, pal.goldDark);
  }

  /// Chunky brass riveted corner bracket (Bottom Dock / Reminder Banner / Wood headers).
  void drawRivetedCorner(int x, int y, RpgCraftPalette pal) {
    fill(x, y, 7, 7, pal.outline);
    fill(x + 1, y + 1, 5, 5, pal.goldMid);
    fill(x + 1, y + 1, 5, 1, pal.goldBright);
    fill(x + 1, y + 1, 1, 5, pal.goldBright);
    fill(x + 1, y + 5, 5, 1, pal.goldShadow);
    fill(x + 5, y + 1, 1, 5, pal.goldShadow);
    // Raised gold rivet dot
    fill(x + 3, y + 3, 2, 2, pal.goldShadow);
    dot(x + 3, y + 3, pal.goldGlow);
  }

  /// Delicate gold corner triangle filigree (for dark wood inset boxes).
  void drawInsetCornerTriangle(
    int cornerX,
    int cornerY,
    int dx,
    int dy,
    RpgCraftPalette pal,
  ) {
    for (int step = 0; step < 5; step++) {
      for (int span = 0; span < 5 - step; span++) {
        final gx = cornerX + dx * (step + 1);
        final gy = cornerY + dy * (span + 1);
        final isDiag = step + span == 4;
        final isEdge = step == 0 || span == 0;
        if (isDiag || isEdge) {
          dot(gx, gy, (step + span) <= 2 ? pal.goldBright : pal.goldMid);
        } else {
          dot(gx, gy, pal.goldShadow);
        }
      }
    }
  }

  /// Organic pixel vines wrapping/circling around a corner and along rails.
  void drawCornerVine(
    int cornerX,
    int cornerY,
    int dx,
    int dy,
    RpgCraftPalette pal, {
    int maxReach = 14,
  }) {
    final stemPts = <(int, int)>[
      (6, 2),
      (7, 2),
      (8, 1),
      (9, 1),
      (10, 2),
      (11, 3),
      (12, 3),
      (13, 2),
      (14, 1),
      (2, 6),
      (2, 7),
      (1, 8),
      (2, 9),
      (3, 10),
      (3, 11),
      (2, 12),
    ];
    for (final pt in stemPts) {
      if (pt.$1 > maxReach || pt.$2 > maxReach) continue;
      final gx = cornerX + dx * pt.$1;
      final gy = cornerY + dy * pt.$2;
      dot(gx, gy + dy, pal.vineOutline);
      dot(gx, gy, pal.vineDark);
    }

    void leaf(int lx, int ly) {
      if (lx > maxReach || ly > maxReach) return;
      final gx = cornerX + dx * lx;
      final gy = cornerY + dy * ly;
      dot(gx, gy, pal.vineBright);
      dot(gx + dx, gy, pal.vineMid);
      dot(gx, gy + dy, pal.vineMid);
      dot(gx + dx, gy + dy, pal.vineDark);
    }

    leaf(8, 0);
    leaf(12, 4);
    leaf(0, 8);
    leaf(4, 10);
  }

  /// Organic circling vine coils wrapping over-and-under a horizontal rail.
  void drawWrappingVineH(
    int startX,
    int endX,
    int railY,
    RpgCraftPalette pal, {
    bool topRail = true,
  }) {
    if (endX - startX < 28) return;
    final inDir = topRail ? 1 : -1;
    // Asymmetric organic coil placements so it never reads as mechanical tinsel
    final span = endX - startX;
    final anchors = <int>[
      startX + (span * 0.16).round(),
      startX + (span * 0.44).round(),
      startX + (span * 0.76).round(),
    ];
    for (var idx = 0; idx < anchors.length; idx++) {
      final ax = anchors[idx];
      if (ax < startX + 4 || ax > endX - 10) continue;
      // Diagonal vine coil wrapping over the braided rope (4-5px wide spiral)
      for (int i = 0; i < 6; i++) {
        final gx = ax + i;
        final gy = railY + (i ~/ 2);
        dot(gx, gy + 1, pal.vineOutline);
        dot(gx, gy, i.isEven ? pal.vineDark : pal.vineMid);
      }
      // Small organic leaf pair sprouting off the coil
      final leafY = railY + (idx.isEven ? -inDir : inDir * 3);
      dot(ax + 2, leafY, pal.vineBright);
      dot(ax + 3, leafY, pal.vineMid);
      dot(ax + 3, leafY + inDir, pal.vineDark);
      dot(ax + 5, railY + inDir * 2, pal.vineMid);
      dot(ax + 6, railY + inDir * 2, pal.vineBright);
    }
  }

  /// Organic circling vine coils wrapping over-and-under a vertical rail.
  void drawWrappingVineV(
    int railX,
    int startY,
    int endY,
    RpgCraftPalette pal, {
    bool leftRail = true,
  }) {
    if (endY - startY < 24) return;
    final inDir = leftRail ? 1 : -1;
    final midY = startY + ((endY - startY) * (leftRail ? 0.38 : 0.62)).round();
    for (int i = 0; i < 6; i++) {
      final gy = midY + i;
      final gx = railX + (i ~/ 2);
      dot(gx + 1, gy, pal.vineOutline);
      dot(gx, gy, i.isEven ? pal.vineDark : pal.vineMid);
    }
    dot(railX + inDir * 3, midY + 2, pal.vineBright);
    dot(railX + inDir * 3, midY + 3, pal.vineMid);
    dot(railX - inDir, midY + 4, pal.vineMid);
  }

  /// Graceful asymmetric hanging/draping vine tendrils dropping down from the
  /// top-right rail ONLY on cards with open breathing space (user sketch #2!).
  void drawHangingVineCluster(
    int anchorX,
    int startY,
    int lengthUnits,
    RpgCraftPalette pal,
  ) {
    if (lengthUnits < 8) return;
    // Primary longer swaying tendril
    void drawTendril(int baseX, int topY, int len, int swaySign) {
      for (int step = 0; step < len; step++) {
        final sway = (math.sin(step * 0.42) * 1.6 * swaySign).round();
        final gx = baseX + sway;
        final gy = topY + step;
        // Thin woody/mossy stem with subtle shadow
        dot(gx + 1, gy, pal.vineOutline);
        dot(gx, gy, step % 3 == 0 ? pal.vineDark : pal.vineMid);

        // Alternating small organic pixel leaves along the hanging tendril
        if (step >= 2 && step < len - 1 && step % 3 == 0) {
          final side = (step ~/ 3).isEven ? -1 : 1;
          dot(gx + side, gy, pal.vineMid);
          dot(gx + side * 2, gy, pal.vineBright);
          dot(gx + side, gy + 1, pal.vineDark);
        }
      }
      // Delicate leaf bud tip at the bottom of the hanging vine
      final tipX = baseX + (math.sin(len * 0.42) * 1.6 * swaySign).round();
      dot(tipX, topY + len, pal.vineBright);
      dot(tipX - 1, topY + len - 1, pal.vineMid);
    }

    drawTendril(anchorX, startY, lengthUnits, 1);
    drawTendril(anchorX - 8, startY, (lengthUnits * 0.65).round(), -1);
  }

  /// Carved mahogany / oak / sunlit-birch wood fill with gentle organic grain.
  void drawWoodPlank(
    int x,
    int y,
    int w,
    int h,
    RpgCraftPalette pal, {
    bool warmOak = false,
  }) {
    if (w <= 0 || h <= 0) return;
    final base = warmOak ? pal.woodWarm : pal.woodDark;
    final grainLight = warmOak ? pal.woodHighlight : pal.woodMid;
    final grainDark = warmOak ? pal.woodDark : pal.woodDeep;

    fill(x, y, w, h, base);

    // Gentle organic wood grain (subtle contrast so text reads effortlessly)
    for (int gy = y + 1; gy < y + h - 1; gy++) {
      final rowIdx = gy - y;
      if (rowIdx % 5 == 1) {
        fill(x + 2, gy, math.max(1, w - 4), 1,
            Color.lerp(base, grainLight, 0.22)!);
      } else if (rowIdx % 6 == 4) {
        fill(x + 3, gy, math.max(1, w - 6), 1,
            Color.lerp(base, grainDark, 0.18)!);
      }
      final knotOffset = (rowIdx * 19 + 7) % math.max<int>(8, w - 8);
      if (rowIdx % 4 == 2 && w > 16) {
        fill(x + 4 + knotOffset, gy, 3, 1, Color.lerp(base, grainDark, 0.25)!);
      }
    }

    // Soft top highlight & deep bottom bevel
    fill(x, y, w, 1, Color.lerp(base, pal.woodHighlight, warmOak ? 0.55 : 0.30)!);
    fill(x, y + h - 1, w, 1, Color.lerp(base, grainDark, 0.7)!);
    fill(x, y, 1, h, Color.lerp(base, grainDark, 0.35)!);
    fill(x + w - 1, y, 1, h, Color.lerp(base, grainDark, 0.45)!);
  }

  /// Handcrafted textured interior (subtle tapestry/vellum micro-weave +
  /// recessed inner shadow so the inside harmonizes with the ornate frame).
  void drawIndigoInterior(
    int x,
    int y,
    int w,
    int h,
    RpgCraftPalette pal, {
    Color? overrideBg,
  }) {
    if (w <= 0 || h <= 0) return;
    final base = overrideBg ?? pal.cardIndigo;
    final edgeShadow = overrideBg != null
        ? Color.lerp(overrideBg, Colors.black, 0.14)!
        : pal.cardIndigoDeep;
    final weave = overrideBg != null
        ? Color.lerp(overrideBg, Colors.white, 0.04)!
        : pal.cardWeave;

    fill(x, y, w, h, base);

    // Subtle medieval tapestry / vellum micro-weave batched into 1 single Path!
    final weavePath = Path();
    for (int gy = y + 3; gy < y + h - 3; gy += 6) {
      final ty0 = gy * px;
      final ty1 = (gy + 1) * px;
      final ty2 = (gy + 2) * px;
      for (int gx = x + 3; gx < x + w - 3; gx += 6) {
        weavePath.addRect(Rect.fromLTWH((gx + 2) * px, ty0, px, px));
        weavePath.addRect(Rect.fromLTWH((gx + 1) * px, ty1, px, px));
        weavePath.addRect(Rect.fromLTWH((gx + 3) * px, ty1, px, px));
        weavePath.addRect(Rect.fromLTWH((gx + 2) * px, ty2, px, px));
      }
    }
    _drawPath(weavePath, weave);

    // Crisp recessed inner shadow along all 4 sides (frame visibly rests over surface)
    fill(x, y, w, 2, edgeShadow);
    fill(x, y + h - 2, w, 2, edgeShadow);
    fill(x, y, 2, h, edgeShadow);
    fill(x + w - 2, y, 2, h, edgeShadow);
  }

  /// Crimson velvet diamond-damask interior for the Boss Ambush dialog
  /// — batched into 2 Paths for instant rendering.
  void drawDamaskCrimson(int x, int y, int w, int h, RpgCraftPalette pal) {
    if (w <= 0 || h <= 0) return;
    fill(x, y, w, h, pal.crimsonMid);
    final lightPath = Path();
    final darkPath = Path();
    for (int gy = y + 2; gy < y + h - 2; gy += 6) {
      final ty0 = gy * px;
      final ty1 = (gy + 1) * px;
      final ty2 = (gy + 2) * px;
      final ty3 = (gy + 3) * px;
      for (int gx = x + 2; gx < x + w - 2; gx += 6) {
        lightPath.addRect(Rect.fromLTWH((gx + 2) * px, ty0, px, px));
        lightPath.addRect(Rect.fromLTWH((gx + 1) * px, ty1, px, px));
        lightPath.addRect(Rect.fromLTWH((gx + 3) * px, ty1, px, px));
        darkPath.addRect(Rect.fromLTWH((gx + 2) * px, ty2, px, px));
        lightPath.addRect(Rect.fromLTWH((gx + 2) * px, ty3, px, px));
      }
    }
    _drawPath(lightPath, pal.crimsonLight);
    _drawPath(darkPath, pal.crimsonDark);
    // Deep velvet inner vignette
    fill(x, y, w, 2, pal.crimsonDark);
    fill(x, y + h - 2, w, 2, pal.crimsonDark);
    fill(x, y, 2, h, pal.crimsonDark);
    fill(x + w - 2, y, 2, h, pal.crimsonDark);
  }

  /// Weathered dungeon stone block masonry with organic pixel moss tufts.
  void drawMossyStone(
    int x,
    int y,
    int w,
    int h,
    RpgCraftPalette pal, {
    bool withMoss = true,
  }) {
    if (w <= 0 || h <= 0) return;
    // Outer ink outline
    fill(x, y, w, h, pal.stoneOutline);
    if (w <= 4 || h <= 4) return;

    // Stone body
    fill(x + 1, y + 1, w - 2, h - 2, pal.stoneMid);
    // Chiseled top & left highlight
    fill(x + 1, y + 1, w - 2, 1, pal.stoneHighlight);
    fill(x + 1, y + 2, w - 2, 1, pal.stoneLight);
    fill(x + 1, y + 1, 1, h - 2, pal.stoneLight);
    // Chiseled bottom & right shadow
    fill(x + 1, y + h - 2, w - 2, 1, pal.stoneDark);
    fill(x + w - 2, y + 1, 1, h - 2, pal.stoneDark);

    // Subtle staggered stone mortar joints
    final midY = y + h ~/ 2;
    fill(x + 2, midY, w - 4, 1, pal.stoneDark);
    fill(x + 2, midY + 1, w - 4, 1, Color.lerp(pal.stoneMid, pal.stoneLight, 0.35)!);
    for (int sx = x + 12; sx < x + w - 8; sx += 18) {
      fill(sx, y + 2, 1, midY - y - 2, pal.stoneDark);
      fill(sx + 1, y + 2, 1, midY - y - 2, pal.stoneLight);
    }
    for (int sx = x + 21; sx < x + w - 8; sx += 18) {
      fill(sx, midY + 1, 1, y + h - midY - 3, pal.stoneDark);
      fill(sx + 1, midY + 1, 1, y + h - midY - 3, pal.stoneLight);
    }

    if (!withMoss) return;

    // Lush pixel moss tufts clinging to top-left, top-right & bottom-right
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
          dot(mx + ix, my + iy, c);
        }
      }
    }

    mossCluster(x + 1, y, math.min(7, w ~/ 4), 3);
    if (w > 24) {
      mossCluster(x + w - 10, y, 9, 4);
      mossCluster(x + w - 5, y + 3, 4, math.min(8, h - 5));
      mossCluster(x + w - 9, y + h - 4, 8, 3);
    }
    mossCluster(x + 1, y + h - 3, math.min(6, w ~/ 5), 2);
  }

  /// Top-center carved gold shield emblem for the Priority Quest header.
  void drawShieldEmblem(int centerX, int topY, RpgCraftPalette pal) {
    final x = centerX - 4;
    final y = topY;
    // Shield silhouette
    fill(x, y, 9, 6, pal.outline);
    fill(x + 1, y + 6, 7, 2, pal.outline);
    fill(x + 2, y + 8, 5, 1, pal.outline);
    fill(x + 3, y + 9, 3, 1, pal.outline);

    // Gold shield plate
    fill(x + 1, y + 1, 7, 5, pal.goldMid);
    fill(x + 2, y + 6, 5, 2, pal.goldDark);
    fill(x + 3, y + 8, 3, 1, pal.goldShadow);
    // Top rim shine
    fill(x + 1, y + 1, 7, 1, pal.goldBright);
    // Tiny cross emblem inside shield
    fill(x + 4, y + 2, 1, 5, pal.goldGlow);
    fill(x + 2, y + 4, 5, 1, pal.goldGlow);
  }

  /// Subtle pixel-art leaf flourish vertically centered at [midY] for section
  /// dividers (`QUESTS`, `DATA & PROFILE`, `APP AUDIO`).
  void drawLeafFlourish(
    int x,
    int midY,
    bool pointingLeft,
    RpgCraftPalette pal,
  ) {
    final dir = pointingLeft ? -1 : 1;
    // Centered horizontal gold stem aligned cleanly with the divider line
    dot(x, midY, pal.goldBright);
    dot(x + dir * 1, midY, pal.goldMid);
    dot(x + dir * 2, midY, pal.goldBright);
    dot(x + dir * 3, midY, pal.goldMid);
    dot(x + dir * 4, midY, pal.goldDark);
    dot(x + dir * 5, midY, pal.goldShadow);
    // Balanced moss-ivy leaves sprouting symmetrically above & below the stem
    dot(x + dir * 2, midY - 1, pal.vineMid);
    dot(x + dir * 3, midY - 2, pal.vineBright);
    dot(x + dir * 4, midY - 1, pal.vineMid);
    dot(x + dir * 5, midY - 2, pal.vineBright);
    dot(x + dir * 6, midY - 1, pal.vineDark);
    dot(x + dir * 2, midY + 1, pal.vineDark);
    dot(x + dir * 3, midY + 2, pal.vineMid);
    dot(x + dir * 4, midY + 1, pal.vineMid);
    dot(x + dir * 5, midY + 2, pal.vineDark);
    dot(x + dir * 6, midY + 1, pal.vineMid);
  }

  /// Lush curving gold-and-woody vine branch wrapping around signboard ends.
  void drawSignboardScrollBranch(
    int anchorX,
    int midY,
    bool pointingLeft,
    RpgCraftPalette pal,
  ) {
    final d = pointingLeft ? -1 : 1;
    // Curved woody vine branch extending outward & curling up/down
    final branch = <(int, int)>[
      (0, 0),
      (1, 0),
      (2, -1),
      (3, -1),
      (4, -2),
      (5, -2),
      (6, -1),
      (7, -2),
      (8, -3),
      (9, -3),
      (2, 1),
      (3, 2),
      (4, 2),
      (5, 3),
      (6, 3),
      (7, 2),
      (8, 3),
    ];
    for (final pt in branch) {
      final gx = anchorX + d * pt.$1;
      final gy = midY + pt.$2;
      dot(gx, gy + 1, pal.outline);
      dot(gx, gy, pt.$1 < 5 ? pal.goldMid : pal.woodWarm);
    }
    // Gold scroll spiral curling into the signboard face
    dot(anchorX - d * 1, midY - 2, pal.goldBright);
    dot(anchorX - d * 2, midY - 2, pal.goldMid);
    dot(anchorX - d * 2, midY - 1, pal.goldDark);
    dot(anchorX - d * 1, midY + 2, pal.goldBright);
    dot(anchorX - d * 2, midY + 2, pal.goldMid);
    dot(anchorX - d * 2, midY + 1, pal.goldDark);

    // Lush 2-tone moss-green leaf clusters along the upper & lower vine branch
    void leafCluster(int lx, int ly) {
      final gx = anchorX + d * lx;
      final gy = midY + ly;
      dot(gx, gy, pal.vineBright);
      dot(gx + d, gy, pal.vineMid);
      dot(gx, gy + 1, pal.vineMid);
      dot(gx + d, gy + 1, pal.vineDark);
    }

    leafCluster(3, -3);
    leafCluster(6, -4);
    leafCluster(9, -5);
    leafCluster(10, -2);
    leafCluster(4, 3);
    leafCluster(7, 4);
    leafCluster(9, 2);
  }

  /// Crisp fuller golden crown emblem seated into the top of `MAIN QUESTS` signboard.
  void drawCrownEmblem(int centerX, int topY, RpgCraftPalette pal) {
    final x = centerX - 7;
    final y = topY;
    // Crown dark silhouette
    fill(x + 1, y + 6, 13, 3, pal.outline);
    fill(x + 1, y + 2, 3, 5, pal.outline);
    fill(x + 5, y + 1, 5, 6, pal.outline);
    fill(x + 11, y + 2, 3, 5, pal.outline);

    // Crown golden band + 3 tall royal peaks
    fill(x + 2, y + 5, 11, 3, pal.goldMid);
    fill(x + 2, y + 7, 11, 1, pal.goldShadow);
    fill(x + 2, y + 5, 11, 1, pal.goldBright);
    // Left, center, right peaks
    fill(x + 2, y + 3, 2, 3, pal.goldMid);
    dot(x + 2, y + 2, pal.goldGlow);
    fill(x + 6, y + 2, 3, 4, pal.goldBright);
    dot(x + 7, y + 1, pal.goldGlow);
    fill(x + 11, y + 3, 2, 3, pal.goldMid);
    dot(x + 12, y + 2, pal.goldGlow);

    // Center jewel + side studs on crown band
    dot(x + 7, y + 6, pal.gemBright);
    dot(x + 4, y + 6, pal.goldGlow);
    dot(x + 10, y + 6, pal.goldGlow);

    // Flanking tiny golden sparkle stars
    dot(x - 2, y + 3, pal.goldGlow);
    dot(x + 16, y + 3, pal.goldGlow);
    dot(x - 4, y + 5, pal.goldBright);
    dot(x + 18, y + 5, pal.goldBright);
  }
}
