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
    final accent = t.questType == QuestType.main
        ? palette.accent
        : palette.secondary;
    final isSideParchment = t.questType == QuestType.side;
    final cardTitleColor = isSideParchment
        ? (done ? const Color(0xFF543C24) : const Color(0xFFFFFAF0))
        : (done ? palette.textMuted : palette.textBright);
    final cardMutedColor = isSideParchment
        ? const Color(0xFF3A2715)
        : palette.textMuted;
    final titleText = Text(t.title,
        maxLines: widget.compact ? 2 : 3,
        overflow: TextOverflow.ellipsis,
        style: PixelFonts.body(
                size: 18,
                color: cardTitleColor)
            .copyWith(
                fontWeight: FontWeight.w700,
                shadows: isSideParchment && !done
                    ? const [
                        Shadow(
                          color: Color(0xCC2A1A0C),
                          offset: Offset(0, 1.5),
                        ),
                      ]
                    : null,
                decoration:
                    done ? TextDecoration.lineThrough : TextDecoration.none,
                decorationColor: PixelColors.emerald,
                decorationThickness: 2));
    final title = t.hasProgressTracking
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            titleText,
            const SizedBox(height: 10),
            Text(t.progressLabel,
                style: PixelFonts.body(size: 16, color: accent)),
            const SizedBox(height: 8),
            Semantics(
                label: t.isMilestone
                    ? 'Milestone completion'
                    : 'Quantity progress',
                value: t.isMilestone
                    ? t.progressLabel
                    : '${(t.fraction * 100).round()} percent',
                child: ExcludeSemantics(
                    child: PixelProgressBar(
                        value: t.fraction, fillColor: accent, height: 10))),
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
            ? PixelIcon(t.isTimerDriven ? Icons.timer_outlined : Icons.add,
                color: PixelColors.gold, size: 28)
            : AnimatedSwitcher(
                duration: Duration(milliseconds: reduce ? 0 : 300),
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: a, child: child),
                child: Container(
                    key: ValueKey(done),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                        color: done ? PixelColors.emerald : palette.bgCanvas,
                        border: Border.all(
                            color: done
                                ? PixelColors.emerald
                                : palette.trimMuted,
                            width: 2),
                        borderRadius: BorderRadius.circular(2)),
                    child: done
                        ? PixelIcon(Icons.check,
                            color: palette.bgCanvas, size: 23)
                        : null)));
    final questTrim = done
        ? palette.positive.withValues(alpha: 0.72)
        : switch (t.questType) {
            QuestType.main => palette.border,
            QuestType.daily => Color.lerp(palette.positive, palette.border, 0.45)!,
            QuestType.side => Color.lerp(palette.secondary, palette.border, 0.45)!,
          };
    final questGem = done
        ? palette.positive
        : switch (t.questType) {
            QuestType.main => palette.accent,
            QuestType.daily => palette.positive,
            QuestType.side => palette.secondary,
          };
    final questStyle = switch (t.questType) {
      QuestType.main => RpgFrameStyle.panelMainScroll,
      QuestType.daily => RpgFrameStyle.panelDaily,
      QuestType.side => RpgFrameStyle.panelSide,
    };
    final innerPad = switch (t.questType) {
      QuestType.main => const EdgeInsets.fromLTRB(22, 26, 22, 26),
      QuestType.side => const EdgeInsets.fromLTRB(18, 22, 18, 18),
      QuestType.daily => const EdgeInsets.all(16),
    };
    return RpgFrame(
        style: questStyle,
        ornate: !done,
        trim: questTrim,
        gemColor: questGem,
        background: done ? palette.bgCardDark : palette.bgCard,
        padding: EdgeInsets.zero,
        child: Stack(children: [
          InkWell(
              onTap: widget.onDetails,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                  padding: innerPad,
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
                                          size: 16,
                                          color: cardMutedColor)),
                                if (t.questType == QuestType.daily &&
                                    t.dailyReminderMinute != null) ...[
                                  const SizedBox(height: 6),
                                  Text('Reminder ${dailyReminderLabel(t)}',
                                      style: PixelFonts.body(
                                          size: 16, color: PixelColors.gold)),
                                ],
                                Text('+${questXp(t)} XP',
                                    style: PixelFonts.body(
                                        size: 16, color: accent)),
                              ])),
                          check,
                        ])
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                              if (t.questType == QuestType.main) ...[
                                Text('MAIN MISSION',
                                    style: PixelFonts.label(
                                        color: PixelColors.gold)),
                                const SizedBox(height: 14),
                                if ((t.goalTitle ?? '').isNotEmpty) ...[
                                  Text(t.goalTitle!,
                                      style: PixelFonts.body(
                                          size: 14,
                                          color: PixelColors.textMuted)),
                                  const SizedBox(height: 10),
                                ],
                              ],
                              Row(children: [
                                RpgIcon(t.questType.name, size: 32),
                                const SizedBox(width: 8),
                                Expanded(child: title),
                                check
                              ]),
                              const SizedBox(height: 14),
                              if ((t.description ?? '').isNotEmpty) ...[
                                Text(t.description!,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: PixelFonts.body(
                                        size: 16,
                                        color: cardMutedColor)),
                                const SizedBox(height: 14),
                              ],
                              Text(questDeadline(t),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: PixelFonts.body(
                                      size: 16, color: cardMutedColor)),
                              Row(children: [
                                Expanded(
                                    child: Text('+${questXp(t)} XP',
                                        style: PixelFonts.body(
                                            size: 16, color: accent))),
                                PixelIcon(
                                    t.hasProgressTracking
                                        ? Icons.arrow_forward
                                        : widget.expanded
                                            ? Icons.expand_less
                                            : Icons.expand_more,
                                    size: 20,
                                    color: accent)
                              ]),
                              if (t.questType == QuestType.main) ...[
                                const SizedBox(height: 12),
                                Text(
                                    t.hasProgressTracking
                                        ? 'View mission progress →'
                                        : 'View mission details →',
                                    style: PixelFonts.body(
                                        size: 14, color: PixelColors.gold)),
                              ],
                            ]))),
          Positioned(
              left: 8,
              right: 8,
              bottom: 8,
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
                                  color: PixelColors.bgCanvas,
                                  child: Text('+${questXp(t)} XP',
                                      textAlign: TextAlign.center,
                                      style: PixelFonts.body(
                                          size: 17,
                                          color: PixelColors.emerald)))))))),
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
