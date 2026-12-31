import 'package:flutter/material.dart';
import '../../../services/app_sounds.dart';
import '../../../theme/pixel_theme.dart';
import '../rpg_frame.dart';
import 'rpg_craft_buttons.dart';
import 'rpg_craft_palette.dart';
import 'rpg_pixel_canvas.dart';

/// Handcrafted Home Top App Bar matching the Home reference:
/// - Left indigo filigree wing with sapphire corners (Reminders Bell)
/// - Center carved mahogany plaque with braided rope, `+` oak button,
///   golden `ProgRPG` brand title, and Chest oak button
/// - Right indigo filigree wing with sapphire corners (Hero Profile)
class RpgHomeTopBar extends StatelessWidget {
  final Widget bellAction;
  final Widget createIcon;
  final VoidCallback? onCreate;
  final Key? createKey;
  final Widget rewardsIcon;
  final VoidCallback onRewards;
  final Widget profileAction;
  final bool compactStack;

  const RpgHomeTopBar({
    super.key,
    required this.bellAction,
    required this.createIcon,
    required this.onCreate,
    this.createKey,
    required this.rewardsIcon,
    required this.onRewards,
    required this.profileAction,
    this.compactStack = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    final brand = Text(
      'ProgRPG',
      key: const ValueKey('app-brand'),
      textAlign: TextAlign.center,
      style: PixelFonts.title(
        size: 18,
        color: pal.isLight ? pal.woodTextPrimary : pal.goldGlow,
      ).copyWith(
        letterSpacing: 1.3,
        fontWeight: FontWeight.w800,
        shadows: [
          Shadow(color: pal.woodTextShadow, offset: const Offset(0, 2)),
        ],
      ),
    );

    if (compactStack) {
      return CustomPaint(
        painter: _WoodPlaquePainter(pal, braided: true, sapphireCorners: true),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FittedBox(fit: BoxFit.scaleDown, child: brand),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  bellAction,
                  RpgSquareSlotButton(
                    key: createKey,
                    tooltip: 'Create quest',
                    onPressed: onCreate,
                    icon: createIcon,
                    size: 36,
                  ),
                  RpgSquareSlotButton(
                    tooltip: 'Avatar rewards',
                    onPressed: onRewards,
                    icon: rewardsIcon,
                    size: 36,
                  ),
                  profileAction,
                ],
              ),
            ],
          ),
        ),
      );
    }

    return CustomPaint(
      painter: _HomeTopBarCompositePainter(pal),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: [
            // Left recessed alcove (Bell)
            SizedBox(
              width: 50,
              child: Center(child: bellAction),
            ),
            const SizedBox(width: 10),
            // Center carved wood plaque (`+`  ProgRPG  Chest)
            Expanded(
              child: Row(
                children: [
                  const SizedBox(width: 6),
                  RpgSquareSlotButton(
                    key: createKey,
                    tooltip: 'Create quest',
                    onPressed: onCreate,
                    icon: createIcon,
                    size: 36,
                  ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: brand,
                        ),
                      ),
                    ),
                  ),
                  RpgSquareSlotButton(
                    tooltip: 'Avatar rewards',
                    onPressed: onRewards,
                    icon: rewardsIcon,
                    size: 36,
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Right recessed alcove (Hero Profile)
            SizedBox(
              width: 50,
              child: Center(child: profileAction),
            ),
          ],
        ),
      ),
    );
  }
}

/// Unified single-piece Top App Bar: continuous carved gold-filigree guild HUD
/// bar with recessed Bell/Hero alcoves on the outer wings, angled beveled gold
/// carpentry brackets locking the braided mahogany center plaque in place, and
/// crisp uncluttered corner sapphire clasps.
class _HomeTopBarCompositePainter extends CustomPainter {
  final RpgCraftPalette pal;
  const _HomeTopBarCompositePainter(this.pal);

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 64 || h < 20) return;

    final wingW = 28; // 56 logical px alcoves
    final centerLeft = wingW;
    final centerRight = w - wingW;
    final centerW = centerRight - centerLeft;

    // 1. Continuous outer HUD bar silhouette with stepped RPG corners
    pc.fill(2, 0, w - 4, h, pal.outline);
    pc.fill(1, 1, w - 2, h - 2, pal.outline);
    pc.fill(0, 2, w, h - 4, pal.outline);

    // 2. Left & right recessed alcove interiors (woven realm texture)
    pc.drawIndigoInterior(2, 2, wingW - 1, h - 4, pal);
    pc.drawIndigoInterior(centerRight - 1, 2, wingW - 1, h - 4, pal);

    // 3. Center carved wood plaque sitting proudly in the middle
    pc.drawWoodPlank(centerLeft, 2, centerW, h - 4, pal);

    // 4. Continuous gold outer rails across wings + braided rope on wood center
    pc.fill(6, 1, wingW - 6, 1, pal.goldBright);
    pc.fill(6, 2, wingW - 6, 1, pal.goldMid);
    pc.fill(6, 3, wingW - 6, 1, pal.goldShadow);
    pc.fill(6, h - 4, wingW - 6, 1, pal.goldShadow);
    pc.fill(6, h - 3, wingW - 6, 1, pal.goldMid);
    pc.fill(6, h - 2, wingW - 6, 1, pal.goldDark);

    pc.fill(centerRight, 1, wingW - 6, 1, pal.goldBright);
    pc.fill(centerRight, 2, wingW - 6, 1, pal.goldMid);
    pc.fill(centerRight, 3, wingW - 6, 1, pal.goldShadow);
    pc.fill(centerRight, h - 4, wingW - 6, 1, pal.goldShadow);
    pc.fill(centerRight, h - 3, wingW - 6, 1, pal.goldMid);
    pc.fill(centerRight, h - 2, wingW - 6, 1, pal.goldDark);

    // Outer left & right vertical gold rims
    pc.fill(1, 6, 1, h - 12, pal.goldBright);
    pc.fill(2, 6, 1, h - 12, pal.goldMid);
    pc.fill(3, 6, 1, h - 12, pal.goldShadow);
    pc.fill(w - 4, 6, 1, h - 12, pal.goldShadow);
    pc.fill(w - 3, 6, 1, h - 12, pal.goldMid);
    pc.fill(w - 2, 6, 1, h - 12, pal.goldBright);

    // Woven braided gold rope across the center plaque top & bottom
    pc.drawTiledRopeH(centerLeft + 2, centerRight - 2, 1, pal);
    pc.drawTiledRopeH(centerLeft + 2, centerRight - 2, h - 4, pal);

    // 5. Angled gold carpentry brackets gracefully locking center wood to wings
    void paintJoinBracket(int sx, int inward) {
      // Recessed wood/brass vertical pillar (2px gold + 1px dark groove)
      pc.fill(sx - inward, 2, 1, h - 4, pal.outline);
      pc.fill(sx, 2, 1, h - 4, pal.goldBright);
      pc.fill(sx + inward, 2, 1, h - 4, pal.goldMid);
      pc.fill(sx + inward * 2, 4, 1, h - 8, pal.woodDeep);

      // Sloped triangular gold corner gussets pointing into the center wood
      for (int s = 0; s < 5; s++) {
        for (int t = 0; t < 5 - s; t++) {
          final gx = sx + inward * (1 + s);
          final gyTop = 3 + t;
          final gyBot = h - 4 - t;
          final col = (s + t == 4)
              ? pal.goldBright
              : (s == 0 || t == 0)
                  ? pal.goldMid
                  : pal.goldDark;
          pc.dot(gx, gyTop, col);
          pc.dot(gx, gyBot, col);
        }
      }

      // Small sapphire accent dot nestled at top & bottom seam corners
      pc.dot(sx + inward, 4, pal.gemBright);
      pc.dot(sx + inward, h - 5, pal.gemBright);
    }

    paintJoinBracket(centerLeft, 1);
    paintJoinBracket(centerRight - 1, -1);

    // 6. Clean, uncluttered outer corner clasps + tiny delicate leaf accents
    pc.drawCornerGem(0, 0, pal);
    pc.drawCornerGem(w - 7, 0, pal);
    pc.drawCornerGem(0, h - 7, pal);
    pc.drawCornerGem(w - 7, h - 7, pal);

    // Subtle tiny emerald leaves tucked gracefully beside the top outer clasps
    pc.dot(7, 1, pal.vineMid);
    pc.dot(8, 0, pal.vineBright);
    pc.dot(9, 1, pal.vineDark);
    pc.dot(w - 8, 1, pal.vineMid);
    pc.dot(w - 9, 0, pal.vineBright);
    pc.dot(w - 10, 1, pal.vineDark);
  }

  @override
  bool shouldRepaint(covariant _HomeTopBarCompositePainter old) =>
      old.pal != pal;
}

class _WoodPlaquePainter extends CustomPainter {
  final RpgCraftPalette pal;
  final bool braided;
  final bool sapphireCorners;
  const _WoodPlaquePainter(
    this.pal, {
    this.braided = true,
    this.sapphireCorners = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 20 || h < 14) return;
    pc.fill(0, 0, w, h, pal.outline);
    pc.drawWoodPlank(2, 2, w - 4, h - 4, pal);
    if (braided) {
      pc.drawTiledRopeH(6, w - 6, 1, pal);
      pc.drawTiledRopeH(6, w - 6, h - 4, pal);
    }
    // Left & right carved gold rails
    pc.fill(1, 6, 1, h - 12, pal.goldBright);
    pc.fill(2, 6, 1, h - 12, pal.goldDark);
    pc.fill(w - 3, 6, 1, h - 12, pal.goldDark);
    pc.fill(w - 2, 6, 1, h - 12, pal.goldBright);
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

  @override
  bool shouldRepaint(covariant _WoodPlaquePainter old) =>
      old.pal != pal ||
      old.braided != braided ||
      old.sapphireCorners != sapphireCorners;
}

class RpgDockItem {
  final int index;
  final String icon;
  final String label;
  const RpgDockItem({
    required this.index,
    required this.icon,
    required this.label,
  });
}

/// Handcrafted Carved-Wood Bottom Navigation Dock matching all 9 references:
/// Braided gold rope top/bottom rails, chunky riveted brass corners, and a
/// warm backlit glowing golden plaque around the active destination.
class RpgBottomDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<RpgDockItem> items;
  final Map<int, GlobalKey>? guideKeys;

  const RpgBottomDock({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.guideKeys,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final wide = MediaQuery.sizeOf(context).width >= 760;

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 460 : 380),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _WoodPlaquePainter(
              pal,
              braided: true,
              sapphireCorners: false,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (large) ...[
                    Text(
                      items
                          .firstWhere((item) => item.index == currentIndex)
                          .label,
                      style: PixelFonts.label(color: pal.woodTextGold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                  ],
                  Row(
                    children: List.generate(items.length, (i) {
                      final item = items[i];
                      final active = item.index == currentIndex;
                      final displayLabel = item.label[0] +
                          item.label.substring(1).toLowerCase();
                      return Expanded(
                        child: KeyedSubtree(
                          key: guideKeys?[item.index],
                          child: Semantics(
                            button: true,
                            selected: active,
                            label: item.label,
                            child: Tooltip(
                              message: item.label,
                              child: AnimatedContainer(
                                duration: Duration(
                                  milliseconds:
                                      MediaQuery.disableAnimationsOf(context)
                                          ? 0
                                          : 140,
                                ),
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: active
                                    ? BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: pal.isLight
                                              ? [
                                                  pal.activeGoldTop,
                                                  pal.activeGoldMid,
                                                ]
                                              : [
                                                  pal.woodWarm,
                                                  pal.woodMid,
                                                ],
                                        ),
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: pal.isLight
                                              ? pal.outline
                                              : pal.activeGoldBorder,
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: pal.activeGoldGlow
                                                .withValues(alpha: pal.isLight ? 0.35 : 0.55),
                                            blurRadius: 10,
                                            spreadRadius: 0,
                                          ),
                                        ],
                                      )
                                    : null,
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    key: ValueKey(
                                        'nav-${item.label.toLowerCase()}'),
                                    borderRadius: BorderRadius.circular(5),
                                    onTap: () {
                                      AppSounds.click();
                                      onTap(item.index);
                                    },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                        minWidth: 48,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                          horizontal: 2,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            ExcludeSemantics(
                                              child: RpgIcon(
                                                item.icon,
                                                size: active ? 26 : 22,
                                              color: active
                                                  ? null
                                                  : pal.isLight
                                                      ? const Color(0xFF6B533A)
                                                      : const Color(0xFFB5ABA4),
                                            ),
                                          ),
                                          if (!large) ...[
                                            const SizedBox(height: 3),
                                            ExcludeSemantics(
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  displayLabel,
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontFamily: 'Monocraft',
                                                    fontFamilyFallback: const [
                                                      'AppSans',
                                                    ],
                                                    fontSize: 11.5,
                                                    height: 1.2,
                                                    fontWeight: active
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    color: active
                                                        ? pal.dockActiveText
                                                        : pal.woodTextMuted,
                                                    shadows: [
                                                      Shadow(
                                                        color:
                                                            pal.woodTextShadow,
                                                        offset:
                                                            const Offset(0, 1),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
