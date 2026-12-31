import 'package:flutter/material.dart';
import '../../models/realm_theme.dart';
import '../../theme/pixel_theme.dart';
import 'rpg_border.dart';
import 'sprite_atlas.dart';
export 'rpg_border.dart';
export 'sprite_atlas.dart' show PixelSprites;

/// Visual material & corner ornament style for RPG frames across ProgRPG.
enum RpgFrameStyle {
  /// Deep themed card with carved antique-brass trim, corner scrolls & corner gems.
  panel,

  /// Carved mahogany/oak woodgrain plank bar with ornate brass clasps & gems.
  woodBar,

  /// Weathered dungeon stone bar with moss/ember/rune corner accents (Boss bar).
  stone,
}

/// Resolution-independent ornate 16-bit carved wood, brass & gemstone RPG frame.
class RpgFrame extends StatelessWidget {
  final Widget child;
  final Color? trim;
  final Color? background;
  final Color? gemColor;
  final Color? bottomRailColor;
  final RpgFrameStyle style;
  final EdgeInsetsGeometry padding;
  final bool ornate;

  const RpgFrame({
    super.key,
    required this.child,
    this.trim,
    this.background,
    this.gemColor,
    this.bottomRailColor,
    this.style = RpgFrameStyle.panel,
    this.padding = const EdgeInsets.all(12),
    this.ornate = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final resolvedTrim = trim ??
        switch (style) {
          RpgFrameStyle.stone => const Color(0xFF7B8073),
          RpgFrameStyle.woodBar => palette.border,
          RpgFrameStyle.panel => ornate ? palette.border : palette.trimMuted,
        };
    final resolvedBg = background ??
        switch (style) {
          RpgFrameStyle.woodBar => palette.isLight
              ? const Color(0xFFD8BC90)
              : const Color(0xFF4F311E),
          RpgFrameStyle.stone => palette.isLight
              ? const Color(0xFFD1CFC4)
              : const Color(0xFF333633),
          RpgFrameStyle.panel => palette.bgCard,
        };
    final resolvedGem = gemColor ??
        (style == RpgFrameStyle.stone
            ? const Color(0xFF56A844)
            : palette.secondary);

    return RepaintBoundary(
      child: CustomPaint(
        painter: _FrameBackdropPainter(
          style: style,
          background: resolvedBg,
          outline: palette.frameOutline,
          isLight: palette.isLight,
        ),
        foregroundPainter: _FramePainter(
          trim: resolvedTrim,
          outline: palette.frameOutline,
          gem: resolvedGem,
          style: style,
          ornate: ornate,
          bottomRailColor: bottomRailColor,
        ),
        child: ClipPath(
          clipper: _FrameClipper(),
          child: Material(
            color: Colors.transparent,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class _FrameClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => rpgOutlinePath(Offset.zero & size, 8);
  @override
  bool shouldReclip(_FrameClipper old) => false;
}

/// Paints rich textured woodgrain or weathered stone backgrounds inside the frame.
class _FrameBackdropPainter extends CustomPainter {
  final RpgFrameStyle style;
  final Color background;
  final Color outline;
  final bool isLight;

  const _FrameBackdropPainter({
    required this.style,
    required this.background,
    required this.outline,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = rpgOutlinePath(rect.deflate(1.5), 8);
    final fill = Paint()
      ..color = background
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;
    canvas.drawPath(path, fill);

    canvas.save();
    canvas.clipPath(path);

    if (style == RpgFrameStyle.woodBar) {
      // Subtle 16-bit horizontal woodgrain plank lines & bevel shading
      final grainDark = Color.lerp(background, outline, isLight ? 0.14 : 0.28)!;
      final grainLight =
          Color.lerp(background, Colors.white, isLight ? 0.18 : 0.10)!;
      final p = Paint()..isAntiAlias = false;
      // Top inner wood sheen
      p.color = grainLight;
      canvas.drawRect(Rect.fromLTWH(8, 8, size.width - 16, 2), p);
      // Horizontal plank grain striations
      for (double y = 13; y < size.height - 9; y += 6) {
        p.color = (y.toInt() % 12 == 1) ? grainDark : grainLight.withValues(alpha: 0.45);
        canvas.drawRect(Rect.fromLTWH(8, y, size.width - 16, 1.5), p);
      }
      // Subtle wood notch shadow near bottom
      p.color = grainDark;
      canvas.drawRect(
        Rect.fromLTWH(8, size.height - 10, size.width - 16, 2.5),
        p,
      );
    } else if (style == RpgFrameStyle.stone) {
      // Carved dungeon stone blocks & subtle pixel cracks
      final dark = Color.lerp(background, outline, 0.30)!;
      final light = Color.lerp(background, Colors.white, 0.12)!;
      final p = Paint()..isAntiAlias = false;
      p.color = light;
      canvas.drawRect(Rect.fromLTWH(6, 6, size.width - 12, 2), p);
      p.color = dark;
      for (double x = 36; x < size.width - 20; x += 48) {
        canvas.drawRect(Rect.fromLTWH(x, 6, 2, size.height * 0.45), p);
        canvas.drawRect(
            Rect.fromLTWH(x + 22, size.height * 0.5, 2, size.height * 0.42), p);
      }
      canvas.drawRect(
        Rect.fromLTWH(6, size.height * 0.5, size.width - 12, 1.5),
        p..color = dark.withValues(alpha: 0.55),
      );
    } else {
      // Subtle top rim sheen inside dark/vellum RPG panels
      final sheen = Paint()
        ..color = Colors.white.withValues(alpha: isLight ? 0.22 : 0.04)
        ..isAntiAlias = false;
      canvas.drawRect(Rect.fromLTWH(8, 8, size.width - 16, 2), sheen);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FrameBackdropPainter old) =>
      old.style != style ||
      old.background != background ||
      old.outline != outline ||
      old.isLight != isLight;
}

class _FramePainter extends CustomPainter {
  final Color trim;
  final Color outline;
  final Color gem;
  final RpgFrameStyle style;
  final bool ornate;
  final Color? bottomRailColor;

  const _FramePainter({
    required this.trim,
    required this.outline,
    required this.gem,
    required this.style,
    required this.ornate,
    this.bottomRailColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final compact = size.width < 92 || size.height < 52;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..isAntiAlias = false;

    final darkTrim = Color.lerp(trim, outline, 0.48)!;
    final brightTrim = Color.lerp(trim, Colors.white, 0.34)!;

    // Multi-bevel carved pixel brass/stone border
    final layers = compact
        ? [
            (1.0, outline, 2.0),
            (3.0, darkTrim, 2.0),
            (4.5, trim, 1.5),
            (6.0, outline, 1.5),
          ]
        : [
            (1.0, outline, 2.5),
            (3.2, darkTrim, 3.0),
            (5.0, trim, 2.0),
            (6.5, brightTrim, 1.0),
            (8.0, outline, 1.5),
          ];

    for (final layer in layers) {
      canvas.drawPath(
        rpgOutlinePath(rect.deflate(layer.$1), compact ? 5 : 7),
        stroke
          ..color = layer.$2
          ..strokeWidth = layer.$3,
      );
    }

    final fill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    // Optional emerald/gold bottom rail (like Image 1's bottom NavBar rail!)
    if (bottomRailColor != null && size.width > 80) {
      fill.color = bottomRailColor!;
      canvas.drawRect(
        Rect.fromLTWH(16, size.height - 4.5, size.width - 32, 3),
        fill,
      );
    }

    if (compact) return;

    // Stone Boss Bar: pixel moss vines / ember clusters on corners
    if (style == RpgFrameStyle.stone) {
      void drawCornerClump(double cx, double cy, int dx, int dy) {
        final darkGem = Color.lerp(gem, outline, 0.42)!;
        final lightGem = Color.lerp(gem, Colors.white, 0.30)!;
        fill.color = darkGem;
        canvas.drawRect(Rect.fromLTWH(cx, cy, 10, 4), fill);
        canvas.drawRect(Rect.fromLTWH(cx + (dx > 0 ? 0 : 6), cy, 4, 10), fill);
        fill.color = gem;
        canvas.drawRect(Rect.fromLTWH(cx + 2, cy + 1, 6, 3), fill);
        canvas.drawRect(
            Rect.fromLTWH(cx + (dx > 0 ? 1 : 6), cy + 2, 3, 6), fill);
        fill.color = lightGem;
        canvas.drawRect(Rect.fromLTWH(cx + 3, cy + 1, 2, 2), fill);
      }

      drawCornerClump(2, 2, 1, 1);
      drawCornerClump(size.width - 12, 2, -1, 1);
      drawCornerClump(2, size.height - 12, 1, -1);
      drawCornerClump(size.width - 12, size.height - 12, -1, -1);
      return;
    }

    // Ornate carved brass corner brackets + sparkling inlaid diamond corner gems!
    final showGems = ornate || style == RpgFrameStyle.woodBar;
    final bracketLen = showGems ? 14.0 : 10.0;

    void drawBracket(double x, double y, bool right, bool bottom) {
      final bx = right ? x - bracketLen : x;
      final by = bottom ? y - bracketLen : y;
      // Outer dark brass backing
      fill.color = darkTrim;
      canvas.drawRect(
        Rect.fromLTWH(bx, bottom ? y - 5 : y, bracketLen, 5),
        fill,
      );
      canvas.drawRect(
        Rect.fromLTWH(right ? x - 5 : x, by, 5, bracketLen),
        fill,
      );
      // Bright brass corner highlight
      fill.color = brightTrim;
      canvas.drawRect(
        Rect.fromLTWH(bx + 1, bottom ? y - 4 : y + 1, bracketLen - 2, 2),
        fill,
      );
      canvas.drawRect(
        Rect.fromLTWH(right ? x - 4 : x + 1, by + 1, 2, bracketLen - 2),
        fill,
      );

      if (showGems) {
        // Faceted 7x7 pixel corner gem with dark bezel + bright glint!
        final gx = right ? x - 9 : x + 2;
        final gy = bottom ? y - 9 : y + 2;
        fill.color = outline;
        canvas.drawRect(Rect.fromLTWH(gx - 1, gy - 1, 8, 8), fill);
        fill.color = Color.lerp(gem, outline, 0.35)!;
        canvas.drawRect(Rect.fromLTWH(gx, gy, 6, 6), fill);
        fill.color = gem;
        canvas.drawRect(Rect.fromLTWH(gx + 1, gy + 1, 4, 4), fill);
        fill.color = Color.lerp(gem, Colors.white, 0.72)!;
        canvas.drawRect(Rect.fromLTWH(gx + 1, gy + 1, 2, 2), fill);
      } else {
        // Crisp antique brass corner rivet
        final rx = right ? x - 7 : x + 3;
        final ry = bottom ? y - 7 : y + 3;
        fill.color = trim;
        canvas.drawRect(Rect.fromLTWH(rx, ry, 4, 4), fill);
        fill.color = darkTrim;
        canvas.drawRect(Rect.fromLTWH(rx + 2, ry + 2, 2, 2), fill);
      }
    }

    drawBracket(2, 2, false, false);
    drawBracket(size.width - 2, 2, true, false);
    drawBracket(2, size.height - 2, false, true);
    drawBracket(size.width - 2, size.height - 2, true, true);
  }

  @override
  bool shouldRepaint(covariant _FramePainter old) =>
      old.trim != trim ||
      old.outline != outline ||
      old.gem != gem ||
      old.style != style ||
      old.ornate != ornate ||
      old.bottomRailColor != bottomRailColor;
}

class RpgIcon extends StatelessWidget {
  final String kind;
  final double size;
  final Color? color;
  const RpgIcon(this.kind, {super.key, this.size = 32, this.color});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox(
          width: size,
          height: size,
          child: PixelSprites.bounds.containsKey(PixelSprites.resolve(kind))
              ? SpriteArt(kind,
                  tint: color,
                  fallback: CustomPaint(painter: _Sprite(kind, color)))
              : CustomPaint(painter: _Sprite(kind, color))));
}

class _Sprite extends CustomPainter {
  final String kind;
  final Color? color;
  _Sprite(this.kind, this.color);
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 16, size.height / 16);
    final p = Paint()..isAntiAlias = false;
    void block(double x, double y, double w, double h, Color col) => c.drawRect(
        Rect.fromLTWH(x, y, w, h),
        p
          ..color = color == null || col == PixelColors.bgCanvas
              ? col
              : Color.lerp(col, color, .75)!);
    const gold = Color(0xffe8b85c),
        light = Color(0xfff1e3b5),
        blue = Color(0xff58add0);
    switch (kind) {
      case 'hero':
        block(4, 1, 8, 7, gold);
        block(5, 3, 2, 2, PixelColors.bgCanvas);
        block(9, 3, 2, 2, PixelColors.bgCanvas);
        block(6, 6, 4, 1, PixelColors.bgCanvas);
        block(3, 8, 10, 6, const Color(0xff668bc6));
        block(1, 9, 3, 4, gold);
        block(12, 9, 3, 4, gold);
        block(4, 14, 3, 2, const Color(0xff60507b));
        block(9, 14, 3, 2, const Color(0xff60507b));
      case 'folder':
        block(1, 4, 14, 11, const Color(0xff8b6637));
        block(2, 2, 6, 3, gold);
        block(2, 5, 12, 9, gold);
        block(2, 5, 12, 1, light);
      case 'book':
        block(2, 1, 12, 14, const Color(0xff3c7156));
        block(4, 2, 9, 11, const Color(0xff8bbe78));
        block(6, 5, 5, 1, light);
        block(6, 8, 5, 1, light);
        block(4, 13, 9, 1, light);
      case 'crystal':
        block(6, 1, 4, 2, light);
        block(4, 3, 8, 3, blue);
        block(3, 6, 10, 4, blue);
        block(5, 10, 6, 3, blue);
        block(7, 13, 2, 2, blue);
        block(5, 4, 2, 6, light);
      case 'timer':
        block(6, 0, 4, 2, gold);
        block(7, 2, 2, 2, gold);
        block(4, 4, 8, 1, light);
        block(2, 6, 2, 6, light);
        block(12, 6, 2, 6, light);
        block(4, 13, 8, 1, light);
        block(7, 6, 2, 4, gold);
        block(9, 9, 2, 2, gold);
      case 'stats':
        block(1, 10, 3, 5, const Color(0xffcc6871));
        block(6, 6, 3, 9, gold);
        block(11, 2, 3, 13, const Color(0xff679d6c));
      case 'calendar':
        block(2, 3, 12, 12, light);
        block(2, 3, 12, 4, const Color(0xffcc6871));
        block(4, 1, 2, 3, gold);
        block(10, 1, 2, 3, gold);
        block(5, 9, 2, 2, blue);
        block(9, 9, 2, 2, gold);
      case 'gear':
        block(6, 1, 4, 14, light);
        block(1, 6, 14, 4, light);
        block(3, 3, 10, 10, gold);
        block(6, 6, 4, 4, PixelColors.bgCanvas);
      case 'home':
        block(7, 1, 2, 2, gold);
        block(5, 3, 6, 2, gold);
        block(3, 5, 10, 2, gold);
        block(1, 7, 14, 2, gold);
        block(3, 9, 10, 6, light);
        block(7, 11, 3, 4, const Color(0xff8b6637));
      default:
        block(2, 2, 12, 12, gold);
    }
  }

  @override
  bool shouldRepaint(_Sprite old) => kind != old.kind || color != old.color;
}
