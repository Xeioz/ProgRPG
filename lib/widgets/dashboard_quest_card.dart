import 'pixel/craft/rpg_craft.dart';
import 'pixel/pixel_icon.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/realm_theme.dart';
import '../models/task.dart';
import '../models/progression_policy.dart';
import '../theme/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';
import 'pixel/rpg_frame.dart';

int questXp(Task t) => ProgressionPolicy.questXp(t.priority.name);
int questGold(Task t) => ProgressionPolicy.legacyGold(t.priority.name);
String questDeadline(Task t) => t.questType == QuestType.daily
    ? (t.dailyReminderMinute == null
        ? 'Resets daily'
        : 'Resets daily · reminder ${dailyReminderLabel(t)}')
    : t.dueDate == null
        ? 'No deadline'
        : 'Due ${DateFormat('MMM d • h:mm a').format(t.dueDate!.toLocal())}';

String dailyReminderLabel(Task task) => DateFormat.jm().format(DateTime(2000, 1,
    1, task.dailyReminderMinute! ~/ 60, task.dailyReminderMinute! % 60));

class DashboardQuestCard extends StatefulWidget {
  final Task task;
  final bool compact, expanded, busy;
  final VoidCallback onDetails, onToggle;
  final VoidCallback? onCompletionAnimationEnd;
  const DashboardQuestCard(
      {super.key,
      required this.task,
      required this.onDetails,
      required this.onToggle,
      this.onCompletionAnimationEnd,
      this.compact = false,
      this.expanded = false,
      this.busy = false});
  @override
  State<DashboardQuestCard> createState() => _DashboardQuestCardState();
}

class _DashboardQuestCardState extends State<DashboardQuestCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reward = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
  @override
  void didUpdateWidget(covariant DashboardQuestCard old) {
    super.didUpdateWidget(old);
    if (old.task.status != TaskStatus.completed &&
        widget.task.status == TaskStatus.completed &&
        old.task.occurrenceDay == widget.task.occurrenceDay) {
      _reward.forward(from: 0).then((_) {
        if (mounted && widget.task.status == TaskStatus.completed) {
          widget.onCompletionAnimationEnd?.call();
        }
      });
    } else if (widget.task.status != TaskStatus.completed) {
      _reward.reset();
    }
  }

  @override
  void dispose() {
    _reward.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final done = t.status == TaskStatus.completed;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final palette = context.realm;
    final craft = context.craft;

    final isMain = t.questType == QuestType.main;
    final isSide = t.questType == QuestType.side;
    final isDaily = t.questType == QuestType.daily;

    // Distinct handcrafted material per Quest Type matching references 1 & 3!
    final frameStyle = isMain
        ? RpgCraftStyle.royalScroll
        : isSide
            ? RpgCraftStyle.bountyParchment
            : RpgCraftStyle.indigoRope;

    // High-contrast ink tailored to the card's material surface & active realm
    final onBountyDarkInk = isSide && craft.isLight;
    final titleColor = done
        ? (isSide && !craft.isLight
            ? const Color(0xFFD5C5AE)
            : palette.textMuted)
        : onBountyDarkInk
            ? const Color(0xFF28180A)
            : isSide
                ? const Color(0xFFFFFAF0)
                : palette.textBright;
    final mutedColor = onBountyDarkInk
        ? const Color(0xFF5D4227)
        : isSide
            ? const Color(0xFFEBDCC4)
            : palette.textMuted;
    final accent = isMain
        ? palette.accent
        : onBountyDarkInk
            ? const Color(0xFF195E7A)
            : isSide
                ? const Color(0xFFFFE599)
                : palette.secondary;
    final goldInk = onBountyDarkInk
        ? const Color(0xFF7D4E0B)
        : isSide
            ? const Color(0xFFFFDE7A)
            : palette.accent;

    final titleShadows = isSide && !craft.isLight
        ? const [Shadow(color: Colors.black54, offset: Offset(0, 1.5))]
        : null;

    final titleText = Text(t.title,
        maxLines: widget.compact ? 2 : 3,
        overflow: TextOverflow.ellipsis,
        style: PixelFonts.body(size: 18, color: titleColor).copyWith(
            fontWeight: FontWeight.w800,
            shadows: titleShadows,
            decoration: done ? TextDecoration.lineThrough : TextDecoration.none,
            decorationColor: palette.positive,
            decorationThickness: 2));

    final title = t.hasProgressTracking
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            titleText,
            const SizedBox(height: 8),
            Text(t.progressLabel,
                style: PixelFonts.body(size: 15, color: accent)),
            const SizedBox(height: 6),
            Semantics(
                label: t.isMilestone
                    ? 'Milestone completion'
                    : 'Quantity progress',
                value: t.isMilestone
                    ? t.progressLabel
                    : '${(t.fraction * 100).round()} percent',
                child: ExcludeSemantics(
                    child: RpgCraftProgressBar(
                        value: t.fraction,
                        fillColor: accent,
                        height: 11,
                        segments: 16))),
            const SizedBox(height: 8),
          ])
        : titleText;

    final check = IconButton(
        tooltip: t.hasProgressTracking
            ? 'View progress for ${t.title}'
            : done
                ? 'Reopen ${t.title}'
                : 'Complete ${t.title}',
        onPressed: widget.busy ? null : widget.onToggle,
        icon: t.hasProgressTracking
            ? (t.isTimerDriven
                ? const RpgIcon('timer', size: 28)
                : const RpgIcon('plus', size: 26))
            : AnimatedSwitcher(
                duration: Duration(milliseconds: reduce ? 0 : 280),
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: a, child: child),
                child: Container(
                    key: ValueKey(done),
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                        color: done
                            ? craft.emeraldMid
                            : isSide
                                ? craft.bountyDark
                                : craft.woodDark,
                        border: Border.all(
                            color: done ? craft.emeraldLight : craft.goldMid,
                            width: 2),
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: [
                          BoxShadow(
                            color: craft.outline.withValues(alpha: 0.7),
                            offset: const Offset(0, 1.5),
                          ),
                        ]),
                    child: done
                        ? PixelIcon(Icons.check,
                            color: craft.ctaText, size: 22)
                        : null)));

    final innerPadding = isMain
        ? const EdgeInsets.fromLTRB(18, 22, 18, 22)
        : isSide
            ? const EdgeInsets.fromLTRB(16, 18, 14, 16)
            : const EdgeInsets.fromLTRB(16, 14, 14, 14);

    return RpgCraftFrame(
        style: frameStyle,
        withVines: isDaily,
        hangingVines: isDaily,
        backgroundOverride:
            done && !isSide ? palette.bgCardDark : null,
        padding: EdgeInsets.zero,
        child: Stack(children: [
          InkWell(
              onTap: widget.onDetails,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                  padding: innerPadding,
                  child: !widget.compact
                      ? Row(children: [
                          RpgIcon(t.questType.name, size: 32),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                title,
                                const SizedBox(height: 3),
                                if ((t.description ?? '').isNotEmpty)
                                  Text(t.description!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: PixelFonts.body(
                                          size: 15, color: mutedColor)),
                                if (isDaily &&
                                    t.dailyReminderMinute != null) ...[
                                  const SizedBox(height: 5),
                                  Text('Reminder ${dailyReminderLabel(t)}',
                                      style: PixelFonts.body(
                                          size: 15, color: goldInk)),
                                ],
                                const SizedBox(height: 2),
                                Text('+${questXp(t)} XP',
                                    style: PixelFonts.body(
                                        size: 15, color: accent)),
                              ])),
                          check,
                        ])
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                              if (isMain) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('MAIN MISSION',
                                        style: PixelFonts.label(
                                            size: 13.5, color: goldInk)),
                                    const RpgIcon('main', size: 22),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if ((t.goalTitle ?? '').isNotEmpty) ...[
                                  Text(t.goalTitle!,
                                      style: PixelFonts.body(
                                          size: 14, color: mutedColor)),
                                  const SizedBox(height: 10),
                                ],
                              ],
                              Row(children: [
                                RpgIcon(t.questType.name, size: 32),
                                const SizedBox(width: 8),
                                Expanded(child: title),
                                check
                              ]),
                              const SizedBox(height: 12),
                              if ((t.description ?? '').isNotEmpty) ...[
                                Text(t.description!,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: PixelFonts.body(
                                        size: 15, color: mutedColor)),
                                const SizedBox(height: 12),
                              ],
                              Text(questDeadline(t),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: PixelFonts.body(
                                      size: 15, color: goldInk)),
                              Row(children: [
                                Expanded(
                                    child: Text('+${questXp(t)} XP',
                                        style: PixelFonts.body(
                                            size: 15, color: accent))),
                                PixelIcon(
                                    t.hasProgressTracking
                                        ? Icons.arrow_forward
                                        : widget.expanded
                                            ? Icons.expand_less
                                            : Icons.expand_more,
                                    size: 20,
                                    color: goldInk)
                              ]),
                              if (isMain) ...[
                                const SizedBox(height: 10),
                                Text(
                                    t.hasProgressTracking
                                        ? 'View mission progress →'
                                        : 'View mission details →',
                                    style: PixelFonts.body(
                                        size: 14, color: goldInk)),
                              ],
                            ]))),
          Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: IgnorePointer(
                  child: AnimatedBuilder(
                      animation: _reward,
                      builder: (context, _) => Opacity(
                          opacity: _reward.isAnimating
                              ? (reduce ? 1 : (1 - _reward.value).clamp(0, 1))
                              : 0,
                          child: Transform.translate(
                              offset:
                                  Offset(0, reduce ? 0 : -24 * _reward.value),
                              child: Container(
                                  padding: const EdgeInsets.all(6),
                                  color: palette.bgCanvas,
                                  child: Text('+${questXp(t)} XP',
                                      textAlign: TextAlign.center,
                                      style: PixelFonts.body(
                                          size: 17,
                                          color: palette.positive)))))))),
        ]));
  }
}

class AnimatedDashboardBar extends StatelessWidget {
  final double value, height;
  final Color fillColor, emptyColor;
  final int segments;
  const AnimatedDashboardBar(
      {super.key,
      required this.value,
      required this.fillColor,
      this.emptyColor = const Color(0xFF2a2a3e),
      this.height = 14,
      this.segments = 20});
  @override
  Widget build(BuildContext context) => PixelProgressBar(
      value: value,
      fillColor: fillColor,
      emptyColor: emptyColor,
      height: height,
      segments: segments);
}
