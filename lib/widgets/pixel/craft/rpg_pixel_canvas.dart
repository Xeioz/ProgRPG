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

  /// Draws a seamlessly repeating horizontal braided rope (3px tall in grid units)
  /// with warm 6-unit intertwined diagonal twists (not mechanical dots).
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
    for (int x = startX; x < endX; x++) {
      final p = (x - startX) % 6;
      if (p == 0) {
        dot(x, y, pal.goldShadow);
        dot(x, y + 1, pal.goldDark);
        dot(x, y + 2, pal.goldMid);
      } else if (p == 1) {
        dot(x, y, pal.goldDark);
        dot(x, y + 1, pal.goldMid);
        dot(x, y + 2, pal.goldBright);
      } else if (p == 2) {
        dot(x, y, pal.goldMid);
        dot(x, y + 1, pal.goldBright);
        dot(x, y + 2, pal.goldMid);
      } else if (p == 3) {
        dot(x, y, pal.goldBright);
        dot(x, y + 1, pal.goldMid);
        dot(x, y + 2, pal.goldDark);
      } else if (p == 4) {
        dot(x, y, pal.goldMid);
        dot(x, y + 1, pal.goldDark);
        dot(x, y + 2, pal.goldShadow);
      } else {
        dot(x, y, pal.goldShadow);
        dot(x, y + 1, pal.goldShadow);
        dot(x, y + 2, pal.goldDark);
      }
    }
  }

  /// Draws a seamlessly repeating vertical braided rope (3px wide in grid units).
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
    for (int y = startY; y < endY; y++) {
      final p = (y - startY) % 6;
      if (p == 0) {
        dot(x, y, pal.goldShadow);
        dot(x + 1, y, pal.goldDark);
        dot(x + 2, y, pal.goldMid);
      } else if (p == 1) {
        dot(x, y, pal.goldDark);
        dot(x + 1, y, pal.goldMid);
        dot(x + 2, y, pal.goldBright);
      } else if (p == 2) {
        dot(x, y, pal.goldMid);
        dot(x + 1, y, pal.goldBright);
        dot(x + 2, y, pal.goldMid);
      } else if (p == 3) {
        dot(x, y, pal.goldBright);
        dot(x + 1, y, pal.goldMid);
        dot(x + 2, y, pal.goldDark);
      } else if (p == 4) {
        dot(x, y, pal.goldMid);
        dot(x + 1, y, pal.goldDark);
        dot(x + 2, y, pal.goldShadow);
      } else {
        dot(x, y, pal.goldShadow);
        dot(x + 1, y, pal.goldShadow);
        dot(x + 2, y, pal.goldDark);
      }
    }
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

  /// Organic pixel emerald vines & leaves hugging a card corner (1:1 crisp scale).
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
      (11, 2),
      (12, 3),
      (13, 2),
      (14, 2),
      (2, 6),
      (2, 7),
      (1, 8),
      (1, 9),
      (2, 10),
      (2, 11),
      (3, 12),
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
    leaf(11, 3);
    leaf(14, 1);
    leaf(0, 8);
    leaf(3, 10);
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

    // Subtle medieval tapestry / vellum micro-weave (matching Image 3's craft feel
    // at a calm, whisper-soft contrast so text stays crystal clear!)
    for (int gy = y + 3; gy < y + h - 3; gy += 6) {
      for (int gx = x + 3; gx < x + w - 3; gx += 6) {
        dot(gx + 2, gy, weave);
        dot(gx + 1, gy + 1, weave);
        dot(gx + 3, gy + 1, weave);
        dot(gx + 2, gy + 2, weave);
      }
    }

    // Crisp recessed inner shadow along all 4 sides (frame visibly rests over surface)
    fill(x, y, w, 2, edgeShadow);
    fill(x, y + h - 2, w, 2, edgeShadow);
    fill(x, y, 2, h, edgeShadow);
    fill(x + w - 2, y, 2, h, edgeShadow);
  }

  /// Crimson velvet diamond-damask interior for the Boss Ambush dialog.
  void drawDamaskCrimson(int x, int y, int w, int h, RpgCraftPalette pal) {
    if (w <= 0 || h <= 0) return;
    fill(x, y, w, h, pal.crimsonMid);
    // Tiled diamond-damask pattern (every 6x6 grid units)
    for (int gy = y + 2; gy < y + h - 2; gy += 6) {
      for (int gx = x + 2; gx < x + w - 2; gx += 6) {
        dot(gx + 2, gy, pal.crimsonLight);
        dot(gx + 1, gy + 1, pal.crimsonLight);
        dot(gx + 3, gy + 1, pal.crimsonLight);
        dot(gx + 2, gy + 2, pal.crimsonDark);
        dot(gx + 2, gy + 3, pal.crimsonLight);
      }
    }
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

  /// Subtle pixel-art leaf flourish for section dividers (`QUESTS`, `DATA & PROFILE`).
  void drawLeafFlourish(
    int x,
    int y,
    bool pointingLeft,
    RpgCraftPalette pal,
  ) {
    final dir = pointingLeft ? -1 : 1;
    // Gold curl stem
    dot(x, y + 2, pal.goldMid);
    dot(x + dir * 1, y + 2, pal.goldBright);
    dot(x + dir * 2, y + 1, pal.goldMid);
    dot(x + dir * 3, y + 1, pal.goldBright);
    dot(x + dir * 4, y + 2, pal.goldDark);
    // Emerald leaves
    dot(x + dir * 2, y, pal.vineBright);
    dot(x + dir * 3, y, pal.vineMid);
    dot(x + dir * 4, y + 1, pal.vineDark);
    dot(x + dir * 5, y, pal.vineBright);
    dot(x + dir * 6, y + 1, pal.vineMid);
    dot(x + dir * 3, y + 3, pal.vineDark);
    dot(x + dir * 4, y + 3, pal.vineMid);
  }

  /// Crisp golden crown emblem for `MAJOR QUEST`.
  void drawCrownEmblem(int centerX, int topY, RpgCraftPalette pal) {
    final x = centerX - 5;
    final y = topY;
    // Crown base + 3 peaks
    fill(x + 1, y + 5, 9, 2, pal.outline);
    fill(x + 2, y + 4, 7, 2, pal.goldMid);
    fill(x + 2, y + 5, 7, 1, pal.goldShadow);
    // Left, center, right peaks
    fill(x + 1, y + 2, 2, 3, pal.goldMid);
    dot(x + 1, y + 1, pal.goldGlow);
    fill(x + 4, y + 1, 3, 4, pal.goldBright);
    dot(x + 5, y, pal.goldGlow);
    fill(x + 8, y + 2, 2, 3, pal.goldMid);
    dot(x + 9, y + 1, pal.goldGlow);
    // Center ruby/sapphire gem on crown band
    dot(x + 5, y + 4, pal.gemBright);
  }
}
