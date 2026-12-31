import 'pixel_icon.dart';
import 'pixel_motion.dart';
import 'package:flutter/material.dart';
import '../../models/realm_theme.dart';
import '../../theme/pixel_theme.dart';
import 'rpg_frame.dart';
import '../../services/app_sounds.dart';

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL CARD — chunky double-bevel RPG frame
// ──────────────────────────────────────────────────────────────────────────────
class PixelCard extends StatelessWidget {
  final Widget child;
  final Color? background;
  final Color? trim;
  final Color? gemColor;
  final Color? bottomRailColor;
  final RpgFrameStyle style;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool goldBorder;

  const PixelCard({
    super.key,
    required this.child,
    this.background,
    this.trim,
    this.gemColor,
    this.bottomRailColor,
    this.style = RpgFrameStyle.panel,
    this.padding = const EdgeInsets.all(12),
    this.radius = 12,
    this.goldBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    return RpgFrame(
        style: style,
        trim: trim ?? (goldBorder ? palette.border : palette.trimMuted),
        background: background,
        gemColor: gemColor,
        bottomRailColor: bottomRailColor,
        ornate: goldBorder,
        padding: padding.add(const EdgeInsets.all(6)),
        child: child);
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// SEGMENTED PROGRESS BAR — stepped block style like classic RPG HP/XP bars
// ──────────────────────────────────────────────────────────────────────────────
class PixelProgressBar extends StatelessWidget {
  final double value; // 0.0 to 1.0
  final Color fillColor;
  final Color? emptyColor;
  final int segments;
  final double height;
  final String? label;

  const PixelProgressBar({
    super.key,
    required this.value,
    this.fillColor = PixelColors.crimson,
    this.emptyColor,
    this.segments = 20,
    this.height = 14,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final palette = context.realm;
    final trackEmpty = emptyColor ?? palette.barTrack;

    return Semantics(
      label: label ?? 'Progress',
      value: '${(clamped * 100).round()} percent',
      child: ExcludeSemantics(
          child: PixelValues(
              values: [clamped],
              entrance: false,
              builder: (context, values, phase) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (label != null) ...[
                        Text(label!,
                            style: PixelFonts.label(
                                size: 14, color: palette.textMuted)),
                        const SizedBox(height: 3),
                      ],
                      Container(
                        height: height,
                        decoration: BoxDecoration(
                          color: palette.bgCanvas,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                              color: palette.frameOutline, width: 1.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: Row(
                            children: List.generate(segments, (i) {
                              final isFilled =
                                  i < (values.first * segments).round();
                              return Expanded(
                                child: Container(
                                  margin: const EdgeInsets.all(1.5),
                                  decoration: BoxDecoration(
                                    color: isFilled ? fillColor : trackEmpty,
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                    ],
                  ))),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL BUTTON — authentic 16-bit 9-slice carved wood / 3D emerald pixel button
// ──────────────────────────────────────────────────────────────────────────────
class PixelButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color? textColor;
  final double fontSize;
  final Widget? icon;
  final bool isLoading;
  final bool filled;
  final bool dark;
  const PixelButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.color = PixelColors.emerald,
      this.textColor,
      this.fontSize = 10,
      this.icon,
      this.isLoading = false,
      this.filled = false,
      this.dark = false});

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.isLoading && widget.onPressed != null;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final useEmerald = widget.filled && !widget.dark;
    final foreground = useEmerald
        ? (widget.textColor ?? Colors.white)
        : widget.dark
            ? (widget.textColor ?? const Color(0xFFD6CEE2))
            : (widget.textColor == PixelColors.bgCanvas ||
                    widget.textColor == null
                ? const Color(0xFFFFD86B)
                : widget.textColor!);
    final shadowColor = useEmerald
        ? const Color(0xFF0A2E16)
        : const Color(0xFF211208);

    final bgSlice = useEmerald
        ? const RpgNineSlice(
            asset: 'assets/ui/btn_emerald.png',
            imgWidth: 148,
            imgHeight: 48,
            left: 16,
            top: 12,
            right: 16,
            bottom: 12,
          )
        : widget.dark
            ? const RpgNineSlice(
                asset: 'assets/ui/btn_stone_dodge.png',
                imgWidth: 148,
                imgHeight: 48,
                left: 20,
                top: 12,
                right: 20,
                bottom: 12,
              )
            : const RpgNineSlice(
                asset: 'assets/ui/wood_button.png',
                imgWidth: 192,
                imgHeight: 44,
                left: 24,
                top: 12,
                right: 24,
                bottom: 12,
              );

    return Listener(
      onPointerDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onPointerCancel:
          enabled ? (_) => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: Duration(milliseconds: reduce ? 0 : 90),
        transform:
            Matrix4.translationValues(0, (_pressed && !reduce) ? 2.0 : 0.0, 0),
        child: Opacity(
          opacity: enabled ? 1.0 : 0.55,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned.fill(
                child: IgnorePointer(child: bgSlice),
              ),
              ElevatedButton(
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
                  foregroundColor: foreground,
                  elevation: 0,
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.symmetric(
                      horizontal: (useEmerald || widget.dark) ? 12 : 18,
                      vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                ),
                child: widget.isLoading
                    ? Semantics(
                        label: 'Saving',
                        liveRegion: true,
                        child: const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2)))
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.icon != null) ...[
                            IconTheme(
                              data: IconThemeData(color: foreground, size: 18),
                              child: widget.icon!,
                            ),
                            const SizedBox(width: 8)
                          ],
                          Flexible(
                            child: (useEmerald || widget.dark)
                                ? FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      widget.label,
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily: 'Monocraft',
                                        fontFamilyFallback: const ['AppSans'],
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: foreground,
                                        shadows: [
                                          Shadow(
                                            color: shadowColor,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : Text(
                                    widget.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Monocraft',
                                      fontFamilyFallback: const ['AppSans'],
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: foreground,
                                      shadows: [
                                        Shadow(
                                          color: shadowColor,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum PixelFlexTabStyle { woodGold, ropeChip }

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL FLEX TABS — authentic 16-bit side-by-side RPG segmented selector
// ──────────────────────────────────────────────────────────────────────────────
class PixelFlexTabs<T> extends StatelessWidget {
  final List<(T value, String label)> items;
  final T selected;
  final ValueChanged<T>? onSelected;
  final Set<T> disabled;
  final PixelFlexTabStyle style;

  const PixelFlexTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.disabled = const {},
    this.style = PixelFlexTabStyle.woodGold,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _PixelFlexTabButton(
              label: items[i].$2,
              selected: items[i].$1 == selected,
              enabled: onSelected != null && !disabled.contains(items[i].$1),
              style: style,
              palette: palette,
              onTap: () {
                AppSounds.click();
                onSelected?.call(items[i].$1);
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _PixelFlexTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final PixelFlexTabStyle style;
  final RealmPalette palette;
  final VoidCallback onTap;

  const _PixelFlexTabButton({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.style,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? const Color(0xFF281607)
        : enabled
            ? const Color(0xFFF3E4C8)
            : const Color(0xFF9C8D78);
    final bgSlice = style == PixelFlexTabStyle.ropeChip
        ? (selected
            ? const RpgNineSlice(
                asset: 'assets/ui/btn_rope_chip_active.png',
                imgWidth: 84,
                imgHeight: 42,
                left: 16,
                top: 10,
                right: 16,
                bottom: 10,
              )
            : const RpgNineSlice(
                asset: 'assets/ui/btn_rope_chip.png',
                imgWidth: 84,
                imgHeight: 42,
                left: 16,
                top: 10,
                right: 16,
                bottom: 10,
              ))
        : (selected
            ? const RpgNineSlice(
                asset: 'assets/ui/btn_gold_active.png',
                imgWidth: 108,
                imgHeight: 40,
                left: 16,
                top: 10,
                right: 16,
                bottom: 10,
              )
            : const RpgNineSlice(
                asset: 'assets/ui/btn_wood_inactive.png',
                imgWidth: 108,
                imgHeight: 40,
                left: 20,
                top: 10,
                right: 20,
                bottom: 10,
              ));

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: IgnorePointer(child: bgSlice),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: enabled ? onTap : null,
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: PixelFonts.label(size: 14, color: fg).copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL CHECKBOX — chunky retro checkbox
// ──────────────────────────────────────────────────────────────────────────────
class PixelCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final double size;

  const PixelCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      enabled: onChanged != null,
      label: 'Quest completed',
      child: SizedBox(
        width: size < 48 ? 48 : size,
        height: size < 48 ? 48 : size,
        child: Checkbox(
          value: value,
          onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
          activeColor: PixelColors.emerald,
          checkColor: PixelColors.bgCanvas,
          side: const BorderSide(color: PixelColors.bevelLight, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL SECTION HEADER — golden ribbon title banner
// ──────────────────────────────────────────────────────────────────────────────
class PixelSectionHeader extends StatelessWidget {
  final String title;

  const PixelSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: PixelDecor.ribbon(),
        child: Text(title,
            textAlign: TextAlign.center,
            style: PixelFonts.label(size: 14, color: PixelColors.bgCanvas)),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL STAT BOX — small metric card (Streak, Gold, XP etc.)
// ──────────────────────────────────────────────────────────────────────────────
class PixelStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Widget? icon;
  final Color valueColor;

  const PixelStatBox({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.valueColor = PixelColors.textBright,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: PixelColors.bgCanvas,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: PixelColors.bevelDark, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) icon!,
            const SizedBox(height: 4),
            Text(value, style: PixelFonts.label(size: 14, color: valueColor)),
            const SizedBox(height: 2),
            Text(label,
                style: PixelFonts.label(size: 14, color: PixelColors.textMuted),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL REWARD PILL — small XP/Gold badges on quest tiles
// ──────────────────────────────────────────────────────────────────────────────
class PixelRewardPill extends StatelessWidget {
  final String text;
  final Color color;

  const PixelRewardPill(
      {super.key, required this.text, this.color = PixelColors.xpBlueBright});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text, style: PixelFonts.label(size: 14, color: color)),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL QUEST TILE — unified row tile for Daily/Side quests
// ──────────────────────────────────────────────────────────────────────────────
class PixelQuestTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData iconData;
  final Color iconColor;
  final bool completed;
  final VoidCallback? onToggle;
  final List<Widget>? rewardPills;

  const PixelQuestTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.iconData,
    this.iconColor = PixelColors.xpBlueBright,
    this.completed = false,
    this.onToggle,
    this.rewardPills,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: completed
            ? PixelColors.bgCanvas.withValues(alpha: 0.6)
            : PixelColors.bgCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: completed
              ? PixelColors.emerald.withValues(alpha: 0.5)
              : PixelColors.bevelDark,
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
              color: PixelColors.bevelDark,
              offset: Offset(2, 2),
              blurRadius: 0),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: iconColor.withValues(alpha: 0.4)),
            ),
            child: PixelIcon(iconData, color: iconColor, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: PixelFonts.label(
                    size: 14,
                    color: completed
                        ? PixelColors.textMuted
                        : PixelColors.textBright,
                  ).copyWith(
                      decoration: completed
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: PixelColors.emerald,
                      decorationThickness: 2),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style:
                      PixelFonts.body(size: 16, color: PixelColors.textMuted),
                ),
                if (rewardPills != null && rewardPills!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                      children: rewardPills!
                          .map((p) => Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: p))
                          .toList()),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          PixelCheckbox(value: completed, onChanged: (_) => onToggle?.call()),
        ],
      ),
    );
  }
}
