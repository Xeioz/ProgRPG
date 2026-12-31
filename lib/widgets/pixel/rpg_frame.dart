import 'package:flutter/material.dart';
import '../../models/realm_theme.dart';
import '../../theme/pixel_theme.dart';
import 'sprite_atlas.dart';
export 'rpg_border.dart';
export 'sprite_atlas.dart' show PixelSprites;

/// Visual 16-bit pixel-art 9-slice texture styles (ALL pre-scaled to 1:1 logical
/// phone pixels so `scale: 1.0` renders identically at 1x, 2x, 2.75x & 3x DPR).
enum RpgFrameStyle {
  /// Braided rope + antique-gold filigree + 4 sapphire corner gems (Core / Stats / Menu).
  panel,

  /// Gold scrollwork + wrapping green vines + 4 sapphire corner gems (Daily Quests / Potions).
  panelDaily,

  /// Rolled antique-gold & sapphire-tipped royal parchment scroll (Main Quests).
  panelMainScroll,

  /// Stitched tan parchment tacked on carved wood with nail & leaf (Side Quests).
  panelSide,

  /// Carved mahogany wood panel with braided rope, gold/vine corners & sapphire gems (Menu Profile / Timer).
  panelWoodRope,

  /// Deep crimson-burgundy ambush dialogue box with wood/gold trim, vines & 4 sapphire gems.
  ambushCrimson,

  /// Carved mahogany Top AppBar with braided rope & sapphire corner clasps.
  woodTopBar,

  /// Carved wood header banner with rope, gold flourishes, vines & 4 sapphire gems (Calendar / Timer / Menu).
  headerWoodVine,

  /// Carved mahogany Bottom Dock with braided rope & chunky gold riveted corners.
  woodNavBar,

  /// Carved mahogany horizontal banner with rope & gold clasps (Reminders / Completed / Saved activities).
  woodBanner,

  /// Alias for [woodBanner] (backwards compatibility).
  woodBar,

  /// Carved oak beveled button plaque ("Player stats" / standard action buttons).
  woodButton,

  /// Dark mahogany recessed sub-box with ornate gold filigree corner triangles ("Next action:").
  woodInset,

  /// Weathered mossy dungeon-stone bar (Home Weekly Boss strip).
  stone,

  /// Warm 16-bit parchment scroll speech bubble with corner vines (Timer Boss taunt).
  parchmentSpeech,
}

class _NineSliceSpec {
  final String asset;
  final double width;
  final double height;
  final double left;
  final double top;
  final double right;
  final double bottom;
  final bool hollowCenter;
  final EdgeInsets bgInset;

  const _NineSliceSpec({
    required this.asset,
    required this.width,
    required this.height,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    this.hollowCenter = false,
    this.bgInset = const EdgeInsets.all(5),
  });
}

/// Every asset below is stored at EXACT 1:1 logical phone pixels (`scale: 1.0`),
/// eliminating Flutter high-DPI `centerSlice` bloat across Android 2x–3.5x screens.
const Map<RpgFrameStyle, _NineSliceSpec> _kFrameSpecs = {
  RpgFrameStyle.panel: _NineSliceSpec(
    asset: 'assets/ui/panel_rope_gold.png',
    width: 84,
    height: 84,
    left: 26,
    top: 26,
    right: 26,
    bottom: 26,
    hollowCenter: true,
    bgInset: EdgeInsets.all(6),
  ),
  RpgFrameStyle.panelDaily: _NineSliceSpec(
    asset: 'assets/ui/panel_daily_vine.png',
    width: 94,
    height: 94,
    left: 32,
    top: 32,
    right: 32,
    bottom: 32,
    hollowCenter: true,
    bgInset: EdgeInsets.all(6),
  ),
  RpgFrameStyle.panelMainScroll: _NineSliceSpec(
    asset: 'assets/ui/panel_scroll_main.png',
    width: 150,
    height: 96,
    left: 26,
    top: 22,
    right: 26,
    bottom: 22,
    hollowCenter: true,
    bgInset: EdgeInsets.fromLTRB(12, 12, 12, 12),
  ),
  RpgFrameStyle.panelSide: _NineSliceSpec(
    asset: 'assets/ui/panel_side_parchment.png',
    width: 176,
    height: 86,
    left: 24,
    top: 22,
    right: 24,
    bottom: 18,
  ),
  RpgFrameStyle.panelWoodRope: _NineSliceSpec(
    asset: 'assets/ui/panel_wood_rope.png',
    width: 150,
    height: 102,
    left: 32,
    top: 32,
    right: 32,
    bottom: 32,
  ),
  RpgFrameStyle.ambushCrimson: _NineSliceSpec(
    asset: 'assets/ui/panel_ambush_crimson.png',
    width: 218,
    height: 116,
    left: 34,
    top: 26,
    right: 34,
    bottom: 26,
  ),
  RpgFrameStyle.woodTopBar: _NineSliceSpec(
    asset: 'assets/ui/wood_topbar.png',
    width: 204,
    height: 58,
    left: 20,
    top: 14,
    right: 20,
    bottom: 14,
  ),
  RpgFrameStyle.headerWoodVine: _NineSliceSpec(
    asset: 'assets/ui/header_wood_vine.png',
    width: 232,
    height: 54,
    left: 62,
    top: 12,
    right: 62,
    bottom: 12,
  ),
  RpgFrameStyle.woodNavBar: _NineSliceSpec(
    asset: 'assets/ui/wood_navbar.png',
    width: 232,
    height: 68,
    left: 22,
    top: 14,
    right: 22,
    bottom: 14,
  ),
  RpgFrameStyle.woodBanner: _NineSliceSpec(
    asset: 'assets/ui/wood_banner.png',
    width: 218,
    height: 42,
    left: 26,
    top: 10,
    right: 26,
    bottom: 10,
  ),
  RpgFrameStyle.woodBar: _NineSliceSpec(
    asset: 'assets/ui/wood_banner.png',
    width: 218,
    height: 42,
    left: 26,
    top: 10,
    right: 26,
    bottom: 10,
  ),
  RpgFrameStyle.woodButton: _NineSliceSpec(
    asset: 'assets/ui/wood_button.png',
    width: 192,
    height: 44,
    left: 24,
    top: 12,
    right: 24,
    bottom: 12,
  ),
  RpgFrameStyle.woodInset: _NineSliceSpec(
    asset: 'assets/ui/wood_inset.png',
    width: 180,
    height: 52,
    left: 20,
    top: 14,
    right: 20,
    bottom: 14,
  ),
  RpgFrameStyle.stone: _NineSliceSpec(
    asset: 'assets/ui/stone_boss_bar.png',
    width: 192,
    height: 56,
    left: 14,
    top: 12,
    right: 26,
    bottom: 12,
  ),
  RpgFrameStyle.parchmentSpeech: _NineSliceSpec(
    asset: 'assets/ui/speech_parchment.png',
    width: 176,
    height: 76,
    left: 22,
    top: 16,
    right: 22,
    bottom: 16,
  ),
};

/// Crash-proof, DPR-invariant 1:1 9-slice 16-bit pixel-art image renderer.
/// Always uses `scale: 1.0` on 1:1 logical-pixel PNG assets so corners and rims
/// never bloat or distort on high-DPI phones.
class RpgNineSlice extends StatelessWidget {
  final String asset;
  final double imgWidth;
  final double imgHeight;
  final double left;
  final double top;
  final double right;
  final double bottom;
  final Color? color;
  final BlendMode? colorBlendMode;

  const RpgNineSlice({
    super.key,
    required this.asset,
    required this.imgWidth,
    required this.imgHeight,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    this.color,
    this.colorBlendMode,
  });

  @override
  Widget build(BuildContext context) {
    final minW = left + right;
    final minH = top + bottom;
    return LayoutBuilder(
      builder: (_, constraints) {
        final canSlice = constraints.maxWidth.isFinite &&
            constraints.maxHeight.isFinite &&
            constraints.maxWidth >= minW + 2 &&
            constraints.maxHeight >= minH + 2;
        if (canSlice) {
          return Image.asset(
            asset,
            scale: 1.0,
            centerSlice: Rect.fromLTRB(
              left,
              top,
              imgWidth - right,
              imgHeight - bottom,
            ),
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
            gaplessPlayback: true,
            color: color,
            colorBlendMode: colorBlendMode,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          );
        }
        return Image.asset(
          asset,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.none,
          gaplessPlayback: true,
          color: color,
          colorBlendMode: colorBlendMode,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        );
      },
    );
  }
}

/// Authentic 16-bit carved wood, rope, vine, stone & gemstone RPG frame
/// backed by real 1:1 logical-pixel 9-slice textures.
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
    this.padding = const EdgeInsets.all(14),
    this.ornate = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final spec = _kFrameSpecs[style] ?? _kFrameSpecs[RpgFrameStyle.panel]!;
    final nineSlice = RpgNineSlice(
      asset: spec.asset,
      imgWidth: spec.width,
      imgHeight: spec.height,
      left: spec.left,
      top: spec.top,
      right: spec.right,
      bottom: spec.bottom,
    );

    if (spec.hollowCenter) {
      final resolvedBg = background ?? palette.bgCard;
      return RepaintBoundary(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: Padding(
                padding: spec.bgInset,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: resolvedBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: Padding(padding: padding, child: child),
            ),
            Positioned.fill(
              child: IgnorePointer(child: nineSlice),
            ),
          ],
        ),
      );
    }

    // Opaque carved wood / parchment / crimson / stone textures sit behind content.
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(child: nineSlice),
          ),
          Material(
            color: Colors.transparent,
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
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
