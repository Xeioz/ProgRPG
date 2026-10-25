import '../widgets/tutorial/pip_hint.dart';
import '../widgets/pixel/pixel_icon.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../models/weekly_progress.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/pixel/rpg_frame.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/quest_link_picker.dart';

class WeeklyProgressScreen extends StatefulWidget {
  const WeeklyProgressScreen({super.key});
  @override
  State<WeeklyProgressScreen> createState() => _WeeklyProgressScreenState();
}

class _WeeklyProgressScreenState extends State<WeeklyProgressScreen>
    with WidgetsBindingObserver {
  late DateTime _week;
  WeeklyProgress? _data;
  bool _loading = true;
  String? _error;
  int _request = 0;
  DatabaseService get _db => context.read<DatabaseService>();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _week = weekStart(_db.clock());
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _request++;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _db.weeklyProgress(_week);
      if (mounted && request == _request) setState(() => _data = data);
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Could not load this week. Retry.');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _target([Map<String, Object?>? target]) async {
    final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            WeeklyTargetEditor(db: _db, week: _week, target: target));
    if (saved == true && mounted) await _load();
  }

  Future<void> _review() async {
    final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            WeeklyReviewEditor(db: _db, week: _week, review: _data?.review));
    if (saved == true && mounted) await _load();
  }

  Future<void> _remove(Map<String, Object?> target) async {
    final remove = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Remove weekly target?'),
                content: const Text('Recorded progress is kept.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep')),
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Remove'))
                ]));
    if (remove != true || !mounted) return;
    setState(() => _loading = true);
    try {
      await _db.deleteWeeklyTarget(
          target['id'] as int, target['revision'] as int);
      await _load();
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _copy() async {
    setState(() => _loading = true);
    try {
      final count = await _db.copyPreviousWeeklyTargets(_week);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(count == 0
                ? 'No new targets to copy. Existing targets were kept.'
                : 'Copied $count targets. Adjust them for this week.')));
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  void _move(int direction) {
    setState(() {
      _week = DateTime(_week.year, _week.month, _week.day + direction * 7);
      _data = null;
    });
    _load();
  }

  Widget _metric(String name, double value, String unit, double previous) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(name.toUpperCase(),
            style: PixelFonts.label(color: PixelColors.textMuted)),
        const SizedBox(height: 12),
        Text('${formatQuantity(value)} $unit',
            style: PixelFonts.stat(color: PixelColors.xpBlueBright)),
        const SizedBox(height: 8),
        Text('Previous week: ${formatQuantity(previous)} $unit',
            style: PixelFonts.body(color: PixelColors.textMuted)),
      ]);
  @override
  Widget build(BuildContext context) {
    final data = _data;
    final current = weekStart(_db.clock());
    final editable = !_week.isBefore(current), future = _week.isAfter(current);
    final end = DateTime(_week.year, _week.month, _week.day + 6);
    return Scaffold(
        appBar:
            RpgAppBar.adaptive(context, title: const Text('WEEKLY PROGRESS')),
        body: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  const Text(
                      'Plan your week. Check what changed. Choose your next step.'),
                  const SizedBox(height: 20),
                  Row(children: [
                    IconButton(
                        tooltip: 'Previous week',
                        onPressed: _loading || _week.year <= 1900
                            ? null
                            : () => _move(-1),
                        icon: const PixelIcon(Icons.chevron_left)),
                    Expanded(
                        child: Text(
                            '${DateFormat('MMM d').format(_week)} – ${DateFormat('MMM d, yyyy').format(end)}',
                            textAlign: TextAlign.center,
                            style: PixelFonts.body(color: PixelColors.gold))),
                    IconButton(
                        tooltip: 'Next week',
                        onPressed: _loading || _week.year >= 2100
                            ? null
                            : () => _move(1),
                        icon: const PixelIcon(Icons.chevron_right))
                  ]),
                  Center(
                      child: TextButton(
                          onPressed: _loading
                              ? null
                              : () {
                                  setState(() {
                                    _week = current;
                                    _data = null;
                                  });
                                  _load();
                                },
                          child: const Text('This week'))),
                  if (_loading) const LinearProgressIndicator(),
                  if (_error != null)
                    TextButton(onPressed: _load, child: Text(_error!)),
                  if (data != null) ...[
                    const SizedBox(height: 20),
                    Text('WEEKLY TARGETS',
                        style: PixelFonts.title(color: PixelColors.gold)),
                    const SizedBox(height: 12),
                    Text(editable
                        ? 'Targets organize effort; changing them awards no XP.'
                        : 'Past targets are read-only. Corrected activity can still update their results.'),
                    const SizedBox(height: 16),
                    if (data.targets.isEmpty)
                      const Text(
                          'No targets set for this week. Start with one realistic target.'),
                    if (data.targets.isEmpty)
                      const PipHint(
                          message:
                              'Pip: Choose one achievable weekly target, then review what helped you move forward.'),
                    for (final target in data.targets)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: PixelCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(target['title'] as String,
                                        style: PixelFonts.body(size: 19)),
                                    const SizedBox(height: 12),
                                    Text(
                                        '${formatQuantity((target['actual'] as num).toDouble())} / ${formatQuantity((target['target'] as num).toDouble())} ${target['unit']}',
                                        style: PixelFonts.body(
                                            color: (target['actual'] as num) >=
                                                    (target['target'] as num)
                                                ? PixelColors.emerald
                                                : PixelColors.xpBlueBright)),
                                    const SizedBox(height: 16),
                                    PixelProgressBar(
                                        value: ((target['actual'] as num) /
                                                (target['target'] as num))
                                            .clamp(0, 1)
                                            .toDouble(),
                                        fillColor: PixelColors.emerald),
                                    if (editable) ...[
                                      const SizedBox(height: 16),
                                      Wrap(
                                          spacing: 12,
                                          runSpacing: 12,
                                          children: [
                                            TextButton(
                                                onPressed: _loading
                                                    ? null
                                                    : () => _target(target),
                                                child:
                                                    const Text('Edit target')),
                                            TextButton(
                                                onPressed: _loading
                                                    ? null
                                                    : () => _remove(target),
                                                child:
                                                    const Text('Remove target'))
                                          ])
                                    ],
                                  ]))),
                    if (editable)
                      PixelButton(
                          label: 'Add weekly target',
                          onPressed: _loading ? null : () => _target()),
                    if (editable)
                      TextButton(
                          onPressed: _loading ? null : _copy,
                          child: const Text('Copy previous week targets')),
                    const SizedBox(height: 28),
                    PixelCard(
                        goldBorder: true,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                  future
                                      ? 'PLANNED WEEK'
                                      : _week == current
                                          ? 'WEEK SO FAR'
                                          : 'WEEK IN REVIEW',
                                  style: PixelFonts.title(
                                      color: PixelColors.gold)),
                              const SizedBox(height: 24),
                              _metric('Focus', data.totals['focus']!, 'min',
                                  data.previous['focus']!),
                              const SizedBox(height: 24),
                              _metric('Daily quests', data.totals['daily']!,
                                  'done', data.previous['daily']!),
                              const SizedBox(height: 10),
                              Text(data.totals['scheduled'] == 0
                                  ? 'No scheduled Daily quests in elapsed days.'
                                  : '${formatQuantity(data.totals['daily']!)} of ${formatQuantity(data.totals['scheduled']!)} scheduled Daily quests completed in elapsed days.'),
                              const SizedBox(height: 24),
                              _metric('Main & Side', data.totals['projects']!,
                                  'done', data.previous['projects']!),
                              const SizedBox(height: 24),
                              _metric('Milestones', data.totals['milestones']!,
                                  'done', data.previous['milestones']!),
                              const SizedBox(height: 20),
                              const Text(
                                  'Current weeks are partial. Previous-week totals cover the full week. Saved timer time may lag a running timer by its checkpoint interval.'),
                            ])),
                    const SizedBox(height: 28),
                    if (data.quantities.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      Text('MEASURABLE PROGRESS',
                          style: PixelFonts.title(color: PixelColors.gold)),
                      const SizedBox(height: 16),
                      for (final row in data.quantities)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: PixelCard(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                  Text(row['title'] as String),
                                  const SizedBox(height: 12),
                                  Text(
                                      '${formatQuantity((row['amount'] as num).toDouble())} ${row['unit']}',
                                      style: PixelFonts.body(
                                          color: PixelColors.xpBlueBright))
                                ]))),
                      const Text(
                          'Quantities stay separate by quest; pages, repetitions and minutes are not added together.'),
                    ],
                    const SizedBox(height: 28),
                    Text('REFLECTION',
                        style: PixelFonts.title(color: PixelColors.gold)),
                    const SizedBox(height: 16),
                    if (data.review case final review?)
                      PixelCard(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final field in {
                                  'wins': 'Wins',
                                  'blockers': 'Blockers',
                                  'next_step': 'Next step'
                                }.entries)
                                  if ((review[field.key] as String)
                                      .isNotEmpty) ...[
                                    Text(field.value.toUpperCase(),
                                        style: PixelFonts.label(
                                            color: PixelColors.gold)),
                                    const SizedBox(height: 12),
                                    Text(review[field.key] as String,
                                        style: PixelFonts.body()
                                            .copyWith(height: 1.6)),
                                    const SizedBox(height: 24),
                                  ],
                                Text(
                                    'Saved ${DateFormat.yMMMd().add_jm().format(DateTime.parse(review['updated_at'] as String).toLocal())}',
                                    style: PixelFonts.label(
                                        color: PixelColors.textMuted)),
                              ]))
                    else
                      Text(future
                          ? 'Return when this week starts to write a review.'
                          : 'What moved forward, what got in the way, and what will you try next?'),
                    if (!future) ...[
                      const SizedBox(height: 16),
                      PixelButton(
                          label: data.review == null
                              ? 'Write weekly review'
                              : 'Edit weekly review',
                          onPressed: _loading ? null : _review)
                    ],
                    const SizedBox(height: 28),
                    Text('PROGRESS BADGES',
                        style: PixelFonts.title(color: PixelColors.gold)),
                    const SizedBox(height: 12),
                    const Text(
                        'Permanent cosmetic achievements. No extra XP, claims or shop purchases.'),
                    const SizedBox(height: 16),
                    for (final badge in progressBadges)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: PixelCard(
                              goldBorder: data.badges.contains(badge.id),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                        '${data.badges.contains(badge.id) ? '★' : '◇'} ${badge.title}',
                                        style: PixelFonts.body(
                                            color:
                                                data.badges.contains(badge.id)
                                                    ? PixelColors.gold
                                                    : PixelColors.textMuted)),
                                    const SizedBox(height: 12),
                                    Text(badge.description),
                                    const SizedBox(height: 8),
                                    Text(data.badges.contains(badge.id)
                                        ? 'Earned'
                                        : 'Locked')
                                  ]))),
                  ],
                  const SizedBox(height: 32),
                ])));
  }
}

class WeeklyTargetEditor extends StatefulWidget {
  final DatabaseService db;
  final DateTime week;
  final Map<String, Object?>? target;
  const WeeklyTargetEditor(
      {super.key, required this.db, required this.week, this.target});
  @override
  State<WeeklyTargetEditor> createState() => _WeeklyTargetEditorState();
}

class _WeeklyTargetEditorState extends State<WeeklyTargetEditor> {
  late String _metric = widget.target?['metric'] as String? ?? 'focus';
  late final _amount = TextEditingController(
      text: widget.target == null
          ? ''
          : formatQuantity((widget.target!['target'] as num).toDouble()));
  Task? _quest;
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final task = await Navigator.push<Task>(
        context,
        MaterialPageRoute(
            builder: (_) =>
                QuestLinkPicker(db: widget.db, quantityOnly: true)));
    if (mounted && task != null) setState(() => _quest = task);
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        (_metric == 'quantity' && widget.target == null && _quest == null)) {
      setState(() =>
          _error = 'Choose a quest when needed and enter a positive target.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.db.saveWeeklyTarget(widget.week, _metric, amount,
          taskId: widget.target?['task_id'] as int? ?? _quest?.id ?? 0,
          expectedRevision: widget.target?['revision'] as int?);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_saving,
      child: AlertDialog(
          shape: const RpgBorder(),
          title: Text(widget.target == null ? 'WEEKLY TARGET' : 'EDIT TARGET'),
          content: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                if (widget.target == null)
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    for (final metric in weeklyMetrics.entries)
                      ChoiceChip(
                          label: Text(const {
                            'focus': 'Focus',
                            'daily': 'Daily',
                            'projects': 'Main / Side',
                            'milestones': 'Milestones',
                            'quantity': 'Quantity'
                          }[metric.key]!),
                          selected: _metric == metric.key,
                          onSelected: _saving
                              ? null
                              : (_) => setState(() => _metric = metric.key))
                  ])
                else
                  Text(widget.target!['title'] as String),
                if (_metric == 'quantity' && widget.target == null) ...[
                  const SizedBox(height: 20),
                  Text(_quest?.title ?? 'Choose a quantity quest'),
                  TextButton(
                      onPressed: _saving ? null : _choose,
                      child: const Text('Choose quantity quest'))
                ],
                const SizedBox(height: 24),
                TextField(
                    controller: _amount,
                    enabled: !_saving,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        labelText: 'Weekly amount',
                        helperText: widget.target?['unit'] as String? ??
                            (_metric == 'quantity'
                                ? _quest?.unit
                                : _metric == 'focus'
                                    ? 'minutes'
                                    : 'completions'))),
                const SizedBox(height: 20),
                const Text(
                    'Week runs Monday–Sunday. Targets do not change the quest target or award XP.'),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(_error!, style: PixelFonts.body(color: PixelColors.fire))
                ],
              ])),
          actions: [
            TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('Cancel')),
            TextButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save target'))
          ]));
}

class WeeklyReviewEditor extends StatefulWidget {
  final DatabaseService db;
  final DateTime week;
  final Map<String, Object?>? review;
  const WeeklyReviewEditor(
      {super.key, required this.db, required this.week, this.review});
  @override
  State<WeeklyReviewEditor> createState() => _WeeklyReviewEditorState();
}

class _WeeklyReviewEditorState extends State<WeeklyReviewEditor> {
  late final _wins =
      TextEditingController(text: widget.review?['wins'] as String? ?? '');
  late final _blockers =
      TextEditingController(text: widget.review?['blockers'] as String? ?? '');
  late final _next =
      TextEditingController(text: widget.review?['next_step'] as String? ?? '');
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    _wins.dispose();
    _blockers.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.db.saveWeeklyReview(widget.week,
          wins: _wins.text,
          blockers: _blockers.text,
          nextStep: _next.text,
          expectedRevision: widget.review?['revision'] as int?);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_saving,
      child: AlertDialog(
          shape: const RpgBorder(),
          title: const Text('WEEKLY REFLECTION'),
          content: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                const Text(
                    'A useful next step matters more than a perfect week.'),
                const SizedBox(height: 24),
                for (final field in [
                  (_wins, 'Wins', 'What moved forward?'),
                  (_blockers, 'Blockers', 'What got in the way?'),
                  (_next, 'Next step', 'What will you try?')
                ]) ...[
                  TextField(
                      controller: field.$1,
                      enabled: !_saving,
                      maxLength: 2000,
                      minLines: 2,
                      maxLines: 5,
                      decoration: InputDecoration(
                          labelText: field.$2,
                          helperText: field.$3,
                          helperMaxLines: 3)),
                  const SizedBox(height: 28),
                ],
                if (_error != null)
                  Text(_error!,
                      style: PixelFonts.body(color: PixelColors.fire)),
              ])),
          actions: [
            TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('Cancel')),
            TextButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save review'))
          ]));
}
