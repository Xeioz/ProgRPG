import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/realm_theme.dart';
import '../models/task.dart';
import '../theme/pixel_theme.dart';
import 'pixel/rpg_frame.dart';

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

class QuestMonthGrid extends StatelessWidget {
  final DateTime month, selected, today;
  final List<Task> quests;
  final ValueChanged<DateTime> onSelect;
  const QuestMonthGrid(
      {super.key,
      required this.month,
      required this.selected,
      required this.today,
      required this.quests,
      required this.onSelect});
  @override
  Widget
      build(BuildContext context) =>
          LayoutBuilder(builder: (context, constraints) {
            final large = MediaQuery.textScalerOf(context).scale(14) > 22;
            final width = math.max(constraints.maxWidth, large ? 420.0 : 336.0);
            final days = monthCells(month);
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
                          child: Column(children: [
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
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 12),
                                                child: Text(
                                                    const [
                                                      'M',
                                                      'T',
                                                      'W',
                                                      'T',
                                                      'F',
                                                      'S',
                                                      'S'
                                                    ][i],
                                                    textAlign: TextAlign.center,
                                                    style: PixelFonts.label(
                                                        color: PixelColors
                                                            .textMuted))))))
                            ]),
                            GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: days.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 7,
                                        mainAxisExtent: 40 +
                                            MediaQuery.textScalerOf(context)
                                                    .scale(16) *
                                                1.4 +
                                            MediaQuery.textScalerOf(context)
                                                    .scale(14) *
                                                1.4),
                                itemBuilder: (context, index) {
                                  final day = days[index];
                                  if (day == null) {
                                    return const SizedBox.shrink();
                                  }
                                  final items = quests
                                      .where((t) => sameCalendarDay(
                                          t.dueDate!.toLocal(), day))
                                      .toList();
                                  final main = items
                                          .where((t) =>
                                              t.questType == QuestType.main)
                                          .length,
                                      side = items.length - main;
                                  final overdue = items
                                      .where((t) =>
                                          t.status == TaskStatus.pending &&
                                          t.dueDate!.isBefore(today))
                                      .length;
                                  final chosen = sameCalendarDay(day, selected),
                                      isToday = sameCalendarDay(day, today);
                                  return Semantics(
                                      button: true,
                                      onTap: () => onSelect(day),
                                      selected: chosen,
                                      label:
                                          '${DateFormat.yMMMMd().format(day)}${isToday ? ', today' : ''}, $main Main quests, $side Side quests${overdue > 0 ? ', $overdue overdue' : ''}',
                                      child: Tooltip(
                                          message:
                                              '${DateFormat.yMMMMd().format(day)}: $main Main, $side Side',
                                          child: ExcludeSemantics(
                                              child: Material(
                                                  color: Colors.transparent,
                                                  child: InkWell(
                                                      key: ValueKey(
                                                          'calendar-day-${day.year}-${day.month}-${day.day}'),
                                                      onTap: () =>
                                                          onSelect(day),
                                                      child: Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(2),
                                                          child: RpgFrame(
                                                              trim: chosen
                                                                  ? PixelColors
                                                                      .gold
                                                                  : isToday
                                                                      ? PixelColors
                                                                          .xpBlueBright
                                                                      : const Color(
                                                                          0xff51485d),
                                                              background: chosen
                                                                  ? Color.lerp(
                                                                      context.realm.bgCard,
                                                                      context.realm.accent,
                                                                      0.22)
                                                                  : context.realm.bgCard,
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      vertical:
                                                                          8,
                                                                      horizontal:
                                                                          2),
                                                              child: Column(
                                                                  mainAxisAlignment:
                                                                      MainAxisAlignment
                                                                          .center,
                                                                  children: [
                                                                    Text(
                                                                        '${day.day}',
                                                                        style: PixelFonts.label(
                                                                            color: isToday
                                                                                ? context.realm.secondary
                                                                                : context.realm.textBright)),
                                                                    if (items
                                                                        .isNotEmpty) ...[
                                                                      const SizedBox(
                                                                          height:
                                                                              6),
                                                                      Row(
                                                                          mainAxisSize:
                                                                              MainAxisSize.min,
                                                                          children: [
                                                                            if (main >
                                                                                0)
                                                                              Container(width: 5, height: 5, color: context.realm.accent),
                                                                            if (side >
                                                                                0)
                                                                              Padding(padding: const EdgeInsets.only(left: 3), child: Container(width: 5, height: 5, color: context.realm.secondary)),
                                                                            const SizedBox(width: 3),
                                                                            Text(items.length > 9 ? '9+' : '${items.length}',
                                                                                style: PixelFonts.label(size: 14, color: overdue > 0 ? PixelColors.fire : context.realm.textBright))
                                                                          ])
                                                                    ],
                                                                  ]))))))));
                                }),
                          ]))),
                ]);
          });
}
