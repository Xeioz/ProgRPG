import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/progress_stats.dart';
import '../models/realm_theme.dart';
import '../models/weekly_boss.dart';
import '../services/database_service.dart';
import '../services/stats_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/activity_heatmap_card.dart';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/pixel_motion.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/pixel/potion_tube.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'daily_record_screen.dart';
import 'hero_card_screen.dart';
import 'history_screen.dart';
import 'timer_stats_view.dart';
import 'weekly_progress_screen.dart';

class StatsScreen extends StatefulWidget {
  final Future<ProgressStats> Function()? load;
  final bool active;
  final int revision;
  const StatsScreen({
    super.key,
    this.load,
    this.active = true,
    this.revision = 0,
  });

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> with WidgetsBindingObserver {
  StatsPeriod _period = StatsPeriod.week;
  DateTime? _anchor;
  DateTime? _selectedDay;
  ProgressStats? _data;
  Map<String, HeatmapDay> _heatmap = const {};
  String? _error;
  bool _loading = false, _reload = false;
  int _request = 0;
  bool _timeView = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (widget.active && !_timeView) _load();
    });
  }

  Future<void> _load() async {
    if (_loading) {
      _reload = true;
      _request++;
      return;
    }
    _loading = true;
    final request = ++_request;
    try {
      final results = await Future.wait<Object?>([
        widget.load?.call() ??
            StatsService(context.read<DatabaseService>()).load(
              range: StatsRange.forDate(
                _anchor ?? context.read<DatabaseService>().clock(),
                _period,
              ),
            ),
        if (widget.load == null)
          context
              .read<DatabaseService>()
              .activityHeatmap()
              .catchError((Object _) => <String, HeatmapDay>{})
        else
          Future<Map<String, HeatmapDay>>.value(const {}),
      ]);
      final data = results[0]! as ProgressStats;
      var heatmap = results[1]! as Map<String, HeatmapDay>;
      if (heatmap.isEmpty && data.daily.isNotEmpty) {
        heatmap = {
          for (final d in data.daily)
            '${d.day.year.toString().padLeft(4, '0')}-${d.day.month.toString().padLeft(2, '0')}-${d.day.day.toString().padLeft(2, '0')}':
                HeatmapDay(
              dayKey:
                  '${d.day.year.toString().padLeft(4, '0')}-${d.day.month.toString().padLeft(2, '0')}-${d.day.day.toString().padLeft(2, '0')}',
              quests: d.completed,
              focusMinutes: 0,
            ),
        };
      }
      if (mounted && request == _request) {
        setState(() {
          _data = data;
          _heatmap = heatmap;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _error = 'Could not load progress. Please retry.';
        });
      }
    } finally {
      _loading = false;
      if (_reload && mounted) {
        _reload = false;
        _load();
      }
    }
  }

  @override
  void didUpdateWidget(covariant StatsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active &&
        (!oldWidget.active || widget.revision != oldWidget.revision)) {
      _load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.active && !_timeView) {
      _load();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _move(StatsRange range, int direction) {
    setState(() {
      _anchor = direction > 0
          ? range.end
          : DateTime(range.start.year, range.start.month, range.start.day - 1);
      _selectedDay = null;
    });
    _load();
  }

  void _changeRange(VoidCallback update) {
    setState(update);
    _load();
  }

  @override
  Widget build(BuildContext context) =>
      TickerMode(enabled: widget.active, child: _buildPage(context));

  Widget _buildPage(BuildContext context) {
    final data = _data;
    final palette = context.realm;
    return Scaffold(
      backgroundColor: palette.bgCanvas,
      appBar: RpgAppBar.adaptive(
        context,
        title: Text(
          'PLAYER STATS',
          style: PixelFonts.title(size: 12, color: palette.accent),
        ),
        actions: [
          IconButton(
            tooltip: 'Hero card',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HeroCardScreen()),
            ),
            icon: PixelIcon(Icons.badge_outlined, color: palette.textBright),
          ),
          IconButton(
            tooltip: 'Completion history',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
              if (mounted) await _load();
            },
            icon: PixelIcon(Icons.history, color: palette.textBright),
          ),
          if (!_timeView)
            IconButton(
              tooltip: 'Refresh stats',
              onPressed: _load,
              icon: PixelIcon(Icons.refresh, color: palette.textBright),
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Wrap(
                alignment: WrapAlignment.center,
                runAlignment: WrapAlignment.center,
                spacing: 10,
                children: [
                  ChoiceChip(
                    label: const Text('Quest Progress'),
                    selected: !_timeView,
                    onSelected: (_) {
                      setState(() => _timeView = false);
                      _load();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Time & Focus'),
                    selected: _timeView,
                    onSelected: (_) => setState(() => _timeView = true),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _timeView
                  ? TimerStatsView(active: widget.active)
                  : data == null
                      ? Center(
                          child: _error == null
                              ? const CircularProgressIndicator()
                              : TextButton(
                                  onPressed: _load,
                                  child: Text(_error!),
                                ),
                        )
                      : _body(data),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(ProgressStats data) {
    final palette = context.realm;
    final range = StatsRange.forDate(_anchor ?? data.asOf, _period);
    final summary = data.summarize(range);
    final today = calendarDate(data.asOf);
    final rangeLast =
        DateTime(range.end.year, range.end.month, range.end.day - 1);
    final title = _period == StatsPeriod.month
        ? DateFormat('MMMM yyyy').format(range.start)
        : _period == StatsPeriod.day
            ? DateFormat('MMM d, yyyy').format(range.start)
            : '${DateFormat('MMM d').format(range.start)} – ${DateFormat('MMM d, yyyy').format(rangeLast)}';
    final selected =
        summary.days.where((d) => d.day == _selectedDay).firstOrNull;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          14,
          10,
          14,
          110 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _error!,
                style: PixelFonts.body(size: 15, color: PixelColors.fire),
              ),
            ),
          _playerHeader(data),
          const SizedBox(height: 14),
          // Period switcher + date nav
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: StatsPeriod.values
                .map(
                  (p) => ChoiceChip(
                    label: Text(
                      p == StatsPeriod.day ? 'DAY' : p.name.toUpperCase(),
                      style: PixelFonts.label(
                        size: 14,
                        color: _period == p
                            ? palette.bgCanvas
                            : palette.textBright,
                      ),
                    ),
                    selectedColor: palette.accent,
                    selected: _period == p,
                    onSelected: (_) => _changeRange(() {
                      _period = p;
                      _selectedDay = null;
                    }),
                  ),
                )
                .toList(),
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Previous period',
                onPressed: () => _move(range, -1),
                icon: PixelIcon(Icons.chevron_left, color: palette.textBright),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: PixelFonts.body(size: 17, color: palette.accent),
                ),
              ),
              IconButton(
                tooltip: 'Next period',
                onPressed:
                    range.end.isAfter(today) ? null : () => _move(range, 1),
                icon: PixelIcon(Icons.chevron_right, color: palette.textBright),
              ),
            ],
          ),
          if (_anchor != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _changeRange(() {
                  _anchor = null;
                  _selectedDay = null;
                }),
                child: const Text('Back to current period'),
              ),
            ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final large = MediaQuery.textScalerOf(context).scale(14) > 21;
              final width =
                  large ? constraints.maxWidth : (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _summaryCard(
                    width,
                    'QUESTS DONE',
                    '${summary.completed + summary.mainCompleted + summary.sideCompleted}',
                    Icons.task_alt,
                    PixelColors.emerald,
                  ),
                  _summaryCard(
                    width,
                    'HABIT SCORE',
                    summary.score == null ? '—' : '${summary.score!.round()}%',
                    Icons.trending_up,
                    palette.secondary,
                  ),
                  _summaryCard(
                    width,
                    'MISSED DAILY',
                    '${summary.missed}',
                    Icons.event_busy,
                    PixelColors.fire,
                  ),
                  _summaryCard(
                    width,
                    'STREAK NOW',
                    '${data.streak}',
                    Icons.local_fire_department,
                    palette.accent,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          // Signature animated RPG Potion Tubes (alive visual habit trend!)
          PixelCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      'HABIT POTIONS (%)',
                      style: PixelFonts.label(size: 14, color: palette.accent),
                    ),
                    Text(
                      'Tap a flask',
                      style:
                          PixelFonts.body(size: 13, color: palette.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children:
                        summary.days.map((d) => _bar(d, today, palette)).toList(),
                  ),
                ),
                if (selected != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${DateFormat('MMM d').format(selected.day)}: ${selected.completed}/${selected.scheduled} done · ${selected.missed} missed',
                    style: PixelFonts.body(size: 14, color: palette.accent),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          // 12-Week Pixel Activity Heatmap
          ActivityHeatmapCard(asOf: data.asOf, days: _heatmap),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const WeeklyProgressScreen(),
                  ),
                ),
                icon: const PixelIcon(Icons.calendar_view_week),
                label: const Text('Weekly review'),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const DailyRecordScreen(),
                  ),
                ),
                icon: const PixelIcon(Icons.history),
                label: const Text('Daily records'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _playerHeader(ProgressStats data) {
    final palette = context.realm;
    return PixelCard(
      goldBorder: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                'LEVEL ${data.xp ~/ 500 + 1}',
                style: PixelFonts.title(size: 16, color: palette.accent),
              ),
              Text(
                '${data.xp} TOTAL XP',
                style: PixelFonts.label(size: 14, color: palette.secondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PixelProgressBar(
            value: (data.xp % 500) / 500,
            fillColor: PixelColors.emerald,
            segments: 20,
          ),
          const SizedBox(height: 6),
          Text(
            '${data.xp % 500} / 500 XP to next level',
            style: PixelFonts.body(size: 14, color: palette.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(
    double width,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    final palette = context.realm;
    return SizedBox(
      width: width,
      child: PixelCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          children: [
            PixelIcon(icon, size: 20, color: color),
            const SizedBox(height: 6),
            if (int.tryParse(value.replaceAll('%', '')) != null)
              PixelCount(
                value: int.parse(value.replaceAll('%', '')),
                suffix: value.endsWith('%') ? '%' : '',
                style: PixelFonts.stat(size: 18, color: color),
              )
            else
              Text(value, style: PixelFonts.stat(size: 18, color: color)),
            const SizedBox(height: 4),
            Text(
              label,
              style: PixelFonts.label(size: 14, color: palette.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(DailyStats d, DateTime today, RealmPalette palette) {
    final future = d.day.isAfter(today);
    final score = future ? null : d.score;
    final chosen = _selectedDay == d.day;
    return Semantics(
      label:
          '${DateFormat('MMM d').format(d.day)}, ${score == null ? 'no score' : '${score.round()} percent'}, ${d.completed} completed, ${d.missed} missed',
      button: true,
      child: InkWell(
        onTap: () => setState(() => _selectedDay = chosen ? null : d.day),
        child: SizedBox(
          width: 52,
          child: Column(
            children: [
              Text(
                score == null ? '—' : '${score.round()}',
                style: PixelFonts.body(size: 14, color: palette.textBright),
              ),
              const SizedBox(height: 4),
              PotionTube(
                key: ValueKey('habit-tube-${d.day}-$_period'),
                height: 112,
                selected: chosen,
                fractions: [score == null ? 0 : score / 100],
                colors: [
                  score == 0 ? PixelColors.fire : palette.secondary,
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${d.day.day}',
                style: PixelFonts.body(
                  size: 14,
                  color: chosen ? palette.accent : palette.textBright,
                ),
              ),
              Text(
                DateFormat('E').format(d.day),
                style: PixelFonts.body(size: 13, color: palette.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
