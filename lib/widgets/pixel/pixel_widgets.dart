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
// PIXEL BUTTON — tactile 3D retro button with pressed animation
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
  const PixelButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.color = PixelColors.emerald,
      this.textColor,
      this.fontSize = 10,
      this.icon,
      this.isLoading = false,
      this.filled = false});

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final enabled = !widget.isLoading && widget.onPressed != null;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final fillBase = widget.filled
        ? widget.color
        : palette.isLight
            ? const Color(0xFFDFC79F)
            : const Color(0xFF533420);
    final foreground = widget.filled
        ? (widget.textColor ?? Colors.white)
        : (widget.textColor == PixelColors.bgCanvas || widget.textColor == null
            ? (palette.isLight ? palette.textBright : const Color(0xFFFFE7B0))
            : widget.textColor!);
    final borderSide = widget.filled
        ? Color.lerp(widget.color, Colors.white, 0.40)!
        : Color.lerp(widget.color, palette.border, 0.45)!;

    return Listener(
      onPointerDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onPointerCancel:
          enabled ? (_) => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: Duration(milliseconds: reduce ? 0 : 90),
        transform:
            Matrix4.translationValues(0, (_pressed && !reduce) ? 2.0 : 0.0, 0),
        child: ElevatedButton(
          onPressed: !enabled
              ? null
              : () {
                  AppSounds.click();
                  widget.onPressed!();
                },
          style: ElevatedButton.styleFrom(
                  backgroundColor: fillBase,
                  foregroundColor: foreground,
                  minimumSize: const Size(48, 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RpgBorder(
                      side: BorderSide(color: borderSide, width: 2.5)))
              .copyWith(
                  animationDuration: Duration(milliseconds: reduce ? 0 : 120),
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.pressed)) {
                      return Color.lerp(fillBase, widget.color, .24);
                    }
                    if (states.contains(WidgetState.hovered)) {
                      return Color.lerp(fillBase, widget.color, .12);
                    }
                    return fillBase;
                  }),
                  elevation: WidgetStateProperty.resolveWith((states) =>
                      states.contains(WidgetState.pressed) ? 0 : 3)),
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
                      widget.icon!,
                      const SizedBox(width: 8)
                    ],
                    Flexible(
                        child: Text(widget.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: 'Monocraft',
                                fontFamilyFallback: const ['AppSans'],
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: foreground))),
                  ],
                ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL FLEX TABS — equal-width side-by-side RPG segmented selector
// ──────────────────────────────────────────────────────────────────────────────
class PixelFlexTabs<T> extends StatelessWidget {
  final List<(T value, String label)> items;
  final T selected;
  final ValueChanged<T>? onSelected;
  final Set<T> disabled;

  const PixelFlexTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.disabled = const {},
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
  final RealmPalette palette;
  final VoidCallback onTap;

  const _PixelFlexTabButton({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected ? palette.accent : palette.bgCardDark;
    final fg = selected
        ? (palette.isLight ? Colors.white : palette.bgCanvas)
        : enabled
            ? palette.textBright
            : palette.textMuted;
    final borderColor = selected ? palette.accent : palette.border;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Material(
        color: bg,
        shape: RpgBorder(side: BorderSide(color: borderColor, width: 2)),
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: PixelFonts.label(size: 14, color: fg),
              ),
            ),
          ),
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
