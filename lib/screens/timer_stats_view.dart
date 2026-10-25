import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/compass_chart.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../widgets/pixel/potion_tube.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/progress_stats.dart';
import '../models/timer_stats.dart';
import '../providers/timer_provider.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';

String timeLabel(int milliseconds) {
  final minutes = milliseconds ~/ 60000;
  if (milliseconds > 0 && minutes == 0) return '<1m';
  return minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h ${minutes % 60}m';
}

class TimerStatsView extends StatefulWidget {
  final Future<TimerStats> Function()? load;
  final bool active;
  const TimerStatsView({super.key, this.load, this.active = true});
  @override
  State<TimerStatsView> createState() => _TimerStatsViewState();
}

class _TimerStatsViewState extends State<TimerStatsView>
    with WidgetsBindingObserver {
  TimerStats? _data;
  String? _error;
  StatsPeriod _period = StatsPeriod.week;
  DateTime? _anchor, _selected;
  bool _loading = false, _reload = false;
  int _request = 0;
  Timer? _refresh;
  static const _colors = {
    'focus': TrackerColors.blue,
    'busy': TrackerColors.red,
    'open': TrackerColors.orange,
    'break': TrackerColors.yellow
  };
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _refresh = Timer.periodic(const Duration(minutes: 1), (_) {
      if (widget.active) _load();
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
      TimerStats data;
      if (widget.load != null) {
        data = await widget.load!();
      } else {
        final db = context.read<DatabaseService>();
        await context.read<TimerProvider>().command('tick');
        final range = StatsRange.forDate(_anchor ?? db.clock(), _period);
        data = TimerStats(
            asOf: db.clock(),
            times: await db.timerTimeRecords(
                start: localDay(range.start), end: localDay(range.end)),
            sessions: await db.timerSessionRecords(
                start: range.start, end: range.end));
      }
      if (mounted && request == _request) {
        setState(() {
          _data = data;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Could not load timer records. Tap to retry.');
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
  void didUpdateWidget(covariant TimerStatsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.active) _load();
  }

  @override
  void dispose() {
    _refresh?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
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
    if (data == null) {
      return Center(
          child: _error == null
              ? const CircularProgressIndicator()
              : TextButton(onPressed: _load, child: Text(_error!)));
    }
    final range = StatsRange.forDate(_anchor ?? data.asOf, _period);
    final days = range.days;
    final ended = data.ended(range);
    final maxTime = days.fold<int>(
        1,
        (v, d) => math.max(
            v,
            _colors.keys.fold<int>(
                0,
                (sum, m) =>
                    sum +
                    data.time(m, StatsRange.forDate(d, StatsPeriod.day)))));
    return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (_error != null)
                TextButton(onPressed: _load, child: Text(_error!)),
              Text('TIME & FOCUS',
                  style: PixelFonts.title(size: 11, color: PixelColors.gold)),
              const SizedBox(height: 12),
              Text(
                  'Recorded time, separate from daily habit completion. Pull down to refresh.',
                  style:
                      PixelFonts.body(size: 16, color: PixelColors.textMuted)),
              const SizedBox(height: 16),
              Wrap(
                  alignment: WrapAlignment.center,
                  runAlignment: WrapAlignment.center,
                  spacing: 12,
                  children: StatsPeriod.values
                      .map((p) => ChoiceChip(
                          label: Text(p.name.toUpperCase(),
                              style: PixelFonts.label(
                                  size: 14,
                                  color: p == _period
                                      ? PixelColors.bgCanvas
                                      : PixelColors.textBright)),
                          selectedColor: PixelColors.gold,
                          selected: p == _period,
                          onSelected: (_) => _changeRange(() {
                                _period = p;
                                _selected = null;
                              })))
                      .toList()),
              Row(children: [
                IconButton(
                    tooltip: 'Previous period',
                    onPressed: () => _changeRange(() {
                          _anchor = DateTime(range.start.year,
                              range.start.month, range.start.day - 1);
                          _selected = null;
                        }),
                    icon: const PixelIcon(Icons.chevron_left)),
                Expanded(
                    child: Text(
                        _period == StatsPeriod.month
                            ? DateFormat('MMMM yyyy').format(range.start)
                            : _period == StatsPeriod.day
                                ? DateFormat('MMM d, yyyy').format(range.start)
                                : '${DateFormat('MMM d').format(range.start)} – ${DateFormat('MMM d, yyyy').format(days.last)}',
                        textAlign: TextAlign.center,
                        style: PixelFonts.body(
                            size: 18, color: PixelColors.gold))),
                IconButton(
                    tooltip: 'Next period',
                    onPressed: range.end.isAfter(calendarDate(data.asOf))
                        ? null
                        : () => _changeRange(() {
                              _anchor = range.end;
                              _selected = null;
                            }),
                    icon: const PixelIcon(Icons.chevron_right))
              ]),
              if (_anchor != null)
                TextButton(
                    onPressed: () => _changeRange(() {
                          _anchor = null;
                          _selected = null;
                        }),
                    child: const Text('Back to current period')),
              const SizedBox(height: 12),
              CompassChart(
                  centerLabel: 'RECORDED',
                  key: ValueKey('timer-compass-${range.start}-${_period.name}'),
                  title: 'TIME & FOCUS',
                  totalLabel: 'Total recorded time',
                  totalValue: timeLabel(_colors.keys.fold<int>(
                      0, (sum, mode) => sum + data.time(mode, range))),
                  emptyLabel: 'No recorded time in this period.',
                  explanation:
                      'Focus, Busy and Open show active recorded time. Break is separate and is included in this total. Pauses are excluded.',
                  slices: [
                    for (final e in _colors.entries)
                      CompassSlice(
                          e.key[0].toUpperCase() + e.key.substring(1),
                          data.time(e.key, range).toDouble(),
                          e.value,
                          '${timeLabel(data.time(e.key, range))} (${(data.time(e.key, range) / 1000).toStringAsFixed(1)} seconds)',
                          ringLabel: timeLabel(data.time(e.key, range)))
                  ]),
              const SizedBox(height: 24),
              PixelCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Center(
                        child: Text('DAILY TIME',
                            style: PixelFonts.label(
                                size: 14, color: PixelColors.gold))),
                    const SizedBox(height: 12),
                    Wrap(
                        alignment: WrapAlignment.center,
                        runSpacing: 12,
                        spacing: 12,
                        children: _colors.entries
                            .map((e) =>
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  Container(
                                      width: 8, height: 8, color: e.value),
                                  const SizedBox(width: 5),
                                  Text(e.key, style: PixelFonts.body(size: 16))
                                ]))
                            .toList()),
                    const SizedBox(height: 18),
                    SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: days.map((d) {
                              final daily =
                                  StatsRange.forDate(d, StatsPeriod.day);
                              final values = _colors.keys
                                  .map((m) => data.time(m, daily))
                                  .toList();
                              return Semantics(
                                  button: true,
                                  label:
                                      '${DateFormat('MMM d').format(d)}, ${timeLabel(values.fold(0, (a, b) => a + b))} recorded',
                                  child: InkWell(
                                      onTap: () =>
                                          setState(() => _selected = d),
                                      child: SizedBox(
                                          width: 56,
                                          child: Column(children: [
                                            PotionTube(
                                                key: ValueKey(
                                                    'time-tube-$d-$_period'),
                                                height: 140,
                                                selected: _selected == d,
                                                fractions: values
                                                    .map((v) => v / maxTime)
                                                    .toList(),
                                                colors:
                                                    _colors.values.toList()),
                                            const SizedBox(height: 8),
                                            Text('${d.day}',
                                                style: PixelFonts.body(
                                                    size: 16,
                                                    color: _selected == d
                                                        ? PixelColors.gold
                                                        : PixelColors
                                                            .textBright)),
                                            Text(DateFormat('E').format(d),
                                                style:
                                                    PixelFonts.body(size: 16)),
                                          ]))));
                            }).toList())),
                    const SizedBox(height: 16),
                    Text(
                        _selected == null
                            ? 'Tap a day to see its breakdown. Swipe for more dates.'
                            : '${DateFormat('MMM d').format(_selected!)}: ${_colors.keys.map((m) => '$m ${timeLabel(data.time(m, StatsRange.forDate(_selected!, StatsPeriod.day)))}').join(' • ')}',
                        style: PixelFonts.body(size: 16)),
                  ])),
              const SizedBox(height: 24),
              PixelCard(
                  goldBorder: true,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SESSION RESULTS',
                            style: PixelFonts.label(
                                size: 14, color: PixelColors.gold)),
                        const SizedBox(height: 12),
                        Text(
                            '${ended.where((r) => r['state'] == 'completed').length} countdown targets completed',
                            style: PixelFonts.body(size: 18)),
                        Text(
                            '${ended.where((r) => r['state'] == 'ended' && r['mode'] != 'open').length} countdowns ended early',
                            style: PixelFonts.body(size: 18)),
                        Text(
                            '${ended.where((r) => r['state'] == 'ended' && r['mode'] == 'open').length} Open sessions ended',
                            style: PixelFonts.body(size: 18)),
                        const SizedBox(height: 12),
                        Text('${data.paid('xp', range)} XP earned',
                            style: PixelFonts.body(
                                size: 19, color: PixelColors.emerald)),
                        Text(
                            'Results and paid rewards use the session end date. Active sessions contribute time only. Breaks and pauses earn no rewards.',
                            style: PixelFonts.body(
                                size: 16, color: PixelColors.textMuted)),
                      ])),
              const SizedBox(height: 16),
              Text(
                  'Time is split at phone-local midnight. Break time is shown separately; paused time is excluded.',
                  style:
                      PixelFonts.body(size: 16, color: PixelColors.textMuted)),
            ]));
  }
}
