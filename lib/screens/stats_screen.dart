import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/compass_chart.dart';
import '../widgets/pixel/pixel_motion.dart';
import 'weekly_progress_screen.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/pixel/potion_tube.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/progress_stats.dart';
import '../services/database_service.dart';
import '../services/stats_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';
import 'daily_record_screen.dart';
import 'timer_stats_view.dart';
import 'history_screen.dart';

class StatsScreen extends StatefulWidget {
  final Future<ProgressStats> Function()? load;
  final bool active;
  final int revision;
  const StatsScreen(
      {super.key, this.load, this.active = true, this.revision = 0});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> with WidgetsBindingObserver {
  StatsPeriod _period = StatsPeriod.week;
  DateTime? _anchor;
  DateTime? _selectedDay;
  ProgressStats? _data;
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
      final data = await (widget.load?.call() ??
          StatsService(context.read<DatabaseService>()).load(
              range: StatsRange.forDate(
                  _anchor ?? context.read<DatabaseService>().clock(),
                  _period)));
      if (mounted && request == _request) {
        setState(() {
          _data = data;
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
    return Scaffold(
      appBar: RpgAppBar.adaptive(context,
          title: Text('PLAYER STATS', style: PixelFonts.title(size: 12)),
          actions: [
            IconButton(
                tooltip: 'Completion history',
                onPressed: () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const HistoryScreen()));
                  if (mounted) await _load();
                },
                icon: const PixelIcon(Icons.history)),
            if (!_timeView)
              IconButton(
                  tooltip: 'Refresh stats',
                  onPressed: _load,
                  icon: const PixelIcon(Icons.refresh)),
          ]),
      body: SafeArea(
          bottom: false,
          top: false,
          child: Column(children: [
            Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Wrap(
                    alignment: WrapAlignment.center,
                    runAlignment: WrapAlignment.center,
                    spacing: 12,
                    children: [
                      ChoiceChip(
                          label: const Text('Quest Progress'),
                          selected: !_timeView,
                          onSelected: (_) {
                            setState(() => _timeView = false);
                            _load();
                          }),
                      ChoiceChip(
                          label: const Text('Time & Focus'),
                          selected: _timeView,
                          onSelected: (_) => setState(() => _timeView = true)),
                    ])),
            Expanded(
                child: _timeView
                    ? TimerStatsView(active: widget.active)
                    : data == null
                        ? Center(
                            child: _error == null
                                ? const CircularProgressIndicator()
                                : TextButton(
                                    onPressed: _load, child: Text(_error!)))
                        : _body(data)),
          ])),
    );
  }

  Widget _body(ProgressStats data) {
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
              16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
          children: [
            TextButton.icon(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const WeeklyProgressScreen())),
                icon: const PixelIcon(Icons.calendar_view_week),
                label: const Text('Weekly targets & review')),
            if (_error != null)
              Text(_error!,
                  style: PixelFonts.body(size: 16, color: PixelColors.fire)),
            _playerHeader(data),
            const SizedBox(height: 24),
            Text('QUEST PROGRESS',
                style: PixelFonts.label(size: 14, color: PixelColors.gold)),
            const SizedBox(height: 12),
            Wrap(
                alignment: WrapAlignment.center,
                runAlignment: WrapAlignment.center,
                spacing: 12,
                children: StatsPeriod.values
                    .map((p) => ChoiceChip(
                          label: Text(
                              p == StatsPeriod.day
                                  ? 'DAY'
                                  : p.name.toUpperCase(),
                              style: PixelFonts.label(
                                  size: 14,
                                  color: _period == p
                                      ? PixelColors.bgCanvas
                                      : PixelColors.textBright)),
                          selectedColor: PixelColors.gold,
                          selected: _period == p,
                          onSelected: (_) => _changeRange(() {
                            _period = p;
                            _selectedDay = null;
                          }),
                        ))
                    .toList()),
            Row(children: [
              IconButton(
                  tooltip: 'Previous period',
                  onPressed: () => _move(range, -1),
                  icon: const PixelIcon(Icons.chevron_left)),
              Expanded(
                  child: Text(title,
                      textAlign: TextAlign.center,
                      style:
                          PixelFonts.body(size: 18, color: PixelColors.gold))),
              IconButton(
                  tooltip: 'Next period',
                  onPressed:
                      range.end.isAfter(today) ? null : () => _move(range, 1),
                  icon: const PixelIcon(Icons.chevron_right)),
            ]),
            if (_anchor != null)
              Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                      onPressed: () => _changeRange(() {
                            _anchor = null;
                            _selectedDay = null;
                          }),
                      child: const Text('Back to current period'))),
            const SizedBox(height: 8),
            LayoutBuilder(builder: (context, constraints) {
              final width = MediaQuery.textScalerOf(context).scale(14) > 21
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 12) / 2;
              return Wrap(spacing: 12, runSpacing: 14, children: [
                _summaryCard(
                    width,
                    'QUESTS DONE',
                    '${summary.completed + summary.mainCompleted + summary.sideCompleted}',
                    Icons.task_alt,
                    PixelColors.emerald),
                _summaryCard(
                    width,
                    'HABIT COMPLETION',
                    summary.score == null ? '—' : '${summary.score!.round()}%',
                    Icons.trending_up,
                    PixelColors.xpBlueBright),
                _summaryCard(width, 'MISSED DAILY', '${summary.missed}',
                    Icons.event_busy, PixelColors.fire),
                _summaryCard(width, 'STREAK NOW', '${data.streak}',
                    Icons.local_fire_department, PixelColors.gold),
              ]);
            }),
            const SizedBox(height: 12),
            Text(
                'Streak: consecutive days with a quest completed. Streak and level always show your current totals.',
                style: PixelFonts.body(size: 16, color: PixelColors.textMuted)),
            const SizedBox(height: 18),
            CompassChart(
                key: ValueKey('quest-compass-${range.start}-${_period.name}'),
                title: 'QUEST PROGRESS',
                totalLabel: 'Completed quests',
                totalValue:
                    '${summary.completed + summary.mainCompleted + summary.sideCompleted}',
                emptyLabel: 'No completed quests in this period.',
                explanation:
                    'Daily counts completed occurrences; Main and Side count completed quests. This is a share of completions, not effort or an overall completion rate.',
                slices: [
                  CompassSlice(
                      'Daily',
                      summary.completed.toDouble(),
                      TrackerColors.blue,
                      '${summary.completed} completed occurrences'),
                  CompassSlice(
                      'Main',
                      summary.mainCompleted.toDouble(),
                      TrackerColors.red,
                      '${summary.mainCompleted} completed quests'),
                  CompassSlice(
                      'Side',
                      summary.sideCompleted.toDouble(),
                      TrackerColors.yellow,
                      '${summary.sideCompleted} completed quests')
                ]),
            const SizedBox(height: 16),
            Text('DAILY QUEST RESULTS',
                style: PixelFonts.label(color: PixelColors.gold)),
            const SizedBox(height: 8),
            Text(
                '${summary.completed} completed · ${summary.pending} pending · ${summary.missed} missed'),
            Text(summary.scheduled == 0
                ? 'No scheduled daily quests. No score for this period.'
                : '${summary.completed}/${summary.scheduled} daily occurrences completed'),
            if (summary.inProgress)
              const Text('Current period • still in progress'),
            const SizedBox(height: 24),
            PixelCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('HABIT COMPLETION TREND (%)',
                      style:
                          PixelFonts.label(size: 14, color: PixelColors.gold)),
                  const SizedBox(height: 16),
                  Text(
                      'Tap a tube for its daily result.${_period == StatsPeriod.month ? ' Swipe for more dates.' : ''}',
                      style: PixelFonts.body(
                          size: 16, color: PixelColors.textMuted)),
                  const SizedBox(height: 24),
                  SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: summary.days
                              .map((d) => _bar(d, today))
                              .toList())),
                  const SizedBox(height: 12),
                  Text(
                      selected == null
                          ? '— means no scheduled quests or a future date.'
                          : '${DateFormat('MMM d').format(selected.day)}: ${selected.completed}/${selected.scheduled} completed • ${selected.missed} missed${selected.pending > 0 ? ' • ${selected.pending} pending' : ''}',
                      style: PixelFonts.body(size: 16)),
                ])),
            const SizedBox(height: 24),
            PixelCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('MAIN & SIDE QUESTS',
                      style:
                          PixelFonts.label(size: 14, color: PixelColors.gold)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 24, runSpacing: 12, children: [
                    _number('MAIN DONE', summary.mainCompleted,
                        PixelColors.emerald),
                    _number('SIDE DONE', summary.sideCompleted,
                        PixelColors.xpBlueBright),
                  ]),
                  const SizedBox(height: 10),
                  Text(
                      'Quest completions in this period. Separate from daily productivity.',
                      style: PixelFonts.body(
                          size: 16, color: PixelColors.textMuted)),
                  const SizedBox(height: 10),
                  Text('${summary.overdue} overdue now',
                      style:
                          PixelFonts.body(size: 18, color: PixelColors.fire)),
                ])),
            const SizedBox(height: 20),
            Text(
                'Score = completed ÷ scheduled daily quests × 100. Misses are counted once, at local midnight. Days without scheduled quests do not reduce your score. Daily history starts when recurrence tracking is enabled.',
                style: PixelFonts.body(size: 16, color: PixelColors.textMuted)),
            TextButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const DailyRecordScreen())),
                icon: const PixelIcon(Icons.history),
                label: const Text('View daily records')),
          ],
        ));
  }

  Widget _playerHeader(ProgressStats data) => PixelCard(
      goldBorder: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
            spacing: 24,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text('LEVEL ${data.xp ~/ 500 + 1}',
                  style: PixelFonts.title(size: 12, color: PixelColors.gold)),
              Text('${data.xp} TOTAL XP',
                  style: PixelFonts.label(
                      size: 14, color: PixelColors.xpBlueBright)),
            ]),
        const SizedBox(height: 18),
        PixelProgressBar(
            value: (data.xp % 500) / 500,
            fillColor: PixelColors.emerald,
            segments: 24),
        const SizedBox(height: 8),
        Text('${data.xp % 500} / 500 XP this level',
            style: PixelFonts.body(size: 16)),
      ]));
  Widget _summaryCard(double width, String label, String value, IconData icon,
          Color color) =>
      SizedBox(
          width: width,
          child: PixelCard(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                PixelIcon(icon, size: 23, color: color),
                const SizedBox(height: 10),
                if (int.tryParse(value.replaceAll('%', '')) != null)
                  PixelCount(
                      value: int.parse(value.replaceAll('%', '')),
                      suffix: value.endsWith('%') ? '%' : '',
                      style: PixelFonts.stat(size: 18, color: color))
                else
                  Text(value, style: PixelFonts.stat(size: 18, color: color)),
                const SizedBox(height: 10),
                Text(label,
                    style: PixelFonts.label(
                        size: 14, color: PixelColors.textMuted),
                    textAlign: TextAlign.center),
              ])));
  Widget _number(String label, int value, Color color) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$value', style: PixelFonts.stat(size: 17, color: color)),
        const SizedBox(height: 6),
        Text(label,
            style: PixelFonts.label(size: 14, color: PixelColors.textMuted)),
      ]);
  Widget _bar(DailyStats d, DateTime today) {
    final future = d.day.isAfter(today);
    final score = future ? null : d.score;
    final chosen = _selectedDay == d.day;
    return Semantics(
        label:
            '${DateFormat('MMM d').format(d.day)}, ${score == null ? 'no score' : '${score.round()} percent'}, ${d.completed} completed, ${d.missed} missed',
        button: true,
        child: InkWell(
          onTap: () => setState(() {
            _selectedDay = d.day;
          }),
          child: SizedBox(
              width: 56,
              child: Column(children: [
                Text(score == null ? '—' : '${score.round()}',
                    style: PixelFonts.body(size: 16)),
                const SizedBox(height: 5),
                PotionTube(
                    key: ValueKey('habit-tube-${d.day}-$_period'),
                    height: 124,
                    selected: chosen,
                    fractions: [
                      score == null ? 0 : score / 100
                    ],
                    colors: [
                      score == 0 ? PixelColors.fire : PixelColors.xpBlueBright
                    ]),
                const SizedBox(height: 5),
                Text('${d.day.day}',
                    style: PixelFonts.body(
                        size: 16,
                        color: chosen
                            ? PixelColors.gold
                            : PixelColors.textBright)),
                Text(DateFormat('E').format(d.day),
                    style: PixelFonts.body(
                        size: 16, color: PixelColors.textMuted)),
              ])),
        ));
  }
}
