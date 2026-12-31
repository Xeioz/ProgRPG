import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../theme/pixel_theme.dart';

bool sameCalendarDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

List<DateTime?> monthCells(DateTime month) {
  final first = DateTime(month.year, month.month),
      count = DateTime(month.year, month.month + 1, 0).day;
  final leading = first.weekday - 1,
      length = ((leading + count) / 7).ceil() * 7;
  return List.generate(
      length,
      (i) => i < leading || i >= leading + count
          ? null
          : DateTime(month.year, month.month, i - leading + 1));
}

/// Returns true when a pending quest is overdue or due within the next 48 hours.
bool isBurningDeadline(Task t, DateTime now) {
  if (t.status != TaskStatus.pending || t.dueDate == null) return false;
  final diff = t.dueDate!.difference(now);
  return diff.inHours <= 48;
}

class QuestMonthGrid extends StatefulWidget {
  final DateTime month, selected, today;
  final List<Task> quests;
  final ValueChanged<DateTime> onSelect;

  const QuestMonthGrid({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.quests,
    required this.onSelect,
  });

  @override
  State<QuestMonthGrid> createState() => _QuestMonthGridState();
}

class _QuestMonthGridState extends State<QuestMonthGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flame = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _animating = false;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  bool get _hasAnyBurning =>
      widget.quests.any((t) => isBurningDeadline(t, widget.today));

  void _syncFlame(BuildContext context) {
    final shouldRun = _hasAnyBurning &&
        !_inTest &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldRun == _animating) return;
    _animating = shouldRun;
    if (shouldRun) {
      _flame.repeat();
    } else {
      _flame.stop();
      _flame.value = 0;
    }
  }

  @override
  void dispose() {
    _flame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _syncFlame(context);
    final palette = context.realm;

    return LayoutBuilder(builder: (context, constraints) {
      final large = MediaQuery.textScalerOf(context).scale(14) > 22;
      final width = math.max(constraints.maxWidth, large ? 420.0 : 336.0);
      final days = monthCells(widget.month);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (width > constraints.maxWidth) ...[
            const Text('Swipe the calendar sideways for more room.'),
            const SizedBox(height: 12)
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              child: Column(
                children: [
                  Row(children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Semantics(
                          label: const [
                            'Monday',
                            'Tuesday',
                            'Wednesday',
                            'Thursday',
                            'Friday',
                            'Saturday',
                            'Sunday'
                          ][i],
                          child: ExcludeSemantics(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                                textAlign: TextAlign.center,
                                style:
                                    PixelFonts.label(color: palette.textMuted),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ]),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: days.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisExtent: 44 +
                          MediaQuery.textScalerOf(context).scale(16) * 1.35 +
                          MediaQuery.textScalerOf(context).scale(14) * 1.35,
                    ),
                    itemBuilder: (context, index) {
                      final day = days[index];
                      if (day == null) return const SizedBox.shrink();

                      final items = widget.quests
                          .where((t) =>
                              sameCalendarDay(t.dueDate!.toLocal(), day))
                          .toList();
                      final main = items
                          .where((t) => t.questType == QuestType.main)
                          .length;
                      final side = items.length - main;
                      final overdue = items
                          .where((t) =>
                              t.status == TaskStatus.pending &&
                              t.dueDate!.isBefore(widget.today))
                          .length;
                      final burning = items
                          .any((t) => isBurningDeadline(t, widget.today));
                      final allCompleted = items.isNotEmpty &&
                          items.every((t) => t.status == TaskStatus.completed);
                      final hasPending = items
                          .any((t) => t.status == TaskStatus.pending);
                      final chosen = sameCalendarDay(day, widget.selected);
                      final isToday = sameCalendarDay(day, widget.today);

                      // Exact 16-bit day tile artwork matching Quest Calendar reference:
                      // - Overdue / burning deadline -> glowing crimson frame + red alert orb
                      // - Upcoming due / selected -> glowing golden fire aura frame
                      // - Completed day -> glowing cyan-emerald rune ring with leaves
                      // - Normal day -> carved bronze & green vine frame
                      final tileAsset = (overdue > 0 || burning)
                          ? 'assets/ui/cal_day_overdue.png'
                          : allCompleted
                              ? 'assets/ui/cal_day_done.png'
                              : (chosen || hasPending || isToday)
                                  ? 'assets/ui/cal_day_due.png'
                                  : 'assets/ui/cal_day_normal.png';

                      final numColor = (overdue > 0 || burning)
                          ? const Color(0xFFFFDFD8)
                          : allCompleted
                              ? const Color(0xFFD8FFF4)
                              : (chosen || hasPending || isToday)
                                  ? const Color(0xFFFFF0C2)
                                  : const Color(0xFFF3EFE6);

                      final cellCard = Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Image.asset(
                                tileAsset,
                                fit: BoxFit.fill,
                                filterQuality: FilterQuality.none,
                                gaplessPlayback: true,
                                errorBuilder: (_, __, ___) => DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: palette.bgCard,
                                    border: Border.all(
                                      color: palette.border,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 6,
                              horizontal: 4,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${day.day}',
                                  style: PixelFonts.label(
                                    size: 14,
                                    color: numColor,
                                  ).copyWith(
                                    shadows: const [
                                      Shadow(
                                        color: Color(0xCC0D0A14),
                                        offset: Offset(0, 1.5),
                                      ),
                                    ],
                                  ),
                                ),
                                if (items.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (allCompleted)
                                        const Text(
                                          '✓',
                                          style: TextStyle(
                                            fontFamily: 'Monocraft',
                                            fontSize: 11,
                                            color: Color(0xFF7BFFCD),
                                          ),
                                        )
                                      else ...[
                                        if (main > 0)
                                          Container(
                                            width: 5,
                                            height: 5,
                                            color: burning
                                                ? const Color(0xFFFF6B6B)
                                                : const Color(0xFFFFD466),
                                          ),
                                        if (side > 0)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                left: 2),
                                            child: Container(
                                              width: 5,
                                              height: 5,
                                              color: const Color(0xFF66D8EE),
                                            ),
                                          ),
                                        const SizedBox(width: 2),
                                        Text(
                                          items.length > 9
                                              ? '9+'
                                              : '${items.length}',
                                          style: PixelFonts.label(
                                            size: 11,
                                            color: burning
                                                ? const Color(0xFFFFB86B)
                                                : const Color(0xFFFFE599),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );

                      final decoratedCell = burning
                          ? RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _flame,
                                child: cellCard,
                                builder: (_, child) => Stack(
                                  clipBehavior: Clip.none,
                                  fit: StackFit.expand,
                                  children: [
                                    child!,
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: CustomPaint(
                                          painter: _BurningDeadlinePainter(
                                            t: _flame.value,
                                            seed: day.day,
                                            overdue: overdue > 0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : cellCard;

                      return Semantics(
                        button: true,
                        onTap: () => widget.onSelect(day),
                        selected: chosen,
                        label:
                            '${DateFormat.yMMMMd().format(day)}${isToday ? ', today' : ''}, $main Main quests, $side Side quests${overdue > 0 ? ', $overdue overdue' : burning ? ', deadline soon' : ''}',
                        child: Tooltip(
                          message:
                              '${DateFormat.yMMMMd().format(day)}: $main Main, $side Side${burning ? ' (urgent!)' : ''}',
                          child: ExcludeSemantics(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: ValueKey(
                                  'calendar-day-${day.year}-${day.month}-${day.day}',
                                ),
                                onTap: () => widget.onSelect(day),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: decoratedCell,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// Crisp pixel-art flame tongues & rising sparks along urgent deadline tiles.
class _BurningDeadlinePainter extends CustomPainter {
  final double t;
  final int seed;
  final bool overdue;

  const _BurningDeadlinePainter({
    required this.t,
    required this.seed,
    required this.overdue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final w = size.width;
    final h = size.height;
    const px = 3.0;

    // Flickering flame tongues licking up from top rim
    final baseColor =
        overdue ? const Color(0xFFFF3B5C) : const Color(0xFFFF7A1A);
    const hotColor = Color(0xFFFFD166);

    for (var i = 0; i < 4; i++) {
      final phase = (t * 2 + (seed + i) * 0.37) % 1.0;
      final flicker = 0.5 + 0.5 * math.sin(phase * math.pi * 2);
      final x = 5.0 + i * ((w - 13.0) / 3.0);
      final flameH = px * (1.0 + flicker * 1.4);
      p.color = baseColor.withValues(alpha: 0.72 + flicker * 0.25);
      canvas.drawRect(Rect.fromLTWH(x, 1.0 - flameH * 0.6, px, flameH), p);
      p.color = hotColor.withValues(alpha: 0.70 + flicker * 0.30);
      canvas.drawRect(Rect.fromLTWH(x, 1.0 - px * 0.4, px, px), p);
    }

    // 2 rising ember sparks drifting upward
    for (var i = 0; i < 2; i++) {
      final phase = (t + i * 0.5 + seed * 0.13) % 1.0;
      final alpha = (1.0 - phase).clamp(0.0, 1.0);
      final x = w * (0.28 + i * 0.44) + math.sin(phase * 6 + i) * 2.5;
      final y = 3.0 - phase * 10.0;
      p.color = hotColor.withValues(alpha: alpha);
      canvas.drawRect(Rect.fromLTWH(x, y, 2.5, 2.5), p);
    }

    // Subtle bottom warm ember glow line
    p.color = baseColor.withValues(alpha: 0.45 + 0.3 * math.sin(t * math.pi * 2));
    canvas.drawRect(Rect.fromLTWH(6, h - 4, w - 12, 2.5), p);
  }

  @override
  bool shouldRepaint(covariant _BurningDeadlinePainter old) =>
      old.t != t || old.overdue != overdue;
}
