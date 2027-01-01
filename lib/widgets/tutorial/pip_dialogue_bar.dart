import 'package:flutter/material.dart';

import '../../models/realm_theme.dart';
import '../../theme/pixel_theme.dart';
import '../pip_overlay.dart' show PipMood, PipMoodPainter;
import '../pixel/craft/rpg_craft.dart';
import '../pixel/pixel_icon.dart';

/// Classic 16-bit JRPG Portrait-Left Dialogue Banner for Pip.
/// Harmonizes automatically across all 4 realms (Midnight Guild, Parchment Light,
/// Forest Shrine, and Ember Forge) and shares one cohesive look between the
/// floating Pip companion, Guided Tour, and Tutorial Lesson reader.
class PipDialogueBar extends StatelessWidget {
  final String speaker;
  final String? badge;
  final String? title;
  final Key? titleKey;
  final String body;
  final PipMood mood;
  final bool blink;
  final Widget? callout;
  final String? footerNote;
  final String? errorText;
  final bool busy;
  final VoidCallback? onClose;
  final Key? closeKey;
  final List<Widget> actions;
  final double portraitSize;

  const PipDialogueBar({
    super.key,
    this.speaker = 'PIP · QUEST GUIDE',
    this.badge,
    this.title,
    this.titleKey,
    required this.body,
    this.mood = PipMood.greeting,
    this.blink = false,
    this.callout,
    this.footerNote,
    this.errorText,
    this.busy = false,
    this.onClose,
    this.closeKey,
    this.actions = const [],
    this.portraitSize = 58,
  });

  Color _moodAccent(RealmPalette palette, RpgCraftPalette craft) =>
      switch (mood) {
        PipMood.scared => palette.danger,
        PipMood.cheering || PipMood.relieved =>
          craft.isLight ? const Color(0xFF1D6E42) : craft.emeraldLight,
        PipMood.sad || PipMood.lonely => palette.secondary,
        PipMood.greeting => craft.isLight ? palette.accent : craft.goldGlow,
      };

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final craft = context.craft;
    final accent = _moodAccent(palette, craft);
    final isAlert = mood == PipMood.scared;
    final frameStyle =
        isAlert ? RpgCraftStyle.ambushCrimson : RpgCraftStyle.indigoRope;
    final bodyColor = isAlert ? const Color(0xFFFFF5E4) : palette.textBright;
    final mutedColor =
        isAlert ? const Color(0xFFE8C8A8) : palette.textMuted;
    final titleColor = isAlert ? const Color(0xFFFFD884) : accent;
    final plateBg = isAlert
        ? const Color(0xFF4A141D)
        : craft.isLight
            ? const Color(0xFF4E341D)
            : craft.woodDark;
    final plateBorder = isAlert
        ? const Color(0xFFFFB266)
        : craft.isLight
            ? const Color(0xFFD6A85C)
            : craft.goldBright;
    final plateText = isAlert
        ? const Color(0xFFFFE1A8)
        : craft.isLight
            ? const Color(0xFFFFF3D4)
            : craft.goldGlow;
    final plateBadge = isAlert
        ? const Color(0xFFFFC599)
        : craft.isLight
            ? (mood == PipMood.cheering || mood == PipMood.relieved
                ? const Color(0xFF9DF0B8)
                : const Color(0xFFFFD98A))
            : accent;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: RpgCraftFrame(
              style: frameStyle,
              withVines: !isAlert,
              padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: JRPG beveled square portrait box
                    _PipPortraitBox(
                      mood: mood,
                      blink: blink,
                      size: portraitSize,
                      accent: accent,
                      isAlert: isAlert,
                    ),
                    const SizedBox(width: 12),
                    // Right: Title & Dialogue text
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (title != null && title!.isNotEmpty) ...[
                              Text(
                                title!,
                                key: titleKey,
                                style: PixelFonts.title(
                                  size: 16,
                                  color: titleColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                            ],
                            Text(
                              body,
                              style: PixelFonts.body(
                                size: 15,
                                color: bodyColor,
                              ).copyWith(height: 1.45),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (callout != null) ...[
                  const SizedBox(height: 10),
                  callout!,
                ],
                if (footerNote != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    footerNote!,
                    textAlign: TextAlign.center,
                    style: PixelFonts.label(
                      size: 12,
                      color: mutedColor,
                    ),
                  ),
                ],
                if (errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorText!,
                    textAlign: TextAlign.center,
                    style: PixelFonts.body(
                      size: 14,
                      color: palette.danger,
                    ),
                  ),
                ],
                if (busy) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    color: accent,
                    backgroundColor: craft.outline.withValues(alpha: 0.35),
                  ),
                ],
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: actions,
                  ),
                ],
              ],
            ),
          ),
        ),
        // Top Nameplate Ribbon Tab ("PIP · QUEST GUIDE") + Optional Close Button
        Positioned(
          top: 0,
          left: 16,
          right: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: plateBg,
                    border: Border.all(
                      color: plateBorder,
                      width: 1.6,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: plateBadge,
                          shape: BoxShape.rectangle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: speaker.toUpperCase(),
                                style: PixelFonts.label(
                                  size: 10.5,
                                  color: plateText,
                                ).copyWith(fontWeight: FontWeight.w800),
                              ),
                              if (badge != null && badge!.isNotEmpty)
                                TextSpan(
                                  text: ' · $badge',
                                  style: PixelFonts.label(
                                    size: 10.5,
                                    color: plateBadge,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onClose != null) ...[
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Close Pip dialogue',
                  child: InkWell(
                    key: closeKey,
                    onTap: onClose,
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: plateBg,
                        border: Border.all(
                          color: plateBorder,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: PixelIcon(
                        Icons.close,
                        size: 16,
                        color: plateText,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _PipPortraitBox extends StatelessWidget {
  final PipMood mood;
  final bool blink;
  final double size;
  final Color accent;
  final bool isAlert;

  const _PipPortraitBox({
    required this.mood,
    required this.blink,
    required this.size,
    required this.accent,
    required this.isAlert,
  });

  @override
  Widget build(BuildContext context) {
    final craft = context.craft;
    return RepaintBoundary(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: isAlert
              ? const Color(0xFF2D0D14)
              : craft.cardIndigoDeep,
          border: Border.all(
            color: isAlert ? const Color(0xFFFF8866) : craft.goldMid,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Inner recessed pixel highlight frame
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: accent.withValues(alpha: 0.32),
                    width: 1,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: size - 10,
              height: size - 10,
              child: CustomPaint(
                painter: PipMoodPainter(
                  mood: mood,
                  blink: blink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
