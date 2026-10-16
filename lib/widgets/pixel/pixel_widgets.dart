import 'package:flutter/material.dart';
import '../../theme/pixel_theme.dart';

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL CARD — chunky double-bevel RPG frame
// ──────────────────────────────────────────────────────────────────────────────
class PixelCard extends StatelessWidget {
  final Widget child;
  final Color? background;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool goldBorder;

  const PixelCard({
    super.key,
    required this.child,
    this.background,
    this.padding = const EdgeInsets.all(12),
    this.radius = 8,
    this.goldBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: goldBorder
          ? PixelDecor.playerCard()
          : PixelDecor.card(bg: background, radius: radius),
      padding: padding,
      child: child,
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// SEGMENTED PROGRESS BAR — stepped block style like classic RPG HP/XP bars
// ──────────────────────────────────────────────────────────────────────────────
class PixelProgressBar extends StatelessWidget {
  final double value; // 0.0 to 1.0
  final Color fillColor;
  final Color emptyColor;
  final int segments;
  final double height;
  final String? label;

  const PixelProgressBar({
    super.key,
    required this.value,
    this.fillColor = PixelColors.crimson,
    this.emptyColor = const Color(0xFF2a2a3e),
    this.segments = 20,
    this.height = 14,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final filled = (clamped * segments).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!,
              style: PixelFonts.label(size: 8, color: PixelColors.textMuted)),
          const SizedBox(height: 3),
        ],
        Container(
          height: height,
          decoration: BoxDecoration(
            color: PixelColors.bgCanvas,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: PixelColors.frameOuter, width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: Row(
              children: List.generate(segments, (i) {
                final isFilled = i < filled;
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      color: isFilled ? fillColor : emptyColor,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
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
  final Color textColor;
  final double fontSize;
  final Widget? icon;
  final bool isLoading;

  const PixelButton({
    super.key,
    required this.label,
    this.onPressed,
    this.color = PixelColors.emerald,
    this.textColor = Colors.white,
    this.fontSize = 10,
    this.icon,
    this.isLoading = false,
  });

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        transform: Matrix4.translationValues(0, _pressed ? 3 : 0, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _pressed ? widget.color.withValues(alpha: 0.8) : widget.color,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: PixelColors.frameOuter, width: 2),
          boxShadow: _pressed
              ? []
              : [
                  BoxShadow(
                    color: _darken(widget.color, 0.35),
                    offset: const Offset(0, 4),
                    blurRadius: 0,
                  ),
                  const BoxShadow(
                    color: Color(0x55000000),
                    offset: Offset(2, 5),
                    blurRadius: 4,
                  ),
                ],
        ),
        child: widget.isLoading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: widget.textColor,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    widget.icon!,
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      style: PixelFonts.label(
                          size: widget.fontSize, color: widget.textColor),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Color _darken(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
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
    return GestureDetector(
      onTap: () => onChanged?.call(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: value ? PixelColors.emerald : PixelColors.bgCanvas,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: value ? PixelColors.emerald : PixelColors.bevelLight,
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: value
                  ? PixelColors.emerald.withValues(alpha: 0.4)
                  : Colors.transparent,
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
        child: value
            ? Icon(Icons.check, size: size * 0.6, color: Colors.white)
            : null,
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
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(title,
              style: PixelFonts.label(size: 9, color: PixelColors.bgCanvas)),
        ),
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
            Text(value, style: PixelFonts.label(size: 9, color: valueColor)),
            const SizedBox(height: 2),
            Text(label,
                style: PixelFonts.label(size: 7, color: PixelColors.textMuted),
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
      child: Text(text, style: PixelFonts.label(size: 7, color: color)),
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
            child: Icon(iconData, color: iconColor, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: PixelFonts.label(
                    size: 8,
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
                      PixelFonts.body(size: 13, color: PixelColors.textMuted),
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
