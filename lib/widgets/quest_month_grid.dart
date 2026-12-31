import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../theme/pixel_theme.dart';
import 'pixel/craft/rpg_craft.dart';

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

enum _DayMagicState { normal, due, completed, overdue }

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
  late final AnimationController _magic = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  bool _animating = false;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  bool get _hasAnyMagic => widget.quests.isNotEmpty;

  void _syncMagic(BuildContext context) {
    final shouldRun = _hasAnyMagic &&
        !_inTest &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldRun == _animating) return;
    _animating = shouldRun;
    if (shouldRun) {
      _magic.repeat();
    } else {
      _magic.stop();
      _magic.value = 0;
    }
  }

  @override
  void dispose() {
    _magic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _syncMagic(context);
    final palette = context.realm;
    final craft = context.craft;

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
                              padding: const EdgeInsets.symmetric(vertical: 8),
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
                      mainAxisExtent: 46 +
                          MediaQuery.textScalerOf(context).scale(16) * 1.25 +
                          MediaQuery.textScalerOf(context).scale(14) * 1.20,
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

                      final state = overdue > 0
                          ? _DayMagicState.overdue
                          : allCompleted
                              ? _DayMagicState.completed
                              : (hasPending || burning)
                                  ? _DayMagicState.due
                                  : _DayMagicState.normal;

                      final dayColor = switch (state) {
                        _DayMagicState.overdue => const Color(0xFFFFECEE),
                        _DayMagicState.completed => craft.isLight
                            ? const Color(0xFF0E5E54)
                            : const Color(0xFFE8FFF8),
                        _DayMagicState.due => craft.isLight
                            ? const Color(0xFF3E2204)
                            : const Color(0xFFFFF4CC),
                        _DayMagicState.normal => isToday
                            ? palette.secondary
                            : palette.textBright,
                      };

                      Widget buildTile(double phase) => Stack(
                            clipBehavior: Clip.none,
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(
                                painter: _MagicCalendarTilePainter(
                                  craft: craft,
                                  palette: palette,
                                  state: state,
                                  chosen: chosen,
                                  isToday: isToday,
                                  phase: phase,
                                  seed: day.day,
                                ),
                              ),
                              Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${day.day}',
                                      style: PixelFonts.label(
                                        size: 14,
                                        color: dayColor,
                                      ).copyWith(
                                        fontWeight: FontWeight.w800,
                                        shadows: craft.isLight &&
                                                state != _DayMagicState.overdue
                                            ? null
                                            : const [
                                                Shadow(
                                                  color: Colors.black87,
                                                  offset: Offset(0, 1.2),
                                                ),
                                              ],
                                      ),
                                    ),
                                    if (items.isNotEmpty && !allCompleted) ...[
                                      const SizedBox(height: 2),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (main > 0)
                                            Container(
                                              width: 5,
                                              height: 5,
                                              color: state ==
                                                      _DayMagicState.overdue
                                                  ? const Color(0xFFFFC166)
                                                  : craft.goldGlow,
                                            ),
                                          if (side > 0)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  left: 2),
                                              child: Container(
                                                width: 5,
                                                height: 5,
                                                color: palette.secondary,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          );

                      final decoratedCell = state != _DayMagicState.normal
                          ? RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _magic,
                                builder: (_, __) => buildTile(_magic.value),
                              ),
                            )
                          : RepaintBoundary(child: buildTile(0));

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
                                  padding: const EdgeInsets.all(3),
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

/// Renders living 16-bit RPG magic calendar tiles matching References #6 & #8:
/// - Normal: carved oak/vine framed realm tile with sapphire corner dots
/// - Due: glowing golden aura + animated pixel sparkles
/// - Completed: glowing cyan-emerald runic magic circle + floating pixel leaves
/// - Overdue: deep crimson frame + pulsing red warning orb
class _MagicCalendarTilePainter extends CustomPainter {
  final RpgCraftPalette craft;
  final RealmPalette palette;
  final _DayMagicState state;
  final bool chosen;
  final bool isToday;
  final double phase;
  final int seed;

  const _MagicCalendarTilePainter({
    required this.craft,
    required this.palette,
    required this.state,
    required this.chosen,
    required this.isToday,
    required this.phase,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pulse = 0.5 + 0.5 * math.sin((phase * 2 + seed * 0.17) * math.pi);

    // 1. Living outer magic glow aura (for Due / Completed / Overdue / Selected)
    if (state == _DayMagicState.due) {
      final glow = Paint()
        ..color = craft.activeGoldGlow.withValues(alpha: 0.28 + pulse * 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(1, 1, w - 2, h - 2), const Radius.circular(5)),
        glow,
      );
    } else if (state == _DayMagicState.completed) {
      final runicColor =
          craft.isLight ? const Color(0xFF1AA68D) : const Color(0xFF4AF2C5);
      final glow = Paint()
        ..color = runicColor.withValues(alpha: 0.24 + pulse * 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawCircle(
        Offset(w / 2, h / 2),
        math.min(w, h) * 0.48,
        glow,
      );
    } else if (state == _DayMagicState.overdue) {
      final glow = Paint()
        ..color = const Color(0xFFFF3855).withValues(alpha: 0.28 + pulse * 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(1, 1, w - 2, h - 2), const Radius.circular(5)),
        glow,
      );
    }

    // 2. Crisp pixel-grid tile frame
    final pc = PixelCanvas(canvas, px: 2.0);
    final cols = pc.cols(w);
    final rows = pc.rows(h);
    if (cols < 10 || rows < 10) return;

    final Color bgColor;
    final Color rimMid;
    final Color rimBright;
    final Color rimDark;

    switch (state) {
      case _DayMagicState.overdue:
        bgColor = craft.crimsonMid;
        rimMid = const Color(0xFFD93045);
        rimBright = const Color(0xFFFF6E7E);
        rimDark = craft.crimsonDark;
      case _DayMagicState.due:
        bgColor = craft.isLight
            ? const Color(0xFFFBE6AF)
            : Color.lerp(craft.cardIndigo, craft.activeGoldBottom, 0.35)!;
        rimMid = craft.activeGoldMid;
        rimBright = craft.activeGoldBorder;
        rimDark = craft.activeGoldBottom;
      case _DayMagicState.completed:
        bgColor = craft.isLight
            ? const Color(0xFFDFF7F0)
            : Color.lerp(craft.cardIndigo, const Color(0xFF155E54), 0.35)!;
        rimMid = craft.vineMid;
        rimBright = craft.vineBright;
        rimDark = craft.vineDark;
      case _DayMagicState.normal:
        bgColor = chosen
            ? Color.lerp(craft.cardIndigo, palette.accent, 0.22)!
            : craft.cardIndigo;
        rimMid = chosen
            ? craft.goldBright
            : isToday
                ? palette.secondary
                : craft.goldMid;
        rimBright = chosen ? craft.goldGlow : craft.goldBright;
        rimDark = craft.goldShadow;
    }

    // Outer pixel outline + richer medieval oak/gold bevel frame
    pc.fill(1, 0, cols - 2, rows, craft.outline);
    pc.fill(0, 1, cols, rows - 2, craft.outline);
    pc.fill(1, 1, cols - 2, rows - 2, rimMid);
    pc.fill(2, 1, cols - 4, 1, rimBright);
    pc.fill(2, rows - 2, cols - 4, 1, rimDark);
    pc.fill(1, 2, 1, rows - 4, rimBright);
    pc.fill(cols - 2, 2, 1, rows - 4, rimDark);
    pc.fill(2, 2, cols - 4, rows - 4, bgColor);
    // Subtle inner bevel shadow for recessed depth
    pc.fill(2, 2, cols - 4, 1, Colors.black.withValues(alpha: 0.28));

    // Medieval corner clasps, sapphire gem dots & small pixel vine leaves
    if (state == _DayMagicState.normal || state == _DayMagicState.due) {
      final gem = state == _DayMagicState.due ? craft.goldGlow : craft.gemBright;
      final gemLow = state == _DayMagicState.due ? craft.activeGoldBorder : craft.gemMid;
      // 3x3 tiny corner clasps with centered gem dot
      void miniCorner(int cx, int cy, Color g) {
        pc.fill(cx, cy, 3, 3, craft.goldDark);
        pc.dot(cx + 1, cy + 1, g);
      }

      miniCorner(0, 0, gem);
      miniCorner(cols - 3, 0, gem);
      miniCorner(0, rows - 3, gemLow);
      miniCorner(cols - 3, rows - 3, gemLow);

      // Small medieval green pixel vines hugging top & bottom rails on normal tiles
      if (state == _DayMagicState.normal && cols >= 14 && rows >= 18) {
        pc.dot(3, 1, craft.vineDark);
        pc.dot(4, 0, craft.vineBright);
        pc.dot(5, 1, craft.vineMid);
        pc.dot(cols - 4, 1, craft.vineDark);
        pc.dot(cols - 5, 0, craft.vineBright);
        pc.dot(cols - 6, 1, craft.vineMid);

        pc.dot(1, rows ~/ 2 - 1, craft.vineMid);
        pc.dot(0, rows ~/ 2, craft.vineBright);
        pc.dot(1, rows ~/ 2 + 1, craft.vineDark);
        pc.dot(cols - 2, rows ~/ 2 - 1, craft.vineMid);
        pc.dot(cols - 1, rows ~/ 2, craft.vineBright);
        pc.dot(cols - 2, rows ~/ 2 + 1, craft.vineDark);
      }
    }

    // 3. State-specific living magical overlays (matching Reference #8!)
    if (state == _DayMagicState.completed) {
      // Glowing cyan-emerald runic magic circle around the completed day!
      final center = Offset(w / 2, h / 2);
      final radius = math.min(w, h) * 0.44;
      final runeColor =
          craft.isLight ? const Color(0xFF149E86) : const Color(0xFF5AF7CE);
      final ringPaint = Paint()
        ..color = runeColor.withValues(alpha: 0.78 + pulse * 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, radius, ringPaint);
      // Rotating 8-point runic ticks around the circle
      final tickPaint = Paint()
        ..color = runeColor
        ..isAntiAlias = false;
      for (int i = 0; i < 8; i++) {
        final angle = (i * math.pi / 4) + phase * math.pi * 0.5;
        final rx = center.dx + math.cos(angle) * (radius + 1.5);
        final ry = center.dy + math.sin(angle) * (radius + 1.5);
        canvas.drawRect(Rect.fromCenter(center: Offset(rx, ry), width: 2.5, height: 2.5), tickPaint);
      }
      // Floating crisp emerald leaves on top-right & bottom-left
      pc.dot(cols - 2, 0, craft.vineBright);
      pc.dot(cols - 1, 1, craft.vineMid);
      pc.dot(1, rows - 1, craft.vineBright);
      pc.dot(0, rows - 2, craft.vineMid);
    } else if (state == _DayMagicState.due) {
      // Drifting golden sparkle pixels around due days
      final sp = Paint()
        ..color = craft.goldGlow.withValues(alpha: 0.65 + pulse * 0.35)
        ..isAntiAlias = false;
      canvas.drawRect(Rect.fromLTWH(w - 5, -1, 3, 3), sp);
      canvas.drawRect(Rect.fromLTWH(2, h - 4, 3, 3), sp);
      canvas.drawRect(Rect.fromLTWH(w * 0.5 - 1, -2, 2.5, 2.5), sp);
    } else if (state == _DayMagicState.overdue) {
      // Pulsing glowing crimson warning orb at top-right corner!
      final orbCenter = Offset(w - 6, 6);
      canvas.drawCircle(
        orbCenter,
        5.5 + pulse * 1.5,
        Paint()
          ..color = const Color(0xFFFF304F).withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        orbCenter,
        3.5,
        Paint()..color = const Color(0xFFFF526B),
      );
      canvas.drawCircle(
        orbCenter + const Offset(-0.8, -0.8),
        1.4,
        Paint()..color = const Color(0xFFFFF0D8),
      );
    }

    // Crisp selection highlight outline when user taps a day
    if (chosen) {
      canvas.drawRect(
        Rect.fromLTWH(0.5, 0.5, w - 1, h - 1),
        Paint()
          ..color = palette.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MagicCalendarTilePainter old) =>
      old.craft != craft ||
      old.state != state ||
      old.chosen != chosen ||
      old.isToday != isToday ||
      old.phase != phase;
}
