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
import '../widgets/pixel/rpg_frame.dart';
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

  Widget _filters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelFlexTabs<QuestType?>(
            style: PixelFlexTabStyle.ropeChip,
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
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 268),
              child: RpgFrame(
                style: RpgFrameStyle.woodBanner,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 3),
                child: InkWell(
                  onTap: () {
                    setState(() => _completed = !_completed);
                    _load();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_completed) ...[
                          const PixelIcon(
                            Icons.check,
                            size: 16,
                            color: Color(0xFFFFD86B),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            'Show completed',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PixelFonts.label(
                              size: 14,
                              color: _completed
                                  ? const Color(0xFFFFD86B)
                                  : const Color(0xFFF3E4C8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          PixelFlexTabs<bool>(
            style: PixelFlexTabStyle.ropeChip,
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
        ],
      ),
    );
  }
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
      const SizedBox(height: 4),
      Center(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: RpgNineSlice(
                  asset: 'assets/ui/btn_wood_oak.png',
                  imgWidth: 116,
                  imgHeight: 38,
                  left: 16,
                  top: 10,
                  right: 16,
                  bottom: 10,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _month = DateTime(now.year, now.month);
                  _selected = DateTime(now.year, now.month, now.day);
                });
                _load();
              },
              style: TextButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: const Color(0xFFFFF2D6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 10,
                ),
                minimumSize: const Size(96, 40),
              ),
              child: Text(
                'Today',
                style: PixelFonts.label(
                  size: 14,
                  color: const Color(0xFFFFF2D6),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      QuestMonthGrid(
          month: _month,
          selected: _selected,
          today: now,
          quests: _quests,
          onSelect: (day) => setState(() => _selected = day)),
      const SizedBox(height: 12),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 6,
        children: [
          _legendDot(context.realm.accent, 'Main'),
          _legendDot(context.realm.secondary, 'Side'),
          _legendDot(context.realm.danger, 'Urgent'),
          _legendDot(context.realm.positive, 'Done'),
        ],
      ),
    ]);
  }

  Widget _legendDot(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: PixelFonts.body(size: 13, color: context.realm.textMuted),
            ),
          ),
        ],
      );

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
        Builder(builder: (context) {
          final now = context.read<DatabaseService>().clock();
          final palette = context.realm;
          final overdue = task.status == TaskStatus.pending &&
              task.dueDate != null &&
              task.dueDate!.isBefore(now);
          final urgent = isBurningDeadline(task, now);
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: PixelCard(
              goldBorder: urgent,
              child: InkWell(
                onTap: () => _open(task),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              style: PixelFonts.body(
                                size: 19,
                                color: palette.textBright,
                              ),
                            ),
                          ),
                          if (urgent)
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
                                  size: 12,
                                  color: palette.danger,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${task.questType == QuestType.main ? 'MAIN' : 'SIDE'} • ${task.status == TaskStatus.completed ? 'Completed' : overdue ? 'Overdue' : urgent ? 'Burning deadline' : 'Pending'}',
                        style: PixelFonts.label(
                          color: task.status == TaskStatus.completed
                              ? palette.positive
                              : overdue
                                  ? palette.danger
                                  : urgent
                                      ? palette.warning
                                      : palette.textMuted,
                        ),
                      ),
                      if (task.dueDate != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Due ${DateFormat('MMM d, yyyy • h:mm a').format(task.dueDate!.toLocal())}',
                          style: PixelFonts.body(
                            size: 15,
                            color: palette.textBright,
                          ),
                        ),
                      ],
                      if (task.hasProgressTracking) ...[
                        const SizedBox(height: 8),
                        Text(
                          task.progressLabel,
                          style: PixelFonts.body(
                            size: 15,
                            color: palette.secondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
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
