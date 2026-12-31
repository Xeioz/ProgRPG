import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/craft/rpg_craft.dart';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/pixel_motion.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/quest_month_grid.dart';
import '../widgets/tutorial/pip_hint.dart';
import 'tasks/quest_progress_screen.dart';

class QuestCalendarScreen extends StatefulWidget {
  final bool active;
  const QuestCalendarScreen({super.key, this.active = true});
  @override
  State<QuestCalendarScreen> createState() => _QuestCalendarScreenState();
}

class _QuestCalendarScreenState extends State<QuestCalendarScreen>
    with WidgetsBindingObserver {
  late DateTime _month, _selected;
  QuestType? _type;
  bool _completed = false, _unscheduled = false, _loading = true, _more = false;
  List<Task> _quests = [];
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final now = context.read<DatabaseService>().clock();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _request++;
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant QuestCalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.active) _load();
  }

  Future<void> _load({bool more = false}) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = context.read<DatabaseService>();
      final rows = _unscheduled
          ? await db.unscheduledQuests(
              completed: _completed,
              type: _type,
              offset: more ? _quests.length : 0,
            )
          : await db.calendarQuests(_month, completed: _completed, type: _type);
      if (!mounted || request != _request) return;
      setState(() {
        _quests = more ? [..._quests, ...rows] : rows;
        _more = _unscheduled && rows.length == 200;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Could not load quests. Retry.');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  void _move(int direction) {
    setState(() {
      _month = DateTime(_month.year, _month.month + direction);
      _selected = DateTime(_month.year, _month.month);
      _quests = [];
    });
    _load();
  }

  Future<void> _open(Task task) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => QuestProgressScreen(task: task)),
    );
    if (mounted) await _load();
  }

  Widget _filters() {
    final craft = context.craft;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 332),
              child: PixelFlexTabs<QuestType?>(
                style: PixelFlexTabStyle.indigoChip,
                items: const [
                  (null, 'All'),
                  (QuestType.main, 'Main'),
                  (QuestType.side, 'Side'),
                ],
                selected: _type,
                onSelected: (type) {
                  setState(() => _type = type);
                  _load();
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 236),
              child: RpgCraftButton(
                label: 'Show completed',
                style: _completed
                    ? RpgButtonStyle.carvedOak
                    : RpgButtonStyle.woodInactive,
                compact: true,
                fontSize: 13.5,
                icon: _ShowCompletedGem(active: _completed, craft: craft),
                onPressed: () {
                  setState(() => _completed = !_completed);
                  _load();
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 332),
              child: PixelFlexTabs<bool>(
                style: PixelFlexTabStyle.indigoChip,
                items: const [
                  (false, 'Month'),
                  (true, 'Unscheduled'),
                ],
                selected: _unscheduled,
                onSelected: (unsched) {
                  setState(() {
                    _unscheduled = unsched;
                    _quests = [];
                  });
                  _load();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendar() {
    final now = context.read<DatabaseService>().clock();
    final craft = context.craft;
    final palette = context.realm;

    return _GuildChronicleBoard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Anchored Month Navigator Bar
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: _month.year <= 1900 && _month.month == 1
                    ? null
                    : () => _move(-1),
                icon: PixelIcon(
                  Icons.chevron_left,
                  color: craft.woodTextGold,
                  size: 22,
                ),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    DateFormat.yMMMM().format(_month),
                    textAlign: TextAlign.center,
                    style: PixelFonts.title(
                      size: 16,
                      color: craft.isLight
                          ? craft.woodTextPrimary
                          : craft.goldGlow,
                    ).copyWith(
                      letterSpacing: 0.8,
                      shadows: [
                        Shadow(
                          color: craft.woodTextShadow,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: _month.year >= 2100 && _month.month == 12
                    ? null
                    : () => _move(1),
                icon: PixelIcon(
                  Icons.chevron_right,
                  color: craft.woodTextGold,
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Center(
            child: SizedBox(
              width: 118,
              child: RpgCraftButton(
                label: 'Today',
                style: RpgButtonStyle.carvedOak,
                compact: true,
                fontSize: 13.5,
                onPressed: () {
                  setState(() {
                    _month = DateTime(now.year, now.month);
                    _selected = DateTime(now.year, now.month, now.day);
                  });
                  _load();
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          QuestMonthGrid(
            month: _month,
            selected: _selected,
            today: now,
            quests: _quests,
            onSelect: (day) => setState(() => _selected = day),
          ),
          const SizedBox(height: 12),
          // Crisp Pixel-Art Legend Strip anchored at the foot of the Chronicle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: craft.isLight
                  ? craft.woodWarm.withValues(alpha: 0.16)
                  : craft.cardIndigoDeep.withValues(alpha: 0.55),
              border: Border(
                top: BorderSide(
                  color: craft.goldDark.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                _legendItem(_LegendGlyph.flame, 'Due Soon', palette.textMuted),
                _legendItem(_LegendGlyph.tomb, 'Missed', palette.textMuted),
                _legendItem(_LegendGlyph.main, 'Main', palette.textMuted),
                _legendItem(_LegendGlyph.side, 'Side', palette.textMuted),
                _legendItem(_LegendGlyph.done, 'Done', palette.textMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendItem(_LegendGlyph glyph, String label, Color textColor) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CustomPaint(
              painter: _LegendGlyphPainter(glyph, context.craft),
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: PixelFonts.body(size: 12.5, color: textColor),
            ),
          ),
        ],
      );

  Widget _agenda() => PixelValues(
        values: const [1],
        entrance: false,
        revision: (_selected, _unscheduled, _type, _completed),
        builder: (context, _, phase) =>
            Opacity(opacity: .75 + phase * .25, child: _agendaBody()),
      );

  Widget _difficultyChip(TaskPriority p, RpgCraftPalette craft) {
    final (label, color) = switch (p) {
      TaskPriority.high => (
          'HARD',
          craft.isLight ? const Color(0xFF9C2C1B) : const Color(0xFFFF9B6B)
        ),
      TaskPriority.medium => (
          'MEDIUM',
          craft.isLight ? const Color(0xFF7A5208) : craft.goldGlow
        ),
      TaskPriority.low => (
          'EASY',
          craft.isLight ? const Color(0xFF1F6A8A) : const Color(0xFF7ED2FF)
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 1.2),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        label,
        style: PixelFonts.label(size: 11, color: color)
            .copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _agendaBody() {
    final selected = _unscheduled
        ? _quests
        : _quests
            .where((t) => sameCalendarDay(t.dueDate!.toLocal(), _selected))
            .toList();
    final palette = context.realm;
    final craft = context.craft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RpgSectionHeader(
          title: _unscheduled
              ? 'UNSCHEDULED'
              : DateFormat.yMMMMd().format(_selected).toUpperCase(),
        ),
        const SizedBox(height: 12),
        if (!_loading && selected.isEmpty)
          RpgCraftFrame(
            style: RpgCraftStyle.woodInset,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _unscheduled
                      ? 'No unscheduled quests match these filters.'
                      : 'No deadlines recorded on this date.',
                  style: PixelFonts.body(
                    size: 15,
                    color: craft.insetText,
                  ),
                ),
                const SizedBox(height: 10),
                const PipHint(
                  message:
                      'Pip: Give a Main or Side quest a deadline to see it on your calendar.',
                ),
              ],
            ),
          ),
        for (final task in selected)
          Builder(builder: (context) {
            final now = context.read<DatabaseService>().clock();
            final overdue = task.status == TaskStatus.pending &&
                task.dueDate != null &&
                task.dueDate!.isBefore(now);
            final urgent = isBurningDeadline(task, now);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: PixelCard(
                goldBorder: urgent || task.questType == QuestType.main,
                child: InkWell(
                  onTap: () => _open(task),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                task.title,
                                style: PixelFonts.body(
                                  size: 18,
                                  color: palette.textBright,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (urgent) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.danger.withValues(alpha: 0.16),
                                  border: Border.all(
                                    color: palette.danger,
                                    width: 1.5,
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  overdue ? 'OVERDUE!' : 'DUE SOON!',
                                  style: PixelFonts.label(
                                    size: 11.5,
                                    color: palette.danger,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _difficultyChip(task.priority, craft),
                            Text(
                              '${task.questType == QuestType.main ? 'MAIN' : 'SIDE'} • ${task.status == TaskStatus.completed ? 'Completed' : overdue ? 'Missed' : urgent ? 'Burning deadline' : 'Pending'}',
                              style: PixelFonts.label(
                                size: 12.5,
                                color: task.status == TaskStatus.completed
                                    ? palette.positive
                                    : overdue
                                        ? palette.danger
                                        : urgent
                                            ? palette.warning
                                            : palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                        if (task.dueDate != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Due ${DateFormat('MMM d, yyyy • h:mm a').format(task.dueDate!.toLocal())}',
                            style: PixelFonts.body(
                              size: 14.5,
                              color: palette.textBright,
                            ),
                          ),
                        ],
                        if (task.hasProgressTracking) ...[
                          const SizedBox(height: 8),
                          Text(
                            task.progressLabel,
                            style: PixelFonts.body(
                              size: 14.5,
                              color: palette.secondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          'Open quest →',
                          style: PixelFonts.label(
                            size: 14,
                            color: palette.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        if (_more)
          TextButton(
            onPressed: _loading ? null : () => _load(more: true),
            child: const Text('Load more quests'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: RpgAppBar.adaptive(
          context,
          title: const Text('QUEST CALENDAR'),
          ornateScrollwork: true,
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          child: LayoutBuilder(builder: (context, c) {
            final wide = !_unscheduled && c.maxWidth >= 700;
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        10,
                        12,
                        16 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        _filters(),
                        if (_loading) const LinearProgressIndicator(),
                        if (_error != null)
                          TextButton(
                            onPressed: () => _load(),
                            child: Text(_error!),
                          ),
                        _calendar(),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        12,
                        12,
                        16,
                        16 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [_agenda()],
                    ),
                  ),
                ],
              );
            }
            return ListView(
              padding: EdgeInsets.fromLTRB(
                12,
                0,
                12,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _filters(),
                if (_loading) const LinearProgressIndicator(),
                if (_error != null)
                  TextButton(onPressed: () => _load(), child: Text(_error!)),
                if (!_unscheduled) ...[
                  _calendar(),
                  const SizedBox(height: 18),
                ],
                _agenda(),
              ],
            );
          }),
        ),
      );
}

/// Tiny illuminated emerald/bronze pixel gem badge inside "Show completed".
class _ShowCompletedGem extends StatelessWidget {
  final bool active;
  final RpgCraftPalette craft;
  const _ShowCompletedGem({required this.active, required this.craft});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      height: 14,
      child: CustomPaint(painter: _ShowCompletedGemPainter(active, craft)),
    );
  }
}

class _ShowCompletedGemPainter extends CustomPainter {
  final bool active;
  final RpgCraftPalette craft;
  const _ShowCompletedGemPainter(this.active, this.craft);

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    pc.fill(1, 0, 5, 7, craft.outline);
    pc.fill(0, 1, 7, 5, craft.outline);
    if (active) {
      pc.fill(1, 1, 5, 5, craft.emeraldMid);
      pc.dot(2, 2, craft.emeraldSpec);
      pc.dot(3, 2, craft.emeraldLight);
      pc.dot(4, 4, craft.emeraldDark);
    } else {
      pc.fill(1, 1, 5, 5, craft.woodDeep);
      pc.fill(2, 2, 3, 3, craft.goldShadow);
    }
  }

  @override
  bool shouldRepaint(covariant _ShowCompletedGemPainter old) =>
      old.active != active || old.craft != craft;
}

/// Quiet, low-contrast recessed Guild Chronicle tablet wrapping the Calendar
/// board with subtle etched bronze corners, corner moss wisps, and whisper-soft
/// ambient pixel motes drifting near the outer rim.
class _GuildChronicleBoard extends StatefulWidget {
  final Widget child;
  const _GuildChronicleBoard({required this.child});

  @override
  State<_GuildChronicleBoard> createState() => _GuildChronicleBoardState();
}

class _GuildChronicleBoardState extends State<_GuildChronicleBoard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4600),
  );
  bool _running = false;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  void _syncAmbient(BuildContext context) {
    final shouldRun = !_inTest &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldRun == _running) return;
    _running = shouldRun;
    if (shouldRun) {
      _ambient.repeat();
    } else {
      _ambient.stop();
      _ambient.value = 0.25;
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _syncAmbient(context);
    final craft = context.craft;
    final palette = context.realm;

    return RepaintBoundary(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            isComplex: true,
            willChange: false,
            painter: _ChronicleBoardPainter(craft: craft, palette: palette),
            child: RepaintBoundary(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
                child: widget.child,
              ),
            ),
          ),
          // Whisper-soft ambient motes floating near the outer rim (never noisy!)
          Positioned.fill(
            child: IgnorePointer(
              child: _running
                  ? AnimatedBuilder(
                      animation: _ambient,
                      builder: (_, __) => CustomPaint(
                        painter: _AmbientMotesPainter(
                          craft: craft,
                          phase: _ambient.value,
                        ),
                      ),
                    )
                  : CustomPaint(
                      painter: _AmbientMotesPainter(craft: craft, phase: 0.28),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChronicleBoardPainter extends CustomPainter {
  final RpgCraftPalette craft;
  final RealmPalette palette;
  const _ChronicleBoardPainter({required this.craft, required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 24 || h < 24) return;

    // Quiet recessed backdrop (just slightly richer than raw canvas so glowing
    // day tiles remain the undisputed stars!)
    final bg = craft.isLight
        ? Color.lerp(palette.bgCanvas, craft.cardIndigo, 0.55)!
        : Color.lerp(palette.bgCanvas, craft.cardIndigoDeep, 0.65)!;
    final borderDark = craft.goldShadow.withValues(alpha: 0.65);
    final borderSoft = craft.goldDark.withValues(alpha: 0.55);
    final cornerGold = craft.goldMid.withValues(alpha: 0.80);

    // Outer recessed tablet silhouette with subtle chamfered corners
    pc.fill(2, 0, w - 4, h, craft.outline.withValues(alpha: 0.7));
    pc.fill(1, 1, w - 2, h - 2, borderDark);
    pc.fill(2, 2, w - 4, h - 4, bg);

    // Hairline weathered bronze inner trim
    pc.fill(3, 1, w - 6, 1, borderSoft);
    pc.fill(3, h - 2, w - 6, 1, borderDark);
    pc.fill(1, 3, 1, h - 6, borderSoft);
    pc.fill(w - 2, 3, 1, h - 6, borderDark);

    // Ultra-subtle medieval tapestry dots inside the tablet backing
    final weave = craft.isLight
        ? craft.woodWarm.withValues(alpha: 0.10)
        : craft.cardWeave.withValues(alpha: 0.55);
    for (int gy = 6; gy < h - 6; gy += 10) {
      for (int gx = 6; gx < w - 6; gx += 10) {
        pc.dot(gx, gy, weave);
        pc.dot(gx + 1, gy + 1, weave);
      }
    }

    // Small etched antique-bronze corner brackets + whisper of corner moss
    void etchedCorner(int cx, int cy, int dx, int dy) {
      for (int i = 0; i < 6; i++) {
        pc.dot(cx + dx * i, cy, cornerGold);
        pc.dot(cx, cy + dy * i, cornerGold);
      }
      pc.dot(cx + dx * 2, cy + dy * 2, craft.goldBright.withValues(alpha: 0.7));
      // Subtle single corner moss sprig hugging outer corner
      pc.dot(cx + dx * 4, cy + dy * 1, craft.vineDark.withValues(alpha: 0.85));
      pc.dot(cx + dx * 5, cy + dy * 1, craft.vineMid.withValues(alpha: 0.85));
      pc.dot(cx + dx * 1, cy + dy * 4, craft.vineDark.withValues(alpha: 0.85));
      pc.dot(cx + dx * 1, cy + dy * 5, craft.vineMid.withValues(alpha: 0.85));
    }

    etchedCorner(1, 1, 1, 1);
    etchedCorner(w - 2, 1, -1, 1);
    etchedCorner(1, h - 2, 1, -1);
    etchedCorner(w - 2, h - 2, -1, -1);
  }

  @override
  bool shouldRepaint(covariant _ChronicleBoardPainter old) =>
      old.craft != craft || old.palette != palette;
}

class _AmbientMotesPainter extends CustomPainter {
  final RpgCraftPalette craft;
  final double phase;
  const _AmbientMotesPainter({required this.craft, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    final w = pc.cols(size.width);
    final h = pc.rows(size.height);
    if (w < 30 || h < 30) return;

    // 7 whisper-soft drifting pixel motes hugging ONLY the quiet outer edges
    const specs = <(double fx, double fy, double speed)>[
      (0.04, 0.14, 0.00),
      (0.96, 0.18, 0.19),
      (0.03, 0.48, 0.37),
      (0.97, 0.54, 0.53),
      (0.05, 0.82, 0.71),
      (0.95, 0.84, 0.86),
      (0.24, 0.03, 0.42),
    ];

    final baseColor = craft.isLight ? craft.goldDark : craft.goldGlow;
    final altColor = craft.vineBright;

    for (var i = 0; i < specs.length; i++) {
      final s = specs[i];
      final local = (phase + s.$3) % 1.0;
      final fade = math.sin(local * math.pi);
      if (fade <= 0.1) continue;
      final gx = (w * s.$1).round() +
          (math.sin((local * 2 + i) * math.pi) * 1.4).round();
      final gy = (h * s.$2).round() - (local * 6).round();
      if (gx < 1 || gx >= w - 1 || gy < 1 || gy >= h - 1) continue;
      final color = (i.isEven ? baseColor : altColor)
          .withValues(alpha: (0.18 + fade * 0.24).clamp(0.0, 0.45));
      pc.dot(gx, gy, color);
      if (fade > 0.75) {
        pc.dot(gx, gy - 1, color.withValues(alpha: color.a * 0.45));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientMotesPainter old) =>
      old.craft != craft || (old.phase * 36).floor() != (phase * 36).floor();
}

enum _LegendGlyph { flame, tomb, main, side, done }

class _LegendGlyphPainter extends CustomPainter {
  final _LegendGlyph glyph;
  final RpgCraftPalette craft;
  const _LegendGlyphPainter(this.glyph, this.craft);

  @override
  void paint(Canvas canvas, Size size) {
    final pc = PixelCanvas(canvas, px: 2.0);
    switch (glyph) {
      case _LegendGlyph.flame:
        // Mini 16-bit red pixel flame
        pc.dot(2, 0, const Color(0xFFFF3838));
        pc.dot(1, 1, const Color(0xFFC91E2E));
        pc.dot(2, 1, const Color(0xFFFF8C24));
        pc.dot(3, 1, const Color(0xFFFF3838));
        pc.dot(1, 2, const Color(0xFFFF3838));
        pc.dot(2, 2, const Color(0xFFFFE46B));
        pc.dot(3, 2, const Color(0xFFFF3838));
        pc.dot(1, 3, const Color(0xFFA81524));
        pc.dot(2, 3, const Color(0xFFFF6E2E));
        pc.dot(3, 3, const Color(0xFFA81524));
      case _LegendGlyph.tomb:
        // Mini arched cracked tombstone
        pc.fill(1, 0, 3, 1, const Color(0xFF6B7285));
        pc.fill(1, 1, 3, 4, const Color(0xFF454B5C));
        pc.dot(2, 1, const Color(0xFF14161F));
        pc.dot(3, 2, const Color(0xFF14161F));
        pc.fill(0, 4, 5, 1, const Color(0xFF2B2F3B));
      case _LegendGlyph.main:
        // Mini golden crown/relic gem
        pc.dot(1, 1, craft.goldGlow);
        pc.dot(2, 0, const Color(0xFFFFFCE0));
        pc.dot(3, 1, craft.goldGlow);
        pc.fill(1, 2, 3, 2, craft.activeGoldMid);
        pc.dot(2, 2, craft.crimsonBright);
      case _LegendGlyph.side:
        // Mini arcane sapphire crystal diamond
        pc.dot(2, 0, const Color(0xFFC9F2FF));
        pc.dot(1, 1, const Color(0xFF4EA8F5));
        pc.dot(2, 1, const Color(0xFF9CE8FF));
        pc.dot(3, 1, const Color(0xFF7B5CFF));
        pc.dot(2, 2, const Color(0xFF4F38C4));
        pc.dot(2, 3, const Color(0xFF2E217A));
      case _LegendGlyph.done:
        // Mini cyan-emerald runic ring
        final c = craft.isLight
            ? const Color(0xFF139982)
            : const Color(0xFF5AF7CE);
        pc.fill(1, 0, 3, 1, c);
        pc.fill(1, 4, 3, 1, c);
        pc.fill(0, 1, 1, 3, c);
        pc.fill(4, 1, 1, 3, c);
        pc.dot(2, 2, craft.vineBright);
    }
  }

  @override
  bool shouldRepaint(covariant _LegendGlyphPainter old) =>
      old.glyph != glyph || old.craft != craft;
}
