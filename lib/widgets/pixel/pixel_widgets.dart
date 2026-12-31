import 'pixel_icon.dart';
import 'package:flutter/material.dart';
import '../../models/realm_theme.dart';
import '../../theme/pixel_theme.dart';
import 'craft/rpg_craft.dart';

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL CARD — handcrafted 16-bit pixel-grid RPG frame (4-realm harmonized)
// ──────────────────────────────────────────────────────────────────────────────
class PixelCard extends StatelessWidget {
  final Widget child;
  final Color? background;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool goldBorder;
  final RpgCraftStyle craftStyle;
  final bool withVines;
  final bool hangingVines;

  const PixelCard({
    super.key,
    required this.child,
    this.background,
    this.padding = const EdgeInsets.all(12),
    this.radius = 12,
    this.goldBorder = false,
    this.craftStyle = RpgCraftStyle.indigoRope,
    this.withVines = false,
    this.hangingVines = false,
  });

  @override
  Widget build(BuildContext context) {
    return RpgCraftFrame(
      style: craftStyle,
      withVines: withVines,
      hangingVines: hangingVines,
      backgroundOverride: background,
      padding: padding.add(const EdgeInsets.all(4)),
      child: child,
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// SEGMENTED PROGRESS BAR — crisp specular-highlighted RPG HP/XP bar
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
    return Semantics(
      label: label ?? 'Progress',
      value: '${(clamped * 100).round()} percent',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null) ...[
              Text(label!,
                  style: PixelFonts.label(size: 14, color: palette.textMuted)),
              const SizedBox(height: 3),
            ],
            RpgCraftProgressBar(
              value: clamped,
              fillColor: fillColor,
              emptyColor: emptyColor,
              segments: segments,
              height: height,
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL BUTTON — tactile 3D 16-bit craft button (harmonized across all 4 realms)
// ──────────────────────────────────────────────────────────────────────────────
class PixelButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color? textColor;
  final double fontSize;
  final Widget? icon;
  final bool isLoading;
  final RpgButtonStyle? style;

  const PixelButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = PixelColors.emerald,
    this.textColor,
    this.fontSize = 15,
    this.icon,
    this.isLoading = false,
    this.style,
  });

  RpgButtonStyle _resolveStyle() {
    if (style != null) return style!;
    if (color == PixelColors.emerald) return RpgButtonStyle.emerald3D;
    if (color == PixelColors.crimsonBright || color == PixelColors.crimson) {
      return RpgButtonStyle.chiseledStone;
    }
    if (color == PixelColors.xpBlueBright || color == PixelColors.xpBlue) {
      return RpgButtonStyle.carvedOak;
    }
    return RpgButtonStyle.carvedOak;
  }

  @override
  Widget build(BuildContext context) {
    final resolvedStyle = _resolveStyle();
    final resolvedFg = textColor == PixelColors.bgCanvas ? null : textColor;
    return RpgCraftButton(
      label: label,
      onPressed: onPressed,
      style: resolvedStyle,
      icon: icon,
      isLoading: isLoading,
      fontSize: fontSize < 14 ? 15 : fontSize,
      textColor: resolvedFg,
    );
  }
}

enum PixelFlexTabStyle { woodGold, indigoChip }

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL FLEX TABS — equal-width 16-bit RPG segmented selector (Gold active!)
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
              onTap: () => onSelected?.call(items[i].$1),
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
  final VoidCallback onTap;

  const _PixelFlexTabButton({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final btnStyle = selected
        ? (style == PixelFlexTabStyle.indigoChip
            ? RpgButtonStyle.ropeGoldActive
            : RpgButtonStyle.goldActive)
        : style == PixelFlexTabStyle.indigoChip
            ? RpgButtonStyle.indigoChip
            : RpgButtonStyle.woodInactive;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: RpgCraftButton(
        label: label,
        style: btnStyle,
        compact: true,
        fontSize: 14,
        onPressed: enabled ? onTap : null,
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
    final palette = context.realm;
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
          activeColor: palette.positive,
          checkColor: palette.bgCanvas,
          side: BorderSide(color: palette.border, width: 2),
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
    return RpgSectionHeader(title: title, woodBanner: true);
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
    final palette = context.realm;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: palette.bgCanvas,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: palette.border, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) icon!,
            const SizedBox(height: 4),
            Text(value, style: PixelFonts.label(size: 14, color: valueColor)),
            const SizedBox(height: 2),
            Text(label,
                style: PixelFonts.label(size: 14, color: palette.textMuted),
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
    final palette = context.realm;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: completed
            ? palette.bgCanvas.withValues(alpha: 0.6)
            : palette.bgCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: completed
              ? palette.positive.withValues(alpha: 0.5)
              : palette.border,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
              color: palette.frameOutline,
              offset: const Offset(2, 2),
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
                    color: completed ? palette.textMuted : palette.textBright,
                  ).copyWith(
                      decoration: completed
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: palette.positive,
                      decorationThickness: 2),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: PixelFonts.body(size: 16, color: palette.textMuted),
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
