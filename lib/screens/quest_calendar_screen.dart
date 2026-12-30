import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/pixel_motion.dart';
import '../widgets/tutorial/pip_hint.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/realm_theme.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/quest_month_grid.dart';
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
              offset: more ? _quests.length : 0)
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
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => QuestProgressScreen(task: task)));
    if (mounted) await _load();
  }

  Widget _filters() => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text(
            'Main and Side deadlines. Progress activity is recorded separately in each quest.'),
        const SizedBox(height: 16),
        Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (final type in <QuestType?>[
                null,
                QuestType.main,
                QuestType.side
              ])
                ChoiceChip(
                    label: Text(type == null
                        ? 'All'
                        : type == QuestType.main
                            ? 'Main'
                            : 'Side'),
                    selected: _type == type,
                    onSelected: (_) {
                      setState(() => _type = type);
                      _load();
                    }),
              FilterChip(
                  label: const Text('Show completed'),
                  selected: _completed,
                  onSelected: (value) {
                    setState(() => _completed = value);
                    _load();
                  }),
            ]),
        const SizedBox(height: 16),
        Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              ChoiceChip(
                  label: const Text('Month'),
                  selected: !_unscheduled,
                  onSelected: (_) {
                    setState(() {
                      _unscheduled = false;
                      _quests = [];
                    });
                    _load();
                  }),
              ChoiceChip(
                  label: const Text('Unscheduled'),
                  selected: _unscheduled,
                  onSelected: (_) {
                    setState(() {
                      _unscheduled = true;
                      _quests = [];
                    });
                    _load();
                  }),
            ]),
      ]));
  Widget _calendar() {
    final now = context.read<DatabaseService>().clock();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconButton(
            tooltip: 'Previous month',
            onPressed: _month.year <= 1900 && _month.month == 1
                ? null
                : () => _move(-1),
            icon: const PixelIcon(Icons.chevron_left)),
        Expanded(
            child: Text(DateFormat.yMMMM().format(_month),
                textAlign: TextAlign.center,
                style: PixelFonts.title(color: context.realm.accent))),
        IconButton(
            tooltip: 'Next month',
            onPressed: _month.year >= 2100 && _month.month == 12
                ? null
                : () => _move(1),
            icon: const PixelIcon(Icons.chevron_right))
      ]),
      Center(
          child: TextButton(
              onPressed: () {
                setState(() {
                  _month = DateTime(now.year, now.month);
                  _selected = DateTime(now.year, now.month, now.day);
                });
                _load();
              },
              child: const Text('Today'))),
      const SizedBox(height: 12),
      QuestMonthGrid(
          month: _month,
          selected: _selected,
          today: now,
          quests: _quests,
          onSelect: (day) => setState(() => _selected = day)),
      const SizedBox(height: 16),
      const Text(
          'Gold: Main • Blue: Side. Select a date for its agenda. Today has a blue outline; selection has a gold outline.'),
    ]);
  }

  Widget _agenda() => PixelValues(
      values: const [1],
      entrance: false,
      revision: (_selected, _unscheduled, _type, _completed),
      builder: (context, _, phase) =>
          Opacity(opacity: .75 + phase * .25, child: _agendaBody()));

  Widget _agendaBody() {
    final selected = _unscheduled
        ? _quests
        : _quests
            .where((t) => sameCalendarDay(t.dueDate!.toLocal(), _selected))
            .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_unscheduled ? 'UNSCHEDULED' : DateFormat.yMMMMd().format(_selected),
          style: PixelFonts.title(color: context.realm.accent)),
      const SizedBox(height: 16),
      if (!_loading && selected.isEmpty)
        Text(_unscheduled
            ? 'No unscheduled quests match these filters.'
            : 'No deadlines on this date.'),
      if (!_loading && selected.isEmpty)
        const PipHint(
            message:
                'Pip: Give a Main or Side quest a deadline to see it on your calendar.'),
      for (final task in selected)
        Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PixelCard(
                child: InkWell(
                    onTap: () => _open(task),
                    child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(task.title,
                                  style: PixelFonts.body(size: 19)),
                              const SizedBox(height: 12),
                              Text(
                                  '${task.questType == QuestType.main ? 'MAIN' : 'SIDE'} • ${task.status == TaskStatus.completed ? 'Completed' : task.dueDate != null && task.dueDate!.isBefore(context.read<DatabaseService>().clock()) ? 'Overdue' : 'Pending'}',
                                  style: PixelFonts.label(
                                      color: task.status == TaskStatus.completed
                                          ? PixelColors.emerald
                                          : task.dueDate != null &&
                                                  task.dueDate!.isBefore(context
                                                      .read<DatabaseService>()
                                                      .clock())
                                              ? PixelColors.fire
                                              : context.realm.textMuted)),
                              if (task.dueDate != null) ...[
                                const SizedBox(height: 12),
                                Text(
                                    'Due ${DateFormat('MMM d, yyyy • h:mm a').format(task.dueDate!.toLocal())}')
                              ],
                              if (task.hasProgressTracking) ...[
                                const SizedBox(height: 12),
                                Text(task.progressLabel)
                              ],
                              const SizedBox(height: 16),
                              const Text('Open quest →'),
                            ]))))),
      if (_more)
        TextButton(
            onPressed: _loading ? null : () => _load(more: true),
            child: const Text('Load more quests')),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: RpgAppBar.adaptive(context, title: const Text('QUEST CALENDAR')),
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
                            padding: EdgeInsets.fromLTRB(16, 16, 16,
                                16 + MediaQuery.paddingOf(context).bottom),
                            children: [
                          _filters(),
                          if (_loading) const LinearProgressIndicator(),
                          if (_error != null)
                            TextButton(
                                onPressed: () => _load(), child: Text(_error!)),
                          _calendar(),
                        ])),
                    Expanded(
                        child: ListView(
                            padding: EdgeInsets.fromLTRB(16, 16, 16,
                                16 + MediaQuery.paddingOf(context).bottom),
                            children: [_agenda()])),
                  ]);
            }
            return ListView(
                padding: EdgeInsets.fromLTRB(
                    16, 0, 16, 24 + MediaQuery.paddingOf(context).bottom),
                children: [
                  _filters(),
                  if (_loading) const LinearProgressIndicator(),
                  if (_error != null)
                    TextButton(onPressed: () => _load(), child: Text(_error!)),
                  if (!_unscheduled) ...[
                    _calendar(),
                    const SizedBox(height: 28)
                  ],
                  _agenda()
                ]);
          })));
}
