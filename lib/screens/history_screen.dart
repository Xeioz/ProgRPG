import '../widgets/pixel/pixel_icon.dart';
import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';
import '../services/database_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final List<Task> _tasks = [];
  bool _loading = false, _more = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context
          .read<DatabaseService>()
          .completedTasksPage(offset: refresh ? 0 : _tasks.length);
      if (!mounted) return;
      setState(() {
        if (refresh) _tasks.clear();
        _tasks.addAll(page);
        _more = page.length == 50;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load history. Retry');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: RpgAppBar.adaptive(context,
            title: const Text('Completion history')),
        body: RefreshIndicator(
            onRefresh: () => _load(refresh: true),
            child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: _tasks.length + 1,
                itemBuilder: (context, index) {
                  if (index == _tasks.length) {
                    if (_loading) {
                      return const Center(
                          child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator()));
                    }
                    if (_error != null) {
                      return TextButton(onPressed: _load, child: Text(_error!));
                    }
                    if (_tasks.isEmpty) {
                      return const Padding(
                          padding: EdgeInsets.all(24),
                          child:
                              Text('Your completed quests will appear here.'));
                    }
                    return _more
                        ? TextButton(
                            onPressed: _load, child: const Text('Load more'))
                        : const SizedBox(height: 24);
                  }
                  final task = _tasks[index];
                  return Card(
                      child: ListTile(
                          leading: const PixelIcon(Icons.check_circle_outline),
                          title: Text(task.title),
                          subtitle: Text(
                              '${task.goalTitle ?? 'Goal'}\n${task.completedAt == null ? '' : DateFormat('MMM d, yyyy · h:mm a').format(task.completedAt!)}')));
                })),
      );
}
