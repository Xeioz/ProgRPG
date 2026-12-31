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

/// Visual state hierarchy for each calendar day tile, combining deadline
/// status, quest type (Main vs Side), and quest difficulty (Easy/Medium/Hard).
enum _DayTileVisual {
  normal,
  completed,
  easySide,
  easyMain,
  mediumSide,
  mediumMain,
  hardSide,
  hardMain,
  dueSoon,
  overdueTomb,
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
  late final AnimationController _magic = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  bool _animating = false;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  bool get _hasAnyAnimatedTile => widget.quests.isNotEmpty;

  void _syncMagic(BuildContext context) {
    final shouldRun = _hasAnyAnimatedTile &&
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

  int _priorityRank(TaskPriority p) => switch (p) {
        TaskPriority.high => 3,
        TaskPriority.medium => 2,
        TaskPriority.low => 1,
      };

  _DayTileVisual _resolveVisual({
    required List<Task> items,
    required int overdueCount,
    required bool hasBurning,
    required bool allCompleted,
  }) {
    if (overdueCount > 0) return _DayTileVisual.overdueTomb;
    if (hasBurning) return _DayTileVisual.dueSoon;
    if (allCompleted) return _DayTileVisual.completed;

    final pending = items.where((t) => t.status == TaskStatus.pending).toList();
    if (pending.isEmpty) return _DayTileVisual.normal;

    final hasMain = pending.any((t) => t.questType == QuestType.main);
    var maxRank = 1;
    for (final t in pending) {
      final r = _priorityRank(t.priority);
      if (r > maxRank) maxRank = r;
    }

    return switch ((hasMain, maxRank)) {
      (false, 1) => _DayTileVisual.easySide,
      (true, 1) => _DayTileVisual.easyMain,
      (false, 2) => _DayTileVisual.mediumSide,
      (true, 2) => _DayTileVisual.mediumMain,
      (false, _) => _DayTileVisual.hardSide,
      (true, _) => _DayTileVisual.hardMain,
    };
  }

  @override
  Widget build(BuildContext context) {
    _syncMagic(context);
    final palette = context.realm;
    final craft = context.craft;

    return LayoutBuilder(builder: (context, constraints) {
      final textScale14 = MediaQuery.textScalerOf(context).scale(14);
      final large = textScale14 > 22;
      final width = math.max(constraints.maxWidth, large ? 400.0 : 308.0);
      final cellWidth = width / 7;
      // Chunky medieval relic ratio (~1 : 1.18), expanding smoothly for large text
      final extraTextHeight = math.max(0.0, textScale14 - 14.0) * 1.9;
      final tileHeight = math.max(54.0, cellWidth * 1.18) + extraTextHeight;
      final days = monthCells(widget.month);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (width > constraints.maxWidth) ...[
            Text(
              'Swipe the calendar sideways for more room.',
              style: PixelFonts.body(size: 13, color: palette.textMuted),
            ),
            const SizedBox(height: 8),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: SizedBox(
              width: width,
              child: Column(
                children: [
                  // Anchored weekday strip inside the Chronicle board
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      color: craft.isLight
                          ? craft.woodWarm.withValues(alpha: 0.24)
                          : craft.cardIndigoDeep.withValues(alpha: 0.55),
                      border: Border(
                        top: BorderSide(
                          color: craft.goldDark.withValues(alpha: 0.4),
                          width: 1,
                        ),
                        bottom: BorderSide(
                          color: craft.goldDark.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(children: [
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
                              child: Text(
                                const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                                textAlign: TextAlign.center,
                                style: PixelFonts.label(
                                  size: 13,
                                  color: i >= 5
                                      ? craft.woodTextGold
                                      : palette.textMuted,
                                ).copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ),
                    ]),
                  ),
                  GridView.builder(
                    shrinkWrap: true,
                    clipBehavior: Clip.none,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: days.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisExtent: tileHeight,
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
                      final burningItems = items
                          .where((t) =>
                              t.status == TaskStatus.pending &&
                              !t.dueDate!.isBefore(widget.today) &&
                              isBurningDeadline(t, widget.today))
                          .toList();
                      final hasBurning = burningItems.isNotEmpty;
                      final hardBurning = burningItems
                          .any((t) => t.priority == TaskPriority.high);
                      final allCompleted = items.isNotEmpty &&
                          items.every((t) => t.status == TaskStatus.completed);
                      final chosen = sameCalendarDay(day, widget.selected);
                      final isToday = sameCalendarDay(day, widget.today);

                      final visual = _resolveVisual(
                        items: items,
                        overdueCount: overdue,
                        hasBurning: hasBurning,
                        allCompleted: allCompleted,
                      );

                      final dayColor = switch (visual) {
                        _DayTileVisual.overdueTomb => craft.isLight
                            ? const Color(0xFF3E3A36)
                            : const Color(0xFFC5C2CE),
                        _DayTileVisual.dueSoon => const Color(0xFFFFF2E6),
                        _DayTileVisual.completed => craft.isLight
                            ? const Color(0xFF0E5E54)
                            : const Color(0xFFE8FFF8),
                        _DayTileVisual.hardMain ||
                        _DayTileVisual.mediumMain ||
                        _DayTileVisual.easyMain =>
                          craft.isLight
                              ? const Color(0xFF382004)
                              : const Color(0xFFFFF4D2),
                        _DayTileVisual.hardSide => craft.isLight
                            ? const Color(0xFF281957)
                            : const Color(0xFFECE6FF),
                        _DayTileVisual.mediumSide ||
                        _DayTileVisual.easySide =>
                          craft.isLight
                              ? const Color(0xFF103A5C)
                              : const Color(0xFFE2F5FF),
                        _DayTileVisual.normal => isToday
                            ? (craft.isLight
                                ? const Color(0xFF7B4A08)
                                : craft.goldGlow)
                            : palette.textBright,
                      };

                      final needsAnimation = visual != _DayTileVisual.normal &&
                          visual != _DayTileVisual.easySide &&
                          visual != _DayTileVisual.easyMain;
                      final staticPhase = ((day.day * 37) % 100) / 100.0;

                      Widget buildTile(double phase) => Stack(
                            clipBehavior: Clip.none,
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(
                                painter: _RelicCalendarTilePainter(
                                  craft: craft,
                                  palette: palette,
                                  visual: visual,
                                  chosen: chosen,
                                  isToday: isToday,
                                  hardBurning: hardBurning,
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
                                        height: 1.0,
                                        fontWeight: FontWeight.w800,
                                        shadows: craft.isLight &&
                                                visual !=
                                                    _DayTileVisual.dueSoon
                                            ? null
                                            : const [
                                                Shadow(
                                                  color: Colors.black87,
                                                  offset: Offset(0, 1.5),
                                                ),
                                              ],
                                      ),
                                    ),
                                    if (items.isNotEmpty &&
                                        !allCompleted &&
                                        visual !=
                                            _DayTileVisual.overdueTomb) ...[
                                      const SizedBox(height: 3),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (main > 0)
                                            Container(
                                              width: 5,
                                              height: 5,
                                              decoration: BoxDecoration(
                                                color: visual ==
                                                        _DayTileVisual.dueSoon
                                                    ? const Color(0xFFFFD36B)
                                                    : craft.goldGlow,
                                                border: Border.all(
                                                  color: craft.outline,
                                                  width: 0.8,
                                                ),
                                              ),
                                            ),
                                          if (side > 0)
                                            Padding(
                                              padding: EdgeInsets.only(
                                                  left: main > 0 ? 2 : 0),
                                              child: Container(
                                                width: 5,
                                                height: 5,
                                                decoration: BoxDecoration(
                                                  color: visual ==
                                                          _DayTileVisual
                                                              .hardSide
                                                      ? const Color(0xFFB58CFF)
                                                      : palette.secondary,
                                                  border: Border.all(
                                                    color: craft.outline,
                                                    width: 0.8,
                                                  ),
                                                ),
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

                      final decoratedCell = needsAnimation && _animating
                          ? RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _magic,
                                builder: (_, __) => buildTile(_magic.value),
                              ),
                            )
                          : RepaintBoundary(child: buildTile(staticPhase));

                      return Semantics(
                        button: true,
                        onTap: () => widget.onSelect(day),
                        selected: chosen,
                        label:
                            '${DateFormat.yMMMMd().format(day)}${isToday ? ', today' : ''}, $main Main quests, $side Side quests${overdue > 0 ? ', $overdue overdue' : hasBurning ? ', deadline soon' : ''}',
                        child: Tooltip(
                          message:
                              '${DateFormat.yMMMMd().format(day)}: $main Main, $side Side${overdue > 0 ? ' (missed!)' : hasBurning ? ' (due soon!)' : ''}',
                          child: ExcludeSemantics(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: ValueKey(
                                  'calendar-day-${day.year}-${day.month}-${day.day}',
                                ),
                                onTap: () => widget.onSelect(day),
                                child: Padding(
                                  padding: const EdgeInsets.all(2.5),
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

/// Handcrafted 16-bit pixel-art relic calendar tile painter supporting:
/// - Normal: chamfered medieval oak-and-bronze plaque with sculpted arch vines
/// - Overdue: arched cracked dungeon tombstone with fracture cracks & mist wisps
/// - Due Soon: crimson-amber relic + animated flickering RED pixel flame particles
/// - Easy / Medium / Hard × Main vs Side: tiered highlights, sparkles, arcane
///   crystals, and royal crowned golden motes
/// - Completed: concentric double cyan-emerald runic circle + drifting pixel leaves
/// - Selected: stepped pixel corner-bracket halo hugging the chamfered silhouette
class _RelicCalendarTilePainter extends CustomPainter {
  final RpgCraftPalette craft;
  final RealmPalette palette;
  final _DayTileVisual visual;
  final bool chosen;
  final bool isToday;
  final bool hardBurning;
  final double phase;
  final int seed;

  const _RelicCalendarTilePainter({
    required this.craft,
    required this.palette,
    required this.visual,
    required this.chosen,
    required this.isToday,
    required this.hardBurning,
    required this.phase,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pulse = 0.5 + 0.5 * math.sin((phase * 2 + seed * 0.17) * math.pi);
    final pc = PixelCanvas(canvas, px: 2.0);
    final cols = pc.cols(w);
    final rows = pc.rows(h);
    if (cols < 12 || rows < 12) return;

    // 1. Subtle outer aura bloom (only for energetic magic states)
    _paintOuterAura(canvas, w, h, pulse);

    // 2. Base tile body: Cracked Tombstone vs Chamfered Medieval Relic Plaque
    if (visual == _DayTileVisual.overdueTomb) {
      _paintCrackedTombstone(pc, cols, rows, pulse);
    } else {
      _paintChamferedRelic(pc, cols, rows);
    }

    // 3. Living 16-bit pixel particles & overlays per state
    switch (visual) {
      case _DayTileVisual.dueSoon:
        _paintRedFlameParticles(pc, cols, rows);
      case _DayTileVisual.overdueTomb:
        _paintTombstoneWisps(pc, cols, rows, pulse);
      case _DayTileVisual.completed:
        _paintRunicCompletedSeal(canvas, pc, w, h, cols, rows, pulse);
      case _DayTileVisual.hardMain:
        _paintRoyalCrownAndMotes(pc, cols, rows, pulse);
      case _DayTileVisual.mediumMain:
        _paintSparkleStars(
          pc,
          cols,
          rows,
          pulse,
          primary: craft.goldGlow,
          secondary: craft.activeGoldBorder,
        );
      case _DayTileVisual.hardSide:
        _paintArcaneCrystalSurge(pc, cols, rows, pulse);
      case _DayTileVisual.mediumSide:
        _paintSparkleStars(
          pc,
          cols,
          rows,
          pulse,
          primary: const Color(0xFF9CE8FF),
          secondary: const Color(0xFF4FB8FF),
        );
      case _DayTileVisual.easyMain:
        _paintCleanRimGlint(pc, cols, rows, craft.goldGlow);
      case _DayTileVisual.easySide:
        _paintCleanRimGlint(
          pc,
          cols,
          rows,
          craft.isLight ? const Color(0xFF287DB5) : const Color(0xFF7CD4FF),
        );
      case _DayTileVisual.normal:
        if (isToday) {
          _paintTodayStarGlint(pc, cols, rows);
        }
    }

    // 4. Stepped pixel corner-bracket halo when user taps/selects this day
    if (chosen) {
      _paintSelectedBrackets(pc, cols, rows);
    }
  }

  void _paintOuterAura(Canvas canvas, double w, double h, double pulse) {
    final Color? auraColor = switch (visual) {
      _DayTileVisual.dueSoon =>
        const Color(0xFFFF382E).withValues(alpha: 0.30 + pulse * 0.18),
      _DayTileVisual.overdueTomb =>
        const Color(0xFF8C1F33).withValues(alpha: 0.16 + pulse * 0.08),
      _DayTileVisual.hardMain =>
        craft.activeGoldGlow.withValues(alpha: 0.34 + pulse * 0.20),
      _DayTileVisual.mediumMain =>
        craft.activeGoldGlow.withValues(alpha: 0.22 + pulse * 0.14),
      _DayTileVisual.hardSide =>
        const Color(0xFF7B5CFF).withValues(alpha: 0.30 + pulse * 0.18),
      _DayTileVisual.mediumSide =>
        const Color(0xFF3FA9F5).withValues(alpha: 0.20 + pulse * 0.14),
      _DayTileVisual.completed => (craft.isLight
              ? const Color(0xFF1AA68D)
              : const Color(0xFF4AF2C5))
          .withValues(alpha: 0.24 + pulse * 0.16),
      _ => null,
    };
    if (auraColor == null) return;

    // Fast GPU-friendly radial glow (zero offscreen MaskFilter.blur passes!)
    final center = Offset(w / 2, h / 2);
    final radius = math.max(w, h) * 0.66;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            auraColor,
            auraColor.withValues(alpha: auraColor.a * 0.45),
            auraColor.withValues(alpha: 0.0),
          ],
          stops: const [0.35, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  /// Chamfered octagonal medieval oak-and-bronze relic plaque with sculpted vines
  /// hugging the top and bottom arches (matching Reference #8!).
  void _paintChamferedRelic(PixelCanvas pc, int w, int h) {
    final Color rimDark;
    final Color rimMid;
    final Color rimBright;
    final Color wellBg;
    final Color vineDark;
    final Color vineMid;
    final Color vineBright;

    switch (visual) {
      case _DayTileVisual.dueSoon:
        rimDark = const Color(0xFF5C1418);
        rimMid = const Color(0xFFB52B28);
        rimBright = const Color(0xFFFF7A45);
        wellBg = craft.isLight
            ? const Color(0xFF5E1B1F)
            : Color.lerp(craft.cardIndigo, const Color(0xFF6B1418), 0.55)!;
        vineDark = const Color(0xFF6E1718);
        vineMid = const Color(0xFFC43726);
        vineBright = const Color(0xFFFF7E36);
      case _DayTileVisual.hardMain:
        rimDark = craft.goldShadow;
        rimMid = craft.activeGoldMid;
        rimBright = const Color(0xFFFFF3B0);
        wellBg = craft.isLight
            ? const Color(0xFFFBE9B8)
            : Color.lerp(craft.cardIndigo, const Color(0xFF5C3A08), 0.44)!;
        vineDark = craft.goldDark;
        vineMid = craft.activeGoldMid;
        vineBright = const Color(0xFFFFF5C2);
      case _DayTileVisual.mediumMain:
        rimDark = craft.goldShadow;
        rimMid = craft.goldBright;
        rimBright = craft.goldGlow;
        wellBg = craft.isLight
            ? const Color(0xFFFAF0CE)
            : Color.lerp(craft.cardIndigo, const Color(0xFF472F0A), 0.34)!;
        vineDark = craft.goldShadow;
        vineMid = craft.goldBright;
        vineBright = craft.goldGlow;
      case _DayTileVisual.easyMain:
        rimDark = craft.goldShadow;
        rimMid = craft.goldMid;
        rimBright = craft.goldGlow;
        wellBg = craft.isLight
            ? const Color(0xFFF8EED6)
            : Color.lerp(craft.cardIndigo, craft.goldDark, 0.22)!;
        vineDark = craft.vineDark;
        vineMid = craft.vineMid;
        vineBright = craft.vineBright;
      case _DayTileVisual.hardSide:
        rimDark = const Color(0xFF2F2063);
        rimMid = const Color(0xFF7B5CFF);
        rimBright = const Color(0xFFC9B8FF);
        wellBg = craft.isLight
            ? const Color(0xFFEAE4FF)
            : Color.lerp(craft.cardIndigo, const Color(0xFF2D1E5E), 0.55)!;
        vineDark = const Color(0xFF3E2D80);
        vineMid = const Color(0xFF6B85FF);
        vineBright = const Color(0xFFBBE6FF);
      case _DayTileVisual.mediumSide:
        rimDark = const Color(0xFF194B73);
        rimMid = const Color(0xFF3A9EE8);
        rimBright = const Color(0xFF9CE8FF);
        wellBg = craft.isLight
            ? const Color(0xFFE1F2FC)
            : Color.lerp(craft.cardIndigo, const Color(0xFF143C5E), 0.45)!;
        vineDark = const Color(0xFF1E5D82);
        vineMid = const Color(0xFF49A8E8);
        vineBright = const Color(0xFFA6EBFF);
      case _DayTileVisual.easySide:
        rimDark = const Color(0xFF245270);
        rimMid = const Color(0xFF4A8FB8);
        rimBright = const Color(0xFF8CD2F5);
        wellBg = craft.isLight
            ? const Color(0xFFE7F3F8)
            : Color.lerp(craft.cardIndigo, const Color(0xFF1A3A52), 0.30)!;
        vineDark = craft.vineDark;
        vineMid = craft.vineMid;
        vineBright = craft.vineBright;
      case _DayTileVisual.completed:
        rimDark = craft.vineDark;
        rimMid = craft.vineMid;
        rimBright = craft.vineBright;
        wellBg = craft.isLight
            ? const Color(0xFFDFF7F0)
            : Color.lerp(craft.cardIndigo, const Color(0xFF114D46), 0.42)!;
        vineDark = craft.vineDark;
        vineMid = craft.vineMid;
        vineBright = craft.vineBright;
      case _DayTileVisual.normal:
      case _DayTileVisual.overdueTomb:
        rimDark = isToday ? craft.goldShadow : craft.woodDeep;
        rimMid = isToday ? craft.goldMid : craft.woodWarm;
        rimBright = isToday ? craft.goldGlow : craft.goldMid;
        wellBg = isToday
            ? (craft.isLight
                ? const Color(0xFFF9EED2)
                : Color.lerp(craft.cardIndigo, craft.goldDark, 0.24)!)
            : craft.cardIndigo;
        vineDark = craft.vineDark;
        vineMid = craft.vineMid;
        vineBright = craft.vineBright;
    }

    // Outer stepped octagonal outline
    pc.fill(3, 0, w - 6, h, craft.outline);
    pc.fill(2, 1, w - 4, h - 2, craft.outline);
    pc.fill(1, 2, w - 2, h - 4, craft.outline);
    pc.fill(0, 3, w, h - 6, craft.outline);

    // Carved beveled wooden/metallic outer frame body (2 grid units thick)
    pc.fill(3, 1, w - 6, h - 2, rimMid);
    pc.fill(2, 2, w - 4, h - 4, rimMid);
    pc.fill(1, 3, w - 2, h - 6, rimMid);

    // Top-left bevel shine & bottom-right bevel shadow
    pc.fill(3, 1, w - 6, 1, rimBright);
    pc.fill(2, 2, w - 4, 1, rimBright);
    pc.fill(1, 3, 1, h - 6, rimBright);
    pc.fill(3, h - 2, w - 6, 1, rimDark);
    pc.fill(2, h - 3, w - 4, 1, rimDark);
    pc.fill(w - 2, 3, 1, h - 6, rimDark);

    // Chamfered inner dark recessed well
    pc.fill(4, 3, w - 8, h - 6, wellBg);
    pc.fill(3, 4, w - 6, h - 8, wellBg);
    // Subtle recessed top inner shadow
    pc.fill(4, 3, w - 8, 1, Colors.black.withValues(alpha: 0.26));
    pc.fill(3, 4, 1, h - 8, Colors.black.withValues(alpha: 0.16));

    // Sculpted curved vines wrapping cleanly around top & bottom chamfered arches!
    // Top-left & top-right vine curls
    pc.dot(2, 3, vineDark);
    pc.dot(2, 2, vineMid);
    pc.dot(3, 1, vineBright);
    pc.dot(4, 1, vineMid);
    pc.dot(5, 2, vineDark);

    pc.dot(w - 3, 3, vineDark);
    pc.dot(w - 3, 2, vineMid);
    pc.dot(w - 4, 1, vineBright);
    pc.dot(w - 5, 1, vineMid);
    pc.dot(w - 6, 2, vineDark);

    // Bottom-left & bottom-right vine curls
    pc.dot(2, h - 4, vineDark);
    pc.dot(2, h - 3, vineMid);
    pc.dot(3, h - 2, vineBright);
    pc.dot(4, h - 2, vineMid);
    pc.dot(5, h - 3, vineDark);

    pc.dot(w - 3, h - 4, vineDark);
    pc.dot(w - 3, h - 3, vineMid);
    pc.dot(w - 4, h - 2, vineBright);
    pc.dot(w - 5, h - 2, vineMid);
    pc.dot(w - 6, h - 3, vineDark);

    // Side vine leaf buds midway along left & right rails
    final midY = h ~/ 2;
    pc.dot(1, midY - 1, vineBright);
    pc.dot(1, midY, vineMid);
    pc.dot(2, midY + 1, vineDark);
    pc.dot(w - 2, midY - 1, vineBright);
    pc.dot(w - 2, midY, vineMid);
    pc.dot(w - 3, midY + 1, vineDark);

    // Tiny corner jewel studs on normal/easy/medium tiles
    if (visual == _DayTileVisual.normal) {
      final gem = isToday ? craft.goldGlow : craft.gemMid;
      pc.dot(3, 2, gem);
      pc.dot(w - 4, 2, gem);
    }
  }

  /// Weathered arched cracked dungeon tombstone for Overdue / Missed quests!
  void _paintCrackedTombstone(PixelCanvas pc, int w, int h, double pulse) {
    final stoneOutline = craft.isLight
        ? const Color(0xFF322E2B)
        : const Color(0xFF0A0A10);
    final stoneDark = craft.isLight
        ? const Color(0xFF8C8479)
        : const Color(0xFF232530);
    final stoneMid = craft.isLight
        ? const Color(0xFFB5ACA0)
        : const Color(0xFF383C4A);
    final stoneLight = craft.isLight
        ? const Color(0xFFD6CEC2)
        : const Color(0xFF565C70);
    final crackInk = craft.isLight
        ? const Color(0xFF2E2825)
        : const Color(0xFF101118);
    final crackEmber =
        const Color(0xFFB82A3E).withValues(alpha: 0.45 + pulse * 0.30);

    // Arched tombstone outer silhouette + sturdy stone base plinth
    pc.fill(5, 0, w - 10, h, stoneOutline);
    pc.fill(3, 1, w - 6, h - 1, stoneOutline);
    pc.fill(2, 2, w - 4, h - 2, stoneOutline);
    pc.fill(1, 4, w - 2, h - 4, stoneOutline);
    // Slightly wider tomb base plinth at bottom 3 rows
    pc.fill(0, h - 4, w, 4, stoneOutline);

    // Main weathered stone body
    pc.fill(5, 1, w - 10, h - 3, stoneMid);
    pc.fill(3, 2, w - 6, h - 4, stoneMid);
    pc.fill(2, 4, w - 4, h - 6, stoneMid);
    // Top chiseled arch highlight
    pc.fill(5, 1, w - 10, 1, stoneLight);
    pc.fill(3, 2, 2, 1, stoneLight);
    pc.fill(w - 5, 2, 2, 1, stoneLight);
    pc.fill(2, 4, 1, h - 8, stoneLight);
    // Right & inner bevel stone shadow
    pc.fill(w - 3, 4, 1, h - 8, stoneDark);
    pc.fill(3, 3, w - 6, 1, stoneDark);

    // Base plinth slab
    pc.fill(1, h - 3, w - 2, 2, stoneDark);
    pc.fill(1, h - 3, w - 2, 1, stoneLight);

    // Carved inner recess line
    pc.fill(4, 4, w - 8, h - 8, stoneDark.withValues(alpha: 0.42));

    // Jagged diagonal stone fracture crack #1 (top-left notch snaking inward)
    pc.dot(5, 1, crackInk);
    pc.dot(6, 2, crackInk);
    pc.dot(6, 3, crackInk);
    pc.dot(7, 4, crackInk);
    pc.dot(8, 5, crackInk);
    pc.dot(7, 6, crackInk);
    pc.dot(7, 7, crackInk);
    // Subtle pale chipped stone edge + faint crimson crack glow
    pc.dot(7, 3, stoneLight);
    pc.dot(9, 5, stoneLight);
    pc.dot(6, 4, crackEmber);
    pc.dot(8, 6, crackEmber);

    // Jagged fracture crack #2 (right edge cracking inward near bottom-right)
    pc.dot(w - 3, h - 9, crackInk);
    pc.dot(w - 4, h - 8, crackInk);
    pc.dot(w - 5, h - 8, crackInk);
    pc.dot(w - 6, h - 7, crackInk);
    pc.dot(w - 5, h - 6, crackInk);
    pc.dot(w - 4, h - 7, stoneLight);
    pc.dot(w - 6, h - 6, crackEmber);

    // Tiny chipped notch on top-right edge + creeping grave moss bottom-left
    pc.dot(w - 6, 1, stoneOutline);
    pc.dot(w - 6, 2, crackInk);
    pc.dot(2, h - 4, craft.vineDark);
    pc.dot(3, h - 4, craft.vineMid);
    pc.dot(2, h - 5, craft.vineMid);
    pc.dot(4, h - 3, craft.vineDark);
  }

  /// Faint drifting ghostly ash/crimson wisps above a missed tombstone.
  void _paintTombstoneWisps(PixelCanvas pc, int w, int h, double pulse) {
    final shift = ((phase * 3 + seed * 0.23) % 1.0);
    final lift = (shift * 3).floor();
    final wisp = const Color(0xFFD65A6D).withValues(alpha: 0.45 + pulse * 0.35);
    final ash = const Color(0xFF9EA2B8).withValues(alpha: 0.40 + pulse * 0.25);

    pc.dot(4, math.max(-2, 0 - lift), wisp);
    pc.dot(w - 5, math.max(-2, 1 - ((lift + 1) % 3)), ash);
    if (pulse > 0.4) {
      pc.dot(w ~/ 2, -1 - (lift % 2), wisp);
    }
  }

  /// Animated flickering 16-bit RED PIXEL FLAME PARTICLES for Due Soon (<=48h)!
  void _paintRedFlameParticles(PixelCanvas pc, int w, int h) {
    final t = (phase + seed * 0.19) % 1.0;

    void flameTongue(int cx, int baseY, double offsetPhase, int maxTall) {
      final f = (t + offsetPhase) % 1.0;
      final wave = math.sin(f * math.pi * 2);
      final tall = (maxTall - 1 + (wave > 0.10 ? 1 : 0)).clamp(4, 7);
      final sway = wave > 0.30 ? 1 : (wave < -0.30 ? -1 : 0);

      // Wide glowing flame base (5px wide crimson + vivid red + hot orange core)
      pc.dot(cx - 2, baseY, const Color(0xFF9E1220));
      pc.dot(cx - 1, baseY, const Color(0xFFE62230));
      pc.dot(cx, baseY, const Color(0xFFFF6B24));
      pc.dot(cx + 1, baseY, const Color(0xFFE62230));
      pc.dot(cx + 2, baseY, const Color(0xFF9E1220));

      // Lower-mid flame body (vivid red outer + bright orange/yellow core)
      pc.dot(cx - 1, baseY - 1, const Color(0xFFFF2B38));
      pc.dot(cx, baseY - 1, const Color(0xFFFFD859));
      pc.dot(cx + 1, baseY - 1, const Color(0xFFFF2B38));

      // Mid flame tongue
      pc.dot(cx - 1 + sway, baseY - 2, const Color(0xFFFF3838));
      pc.dot(cx, baseY - 2, const Color(0xFFFF8E24));
      pc.dot(cx + 1, baseY - 2, const Color(0xFFC91828));

      // Upper flickering red tip
      if (tall >= 4) {
        pc.dot(cx + sway, baseY - 3, const Color(0xFFFF2E3A));
        pc.dot(cx, baseY - 3, const Color(0xFFFF6B28));
      }
      if (tall >= 5) {
        pc.dot(cx + sway, baseY - 4, const Color(0xFFE01E2E));
      }
      if (tall >= 6) {
        pc.dot(cx + sway, baseY - 5, const Color(0xFFA81524));
      }

      // Detached rising bright red/gold ember spark drifting upward
      final emberLift = (f * 5).floor();
      if (emberLift < 4) {
        pc.dot(
          cx - sway,
          baseY - tall - emberLift,
          emberLift.isEven ? const Color(0xFFFF4D38) : const Color(0xFFFFDC66),
        );
      }
    }

    final tall = hardBurning ? 6 : 5;
    // Three lively pixel flame tongues licking across the top edge!
    flameTongue(5, 1, 0.0, tall);
    flameTongue(w ~/ 2, 0, 0.37, tall + 1);
    flameTongue(w - 6, 1, 0.68, tall);

    // Side ember wisps licking up the left & right bevels
    final sideTick = (t * 4).floor();
    pc.dot(0, h - 6 - (sideTick % 3), const Color(0xFFFF3038));
    pc.dot(1, h - 5 - (sideTick % 3), const Color(0xFFFF8C24));
    pc.dot(w - 1, h - 5 - ((sideTick + 2) % 3), const Color(0xFFFF3038));
    pc.dot(w - 2, h - 4 - ((sideTick + 2) % 3), const Color(0xFFFF8C24));
  }

  /// Concentric double cyan-emerald runic circle + drifting emerald leaves!
  void _paintRunicCompletedSeal(
    Canvas canvas,
    PixelCanvas pc,
    double w,
    double h,
    int cols,
    int rows,
    double pulse,
  ) {
    final center = Offset(w / 2, h / 2);
    final outerR = math.min(w, h) * 0.45;
    final innerR = outerR - 4.0;
    final runeColor =
        craft.isLight ? const Color(0xFF139982) : const Color(0xFF5AF7CE);

    // Outer & inner concentric magic rings
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = runeColor.withValues(alpha: 0.80 + pulse * 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..color = runeColor.withValues(alpha: 0.45 + pulse * 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Rotating pixel rune glyphs seated between the two rings
    final midR = (outerR + innerR) / 2;
    final runePaint = Paint()
      ..color = runeColor
      ..isAntiAlias = false;
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4) + phase * math.pi * 0.5;
      final rx = center.dx + math.cos(angle) * midR;
      final ry = center.dy + math.sin(angle) * midR;
      canvas.drawRect(
        Rect.fromCenter(center: Offset(rx, ry), width: 2.2, height: 2.2),
        runePaint,
      );
    }

    // Drifting crisp pixel emerald leaves & mint `+` sparkles outside corners
    final drift = (math.sin((phase * 2 + seed * 0.3) * math.pi) * 1.2).round();
    pc.dot(cols - 2, 0 - drift.abs(), craft.vineBright);
    pc.dot(cols - 1, 1 - drift.abs(), craft.vineMid);
    pc.dot(cols - 3, 1 - drift.abs(), craft.vineDark);

    pc.dot(1, rows - 1 + drift.clamp(-1, 0), craft.vineBright);
    pc.dot(0, rows - 2 + drift.clamp(-1, 0), craft.vineMid);

    // Tiny mint mana `+` sparkle at top-left
    _drawMiniPlus(pc, 2, 0, runeColor);
  }

  /// Royal Hard Main Quest: tiny pixel crown glint at top-center + rising golden motes!
  void _paintRoyalCrownAndMotes(PixelCanvas pc, int w, int h, double pulse) {
    final cx = w ~/ 2;
    // Tiny 7x4 royal pixel crown perched cleanly on the top bevel
    pc.fill(cx - 3, -1, 7, 3, craft.outline);
    pc.fill(cx - 2, 0, 5, 2, craft.activeGoldMid);
    pc.dot(cx - 2, -1, craft.goldGlow);
    pc.dot(cx, -2, const Color(0xFFFFFCE0));
    pc.dot(cx, -1, craft.goldGlow);
    pc.dot(cx + 2, -1, craft.goldGlow);
    pc.dot(cx, 1, craft.crimsonBright);

    // Rising golden star motes
    _paintSparkleStars(
      pc,
      w,
      h,
      pulse,
      primary: const Color(0xFFFFFCE0),
      secondary: craft.goldGlow,
    );
    final lift = ((phase * 4 + seed * 0.27) % 3).floor();
    pc.dot(3, -1 - lift, craft.goldGlow);
    pc.dot(w - 4, 0 - ((lift + 1) % 3), const Color(0xFFFFFCE0));
  }

  /// Hard Side Quest: arcane crystal gem at top center + rising crystal motes!
  void _paintArcaneCrystalSurge(PixelCanvas pc, int w, int h, double pulse) {
    final cx = w ~/ 2;
    // Faceted 3x4 arcane diamond perched at top center
    pc.dot(cx, -1, const Color(0xFFE9E0FF));
    pc.dot(cx - 1, 0, const Color(0xFF9E82FF));
    pc.dot(cx, 0, const Color(0xFFC4F1FF));
    pc.dot(cx + 1, 0, const Color(0xFF7B5CFF));
    pc.dot(cx, 1, const Color(0xFF5638C9));

    _paintSparkleStars(
      pc,
      w,
      h,
      pulse,
      primary: const Color(0xFFD9C7FF),
      secondary: const Color(0xFF6CD4FF),
    );
    final lift = ((phase * 4 + seed * 0.31) % 3).floor();
    pc.dot(2, 0 - lift, const Color(0xFF9E82FF));
    pc.dot(w - 3, -1 - ((lift + 1) % 3), const Color(0xFF8BE5FF));
  }

  /// Medium Main / Side twinkling pixel `+` star sparkles around corners.
  void _paintSparkleStars(
    PixelCanvas pc,
    int w,
    int h,
    double pulse, {
    required Color primary,
    required Color secondary,
  }) {
    if (pulse > 0.25) {
      _drawMiniPlus(pc, w - 3, 0, primary);
    } else {
      pc.dot(w - 3, 0, secondary);
    }
    if (pulse < 0.78) {
      _drawMiniPlus(pc, 2, h - 2, secondary);
    } else {
      pc.dot(2, h - 2, primary);
    }
    pc.dot(w - 2, h - 3, primary);
    pc.dot(1, 2, secondary);
  }

  /// Easy Main / Side clean crisp corner glints (calm highlight, zero clutter).
  void _paintCleanRimGlint(PixelCanvas pc, int w, int h, Color glint) {
    pc.dot(3, 1, glint);
    pc.dot(w - 4, 1, glint);
    pc.dot(3, h - 2, glint.withValues(alpha: 0.7));
    pc.dot(w - 4, h - 2, glint.withValues(alpha: 0.7));
  }

  /// Subtle twinkling star glint on Today when no urgent quest overrides it.
  void _paintTodayStarGlint(PixelCanvas pc, int w, int h) {
    _drawMiniPlus(pc, w - 4, 1, craft.goldGlow);
  }

  void _drawMiniPlus(PixelCanvas pc, int cx, int cy, Color c) {
    pc.dot(cx, cy, c);
    pc.dot(cx - 1, cy, c.withValues(alpha: 0.7));
    pc.dot(cx + 1, cy, c.withValues(alpha: 0.7));
    pc.dot(cx, cy - 1, c.withValues(alpha: 0.7));
    pc.dot(cx, cy + 1, c.withValues(alpha: 0.7));
  }

  /// Stepped pixel corner-bracket halo hugging the selected tile's chamfered corners.
  void _paintSelectedBrackets(PixelCanvas pc, int w, int h) {
    final c = craft.isLight ? palette.accent : const Color(0xFFFFF3B8);
    // Top-left L bracket
    pc.fill(1, 0, 4, 1, c);
    pc.fill(0, 1, 1, 4, c);
    // Top-right L bracket
    pc.fill(w - 5, 0, 4, 1, c);
    pc.fill(w - 1, 1, 1, 4, c);
    // Bottom-left L bracket
    pc.fill(1, h - 1, 4, 1, c);
    pc.fill(0, h - 5, 1, 4, c);
    // Bottom-right L bracket
    pc.fill(w - 5, h - 1, 4, 1, c);
    pc.fill(w - 1, h - 5, 1, 4, c);
  }

  @override
  bool shouldRepaint(covariant _RelicCalendarTilePainter old) =>
      old.craft != craft ||
      old.visual != visual ||
      old.chosen != chosen ||
      old.isToday != isToday ||
      old.hardBurning != hardBurning ||
      (old.phase * 24).floor() != (phase * 24).floor();
}
