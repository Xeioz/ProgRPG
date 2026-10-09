import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../theme/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

int questXp(Task t) => t.priority == TaskPriority.high
    ? 150
    : t.priority == TaskPriority.low
        ? 30
        : 75;
int questGold(Task t) => t.priority == TaskPriority.high
    ? 300
    : t.priority == TaskPriority.low
        ? 50
        : 120;
String questDeadline(Task t) => t.questType == QuestType.daily
    ? 'Resets daily'
    : t.dueDate == null
        ? 'No deadline'
        : 'Due ${DateFormat('MMM d • h:mm a').format(t.dueDate!.toLocal())}';

class DashboardQuestCard extends StatefulWidget {
  final Task task;
  final bool compact, expanded, busy;
  final VoidCallback onDetails, onToggle;
  const DashboardQuestCard(
      {super.key,
      required this.task,
      required this.onDetails,
      required this.onToggle,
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
      _reward.forward(from: 0);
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
    final accent = t.questType == QuestType.main
        ? PixelColors.gold
        : PixelColors.xpBlueBright;
    final title = Text(t.title,
        maxLines: widget.compact ? 2 : 3,
        overflow: TextOverflow.ellipsis,
        style: PixelFonts.label(
                size: 8,
                color: done ? PixelColors.textMuted : PixelColors.textBright)
            .copyWith(
                decoration:
                    done ? TextDecoration.lineThrough : TextDecoration.none,
                decorationColor: PixelColors.emerald,
                decorationThickness: 2));
    final check = IconButton(
        tooltip: done ? 'Reopen ${t.title}' : 'Complete ${t.title}',
        onPressed: widget.busy ? null : widget.onToggle,
        icon: AnimatedSwitcher(
            duration: Duration(milliseconds: reduce ? 0 : 300),
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: child),
            child: Icon(done ? Icons.check_box : Icons.check_box_outline_blank,
                key: ValueKey(done),
                color: done ? PixelColors.emerald : PixelColors.textMuted,
                size: 30)));
    return AnimatedContainer(
        duration: Duration(milliseconds: reduce ? 0 : 350),
        decoration: BoxDecoration(
            color: done ? PixelColors.bgCanvas : PixelColors.bgCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: done ? PixelColors.emerald : accent, width: 1.5)),
        child: Stack(children: [
          InkWell(
              onTap: widget.onDetails,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: !widget.compact
                      ? Row(children: [
                          Icon(Icons.auto_awesome, color: accent, size: 26),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                title,
                                const SizedBox(height: 5),
                                if ((t.description ?? '').isNotEmpty)
                                  Text(t.description!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: PixelFonts.body(
                                          size: 17,
                                          color: PixelColors.textMuted)),
                                Text('+${questXp(t)} XP • +${questGold(t)} G',
                                    style: PixelFonts.body(
                                        size: 18, color: accent)),
                              ])),
                          check,
                        ])
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                              Row(children: [Expanded(child: title), check]),
                              if (!widget.compact &&
                                  (t.description ?? '').isNotEmpty)
                                Text(t.description!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PixelFonts.body(
                                        size: 18,
                                        color: PixelColors.textMuted)),
                              Text(questDeadline(t),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: PixelFonts.body(
                                      size: 17, color: PixelColors.textMuted)),
                              Row(children: [
                                Expanded(
                                    child: Text(
                                        '+${questXp(t)} XP • +${questGold(t)} G',
                                        style: PixelFonts.body(
                                            size: 18, color: accent))),
                                Icon(
                                    widget.expanded
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                    size: 20,
                                    color: accent)
                              ]),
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
                                  child: Text(
                                      '+${questXp(t)} XP • +${questGold(t)} gold',
                                      textAlign: TextAlign.center,
                                      style: PixelFonts.body(
                                          size: 21,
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
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
      tween: Tween(begin: value, end: value),
      duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 400),
      builder: (context, v, _) => PixelProgressBar(
          value: v,
          fillColor: fillColor,
          emptyColor: emptyColor,
          height: height,
          segments: segments));
}
