import 'package:flutter/material.dart';
import '../../../services/app_sounds.dart';
import '../../../theme/pixel_theme.dart';
import '../pixel_motion.dart';
import 'rpg_craft_palette.dart';
import 'rpg_pixel_canvas.dart';

enum RpgButtonStyle {
  /// Warm carved oak beveled plaque with golden text ("Player stats", "Today", "Show completed").
  carvedOak,

  /// Luminous glowing gold plaque ("Home" active, "FOCUS", "WEEK", "15/30/60 min").
  goldActive,

  /// Braided-rope + sapphire/realm corner-gem golden active plaque ("All", "Month").
  ropeGoldActive,

  /// Juicy 3D emerald action button ("STRIKE BACK", "Start linked timer", "START FOCUS", "RESUME").
  emerald3D,

  /// Forged 3D crimson-ruby danger button ("END SESSION", "End & save").
  crimson3D,

  /// Chiseled slate dungeon-stone button ("DODGE", secondary dismiss).
  chiseledStone,

  /// Dark indigo gold-trimmed chip ("Main", "Side", "Unscheduled").
  indigoChip,

  /// Dark carved wood inactive tab ("Time & Focus", "DAY", "MONTH", "BUSY", "OPEN").
  woodInactive,
}

/// Tactile 16-bit 3D pixel-beveled button that physically depresses 2px on press
/// and never stretches or blurs at any width or DPI.
class RpgCraftButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final RpgButtonStyle style;
  final Widget? icon;
  final bool isLoading;
  final bool compact;
  final double fontSize;
  final Color? textColor;

  const RpgCraftButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = RpgButtonStyle.carvedOak,
    this.icon,
    this.isLoading = false,
    this.compact = false,
    this.fontSize = 15,
    this.textColor,
  });

  @override
  State<RpgCraftButton> createState() => _RpgCraftButtonState();
}

class _RpgCraftButtonState extends State<RpgCraftButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    final enabled = !widget.isLoading && widget.onPressed != null;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final depressed = _pressed && enabled && !reduce;

    final fg = widget.textColor ??
        switch (widget.style) {
          RpgButtonStyle.carvedOak => pal.woodTextPrimary,
          RpgButtonStyle.goldActive ||
          RpgButtonStyle.ropeGoldActive =>
            pal.activeGoldInk,
          RpgButtonStyle.emerald3D => pal.ctaText,
          RpgButtonStyle.crimson3D => const Color(0xFFFFF4EE),
          RpgButtonStyle.chiseledStone => pal.stoneText,
          RpgButtonStyle.indigoChip =>
            pal.isLight ? pal.insetText : const Color(0xFFF3E6CA),
          RpgButtonStyle.woodInactive => pal.woodTextMuted,
        };

    final shadow = switch (widget.style) {
      RpgButtonStyle.goldActive ||
      RpgButtonStyle.ropeGoldActive =>
        const Color(0x44FFF4B8),
      RpgButtonStyle.emerald3D => pal.emeraldOutline,
      RpgButtonStyle.crimson3D => pal.crimsonDark,
      RpgButtonStyle.chiseledStone =>
        pal.isLight ? const Color(0x44FFFFFF) : const Color(0xFF141619),
      _ => pal.woodTextShadow,
    };

    final hasGoldGlow = widget.style == RpgButtonStyle.goldActive ||
        widget.style == RpgButtonStyle.ropeGoldActive;

    return RepaintBoundary(
      child: Listener(
      onPointerDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onPointerCancel:
          enabled ? (_) => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: Duration(milliseconds: reduce ? 0 : 80),
        transform: Matrix4.translationValues(0, depressed ? 2.0 : 0.0, 0),
        decoration: hasGoldGlow
            ? BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: pal.activeGoldGlow.withValues(alpha: 0.42),
                    blurRadius: 10,
                    spreadRadius: 0,
                  ),
                ],
              )
            : null,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.55,
          child: CustomPaint(
            isComplex: true,
            willChange: false,
            painter: _CraftButtonPainter(
              style: widget.style,
              pal: pal,
              pressed: depressed,
            ),
            child: ElevatedButton(
              onPressed: !enabled
                  ? null
                  : () {
                      AppSounds.click();
                      widget.onPressed!();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                foregroundColor: fg,
                disabledForegroundColor: fg,
                elevation: 0,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: Size(48, widget.compact ? 44 : 48),
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compact ? 12 : 16,
                  vertical: widget.compact ? 10 : 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              child: widget.isLoading
                  ? Semantics(
                      label: 'Saving',
                      liveRegion: true,
                      child: const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          IconTheme(
                            data: IconThemeData(color: fg, size: 18),
                            child: widget.icon!,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Monocraft',
                                fontFamilyFallback: const ['AppSans'],
                                fontSize: widget.fontSize,
                                fontWeight: FontWeight.w700,
                                color: fg,
                                shadows: [
                                  Shadow(
                                    color: shadow,
                                    offset: const Offset(0, 1.5),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _CraftButtonPainter extends CustomPainter {
  final RpgButtonStyle style;
  final RpgCraftPalette pal;
  final bool pressed;

  const _CraftButtonPainter({
    required this.style,
    required this.pal,
    required this.pressed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 8 || h < 8) return;

    switch (style) {
      case RpgButtonStyle.carvedOak:
        // Outer dark ink
        pc.fill(1, 0, w - 2, h, pal.outline);
        pc.fill(0, 1, w, h - 2, pal.outline);
        // Warm oak bevel body
        pc.drawWoodPlank(1, 1, w - 2, h - 2, pal, warmOak: true);
        // Crisp 3D top sheen & bottom lip
        pc.fill(2, 1, w - 4, 1, pal.goldBright);
        pc.fill(2, 2, w - 4, 1, pal.woodHighlight);
        final lip = pressed ? 1 : 2;
        pc.fill(2, h - 1 - lip, w - 4, lip, pal.woodDeep);
        // Inner recessed decorative notch frame (matching Home "Player stats")
        if (w > 18 && h > 11) {
          pc.fill(4, 4, w - 8, 1, pal.goldDark);
          pc.fill(4, h - 4 - lip, w - 8, 1, pal.goldHighlightOrMid());
          pc.fill(3, 5, 1, h - 9 - lip, pal.goldDark);
          pc.fill(w - 4, 5, 1, h - 9 - lip, pal.goldDark);
          // Stepped inner corner studs
          pc.dot(4, 5, pal.goldBright);
          pc.dot(w - 5, 5, pal.goldBright);
          pc.dot(4, h - 5 - lip, pal.goldBright);
          pc.dot(w - 5, h - 5 - lip, pal.goldBright);
        }

      case RpgButtonStyle.goldActive:
        // Stepped outer ink
        pc.fill(1, 0, w - 2, h, pal.outline);
        pc.fill(0, 1, w, h - 2, pal.outline);
        // Luminous vertical golden bands
        pc.fill(1, 1, w - 2, h - 2, pal.activeGoldMid);
        pc.fill(2, 1, w - 4, 2, pal.activeGoldBorder);
        pc.fill(2, 3, w - 4, (h - 6) ~/ 2, pal.activeGoldTop);
        pc.fill(2, h - 3, w - 4, 2, pal.activeGoldBottom);
        // Crisp corner rivets
        pc.dot(2, 2, const Color(0xFFFFFCE0));
        pc.dot(w - 3, 2, const Color(0xFFFFFCE0));
        pc.dot(2, h - 3, pal.goldShadow);
        pc.dot(w - 3, h - 3, pal.goldShadow);

      case RpgButtonStyle.ropeGoldActive:
        // Chunky braided rope + 4 corner gems around a glowing beveled gold cushion!
        pc.fill(1, 0, w - 2, h, pal.outline);
        pc.fill(0, 1, w, h - 2, pal.outline);
        // Glowing golden inner cushion
        pc.fill(3, 3, w - 6, h - 6, pal.activeGoldMid);
        pc.fill(3, 3, w - 6, (h - 6) ~/ 2, pal.activeGoldTop);
        pc.fill(3, 3, w - 6, 1, pal.activeGoldBorder);
        pc.fill(3, h - 4, w - 6, 1, pal.activeGoldBottom);
        // Braided gold rope edges along all 4 sides
        if (w > 12) {
          pc.drawTiledRopeH(4, w - 4, 1, pal, withOutline: false);
          pc.drawTiledRopeH(4, w - 4, h - 4, pal, withOutline: false);
        }
        if (h > 12) {
          pc.drawTiledRopeV(1, 4, h - 4, pal, withOutline: false);
          pc.drawTiledRopeV(w - 4, 4, h - 4, pal, withOutline: false);
        }
        // 4 chunky beveled corner gem clasps (compact 5x5)
        void miniGemClasp(int cx, int cy) {
          pc.fill(cx, cy, 5, 5, pal.outline);
          pc.fill(cx + 1, cy + 1, 3, 3, pal.goldMid);
          pc.dot(cx + 1, cy + 1, pal.goldBright);
          pc.dot(cx + 2, cy + 2, pal.gemBright);
          pc.dot(cx + 3, cy + 3, pal.gemDark);
        }

        miniGemClasp(0, 0);
        miniGemClasp(w - 5, 0);
        miniGemClasp(0, h - 5);
        miniGemClasp(w - 5, h - 5);

      case RpgButtonStyle.emerald3D:
        // Chunky 3D stepped pixel emerald CTA ("STRIKE BACK")
        pc.fill(2, 0, w - 4, h, pal.emeraldOutline);
        pc.fill(1, 1, w - 2, h - 2, pal.emeraldOutline);
        pc.fill(0, 2, w, h - 4, pal.emeraldOutline);
        // Bright emerald body
        pc.fill(2, 1, w - 4, h - 2, pal.emeraldMid);
        pc.fill(1, 2, w - 2, h - 4, pal.emeraldMid);
        // Bright specular top rim
        pc.fill(2, 1, w - 4, 1, pal.emeraldSpec);
        pc.fill(2, 2, w - 4, 2, pal.emeraldLight);
        // Deep 3D bottom lip (shrinks when pressed!)
        final lip = pressed ? 1 : 3;
        pc.fill(2, h - 1 - lip, w - 4, lip, pal.emeraldDark);
        // Crisp left/right sheen
        pc.fill(1, 3, 1, h - 6, pal.emeraldLight);
        pc.fill(w - 2, 3, 1, h - 6, pal.emeraldDark);

      case RpgButtonStyle.crimson3D:
        // Forged 3D stepped pixel crimson-ruby danger CTA ("END SESSION")
        final crimOutline = pal.isLight
            ? const Color(0xFF421116)
            : const Color(0xFF1F060A);
        final crimSpec = pal.isLight
            ? const Color(0xFFFFB8B8)
            : const Color(0xFFFF9EA8);
        pc.fill(2, 0, w - 4, h, crimOutline);
        pc.fill(1, 1, w - 2, h - 2, crimOutline);
        pc.fill(0, 2, w, h - 4, crimOutline);
        // Deep ruby body
        pc.fill(2, 1, w - 4, h - 2, pal.crimsonMid);
        pc.fill(1, 2, w - 2, h - 4, pal.crimsonMid);
        // Specular top bevel
        pc.fill(2, 1, w - 4, 1, crimSpec);
        pc.fill(2, 2, w - 4, 2, pal.crimsonBright);
        // 3D bottom lip (depresses on tap)
        final lip = pressed ? 1 : 3;
        pc.fill(2, h - 1 - lip, w - 4, lip, pal.crimsonDark);
        // Side bevel
        pc.fill(1, 3, 1, h - 6, pal.crimsonLight);
        pc.fill(w - 2, 3, 1, h - 6, pal.crimsonDark);

      case RpgButtonStyle.chiseledStone:
        // Chiseled slate stone 3D button ("DODGE")
        pc.fill(2, 0, w - 4, h, pal.stoneOutline);
        pc.fill(1, 1, w - 2, h - 2, pal.stoneOutline);
        pc.fill(0, 2, w, h - 4, pal.stoneOutline);
        // Stone face
        pc.fill(2, 1, w - 4, h - 2, pal.stoneMid);
        pc.fill(1, 2, w - 2, h - 4, pal.stoneMid);
        // Top highlight & bottom 3D bevel
        pc.fill(2, 1, w - 4, 1, pal.stoneHighlight);
        pc.fill(2, 2, w - 4, 1, pal.stoneLight);
        final lip = pressed ? 1 : 3;
        pc.fill(2, h - 1 - lip, w - 4, lip, pal.stoneDark);
        // Chiseled corner bevel lines + subtle crack detail
        pc.dot(3, 3, pal.stoneHighlight);
        pc.dot(w - 4, 3, pal.stoneHighlight);
        if (w > 20 && h > 10) {
          pc.dot(w - 7, 3, pal.stoneDark);
          pc.dot(w - 6, 4, pal.stoneDark);
          pc.dot(w - 6, 5, pal.stoneDark);
          pc.dot(5, h - 5, pal.stoneDark);
          pc.dot(6, h - 6, pal.stoneDark);
        }

      case RpgButtonStyle.indigoChip:
        // Chamfered carved bronze/rope frame with corner rivets around recessed indigo cushion
        pc.fill(2, 0, w - 4, h, pal.outline);
        pc.fill(1, 1, w - 2, h - 2, pal.outline);
        pc.fill(0, 2, w, h - 4, pal.outline);
        // Carved antique-bronze beveled rim (2px thick)
        pc.fill(2, 1, w - 4, h - 2, pal.goldDark);
        pc.fill(1, 2, w - 2, h - 4, pal.goldDark);
        pc.fill(3, 1, w - 6, 1, pal.goldBright);
        pc.fill(2, 2, w - 4, 1, pal.goldMid);
        pc.fill(3, h - 2, w - 6, 1, pal.goldShadow);
        // Recessed woven indigo cushion
        pc.drawIndigoInterior(
          3,
          3,
          w - 6,
          h - 6,
          pal,
          overrideBg: pal.isLight ? pal.insetBg : null,
        );
        // Inner bevel notch line
        pc.fill(4, 3, w - 8, 1, pal.outline.withValues(alpha: 0.45));
        // 4 subtle chamfered corner bronze/gem studs
        pc.dot(2, 2, pal.gemBright);
        pc.dot(w - 3, 2, pal.gemBright);
        pc.dot(2, h - 3, pal.gemMid);
        pc.dot(w - 3, h - 3, pal.gemMid);
        pc.dot(3, 3, pal.goldMid);
        pc.dot(w - 4, 3, pal.goldMid);
        pc.dot(3, h - 4, pal.goldDark);
        pc.dot(w - 4, h - 4, pal.goldDark);

      case RpgButtonStyle.woodInactive:
        pc.fill(1, 0, w - 2, h, pal.outline);
        pc.fill(0, 1, w, h - 2, pal.outline);
        pc.drawWoodPlank(1, 1, w - 2, h - 2, pal, warmOak: false);
        pc.fill(2, 1, w - 4, 1, pal.goldDark);
        pc.fill(2, h - 2, w - 4, 1, pal.woodDeep);
    }
  }

  @override
  bool shouldRepaint(covariant _CraftButtonPainter old) =>
      old.style != style || old.pal != pal || old.pressed != pressed;
}

extension on RpgCraftPalette {
  Color goldHighlightOrMid() => Color.lerp(goldMid, woodHighlight, 0.5)!;
}

/// Chunky square carved-oak icon slot button (used for `+` and Chest in Home Top Bar).
class RpgSquareSlotButton extends StatefulWidget {
  final Widget icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  const RpgSquareSlotButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 38,
  });

  @override
  State<RpgSquareSlotButton> createState() => _RpgSquareSlotButtonState();
}

class _RpgSquareSlotButtonState extends State<RpgSquareSlotButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    final enabled = widget.onPressed != null;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.tooltip,
        child: Listener(
          onPointerDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onPointerUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onPointerCancel:
              enabled ? (_) => setState(() => _pressed = false) : null,
          child: GestureDetector(
            onTap: enabled
                ? () {
                    AppSounds.click();
                    widget.onPressed!();
                  }
                : null,
            child: AnimatedContainer(
              duration: Duration(milliseconds: reduce ? 0 : 75),
              transform: Matrix4.translationValues(
                  0, (_pressed && enabled && !reduce) ? 1.5 : 0.0, 0),
              width: widget.size,
              height: widget.size,
              child: CustomPaint(
                painter: _CraftButtonPainter(
                  style: RpgButtonStyle.carvedOak,
                  pal: pal,
                  pressed: _pressed && enabled,
                ),
                child: Center(child: widget.icon),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Crisp segmented pixel progress bar with dark recessed channel and specular
/// top-edge highlight on every filled cell (Today, XP, Boss HP, Milestones).
class RpgCraftProgressBar extends StatelessWidget {
  final double value;
  final Color fillColor;
  final Color? emptyColor;
  final int segments;
  final double height;
  final String? label;

  const RpgCraftProgressBar({
    super.key,
    required this.value,
    required this.fillColor,
    this.emptyColor,
    this.segments = 18,
    this.height = 14,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final pal = context.craft;
    final empty = emptyColor ??
        (pal.isLight ? const Color(0xFFD8CCB0) : const Color(0xFF282640));

    return Semantics(
      label: label ?? 'Progress',
      value: '${(clamped * 100).round()} percent',
      child: ExcludeSemantics(
        child: PixelValues(
          values: [clamped],
          entrance: false,
          builder: (context, values, _) {
            final filledCount = (values.first * segments).round();
            final shine = Color.lerp(fillColor, Colors.white, 0.36)!;
            final shade = Color.lerp(fillColor, Colors.black, 0.25)!;
            return Container(
              height: height,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: pal.outline,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(
                  color: pal.stoneLight.withValues(alpha: 0.65),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: List.generate(segments, (i) {
                  final isFilled = i < filledCount;
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: isFilled ? fillColor : empty,
                        border: isFilled
                            ? Border(
                                top: BorderSide(color: shine, width: 1.5),
                                bottom: BorderSide(color: shade, width: 1.5),
                              )
                            : Border(
                                top: BorderSide(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  width: 1,
                                ),
                              ),
                      ),
                    ),
                  );
                }),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Crisp pixel-beveled RPG mini stat badge (replaces plain rounded CSS pills
/// for streak flames, shield counts, etc. inside the Adventurer Hero Card).
class RpgMiniBadge extends StatelessWidget {
  final Widget icon;
  final String text;
  final Color accent;

  const RpgMiniBadge({
    super.key,
    required this.icon,
    required this.text,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.craft;
    return CustomPaint(
      painter: _MiniBadgePainter(pal: pal, accent: accent),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 4),
            Text(
              text,
              style: PixelFonts.label(size: 13.5, color: accent).copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBadgePainter extends CustomPainter {
  final RpgCraftPalette pal;
  final Color accent;
  const _MiniBadgePainter({required this.pal, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 6 || h < 6) return;

    final darkAccent = Color.lerp(accent, pal.outline, 0.45)!;
    final brightAccent = Color.lerp(accent, Colors.white, 0.25)!;
    final fill = pal.isLight
        ? Color.lerp(pal.cardIndigo, accent, 0.10)!
        : pal.cardIndigoDeep;

    // Crisp notched pixel outline
    pc.fill(1, 0, w - 2, h, pal.outline);
    pc.fill(0, 1, w, h - 2, pal.outline);
    // Colored bevel rim
    pc.fill(1, 1, w - 2, h - 2, darkAccent);
    pc.fill(2, 1, w - 4, 1, brightAccent);
    // Recessed interior
    pc.fill(2, 2, w - 4, h - 4, fill);
  }

  @override
  bool shouldRepaint(covariant _MiniBadgePainter old) =>
      old.pal != pal || old.accent != accent;
}
