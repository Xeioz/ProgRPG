import '../widgets/pixel/pixel_icon.dart';
import 'package:flutter/material.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import 'tasks/quest_progress_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final List<Map<String, Object?>> _records = [];
  QuestType _type = QuestType.daily;
  bool _loading = false, _more = true;
  String? _error;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    if (_loading && !refresh) return;
    final request = ++_request;
    final type = _type;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context
          .read<DatabaseService>()
          .completionHistoryPage(type, offset: refresh ? 0 : _records.length);
      if (!mounted || request != _request) return;
      setState(() {
        if (refresh) _records.clear();
        _records.addAll(page);
        _more = page.length == 50;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Could not load history. Retry');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  void _select(QuestType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _records.clear();
      _more = true;
    });
    _load(refresh: true);
  }

  bool _opening = false;
  Future<void> _openQuest(int id) async {
    if (_opening) return;
    _opening = true;
    try {
      final task = await context.read<DatabaseService>().getTask(id);
      if (!mounted) return;
      if (task == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('This quest is no longer available.')));
        return;
      }
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => QuestProgressScreen(task: task)));
      if (mounted) await _load(refresh: true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not open this quest. Please retry.')));
      }
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: RpgAppBar.adaptive(context,
            title: const Text('Completion history')),
        body: Column(children: [
          Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  for (var i = 0; i < QuestType.values.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: KeyedSubtree(
                        key: ValueKey('history-${QuestType.values[i].name}'),
                        child: PixelFlexTabs<QuestType>(
                          items: [
                            (
                              QuestType.values[i],
                              QuestType.values[i].name.toUpperCase(),
                            ),
                          ],
                          selected: _type,
                          onSelected: _select,
                        ),
                      ),
                    ),
                  ],
                ],
              )),
          Expanded(
              child: RefreshIndicator(
            onRefresh: () => _load(refresh: true),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _records.length + 1,
              itemBuilder: (context, index) {
                if (index == _records.length) {
                  if (_loading) {
                    return const Center(
                        child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator()));
                  }
                  if (_error != null) {
                    return TextButton(onPressed: _load, child: Text(_error!));
                  }
                  if (_records.isEmpty) {
                    return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('No completed ${_type.name} quests yet.'));
                  }
                  return _more
                      ? TextButton(
                          onPressed: _load, child: const Text('Load more'))
                      : const SizedBox(height: 24);
                }
                final record = _records[index];
                final completed =
                    DateTime.tryParse(record['completed_at']?.toString() ?? '');
                return Card(
                    child: ListTile(
                  onTap: _type == QuestType.daily
                      ? null
                      : () => _openQuest(record['task_id'] as int),
                  trailing: _type == QuestType.daily
                      ? null
                      : const PixelIcon(Icons.chevron_right),
                  leading: const PixelIcon(Icons.history),
                  title: Text(record['title'] as String),
                  subtitle: Text(_type == QuestType.daily
                      ? 'Daily occurrence · ${record['day']}'
                      : completed == null
                          ? 'Completed'
                          : DateFormat('MMM d, yyyy · h:mm a')
                              .format(completed.toLocal())),
                ));
              },
            ),
          )),
        ]),
      );
}
