import 'dart:async';
import 'package:flutter/material.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import 'pixel/rpg_app_bar.dart';
import 'pixel/pixel_widgets.dart';

class QuestLinkPicker extends StatefulWidget {
  final DatabaseService db;
  final bool quantityOnly;
  final bool priorityOnly;
  const QuestLinkPicker(
      {super.key,
      required this.db,
      this.quantityOnly = false,
      this.priorityOnly = false});
  @override
  State<QuestLinkPicker> createState() => _QuestLinkPickerState();
}

class _QuestLinkPickerState extends State<QuestLinkPicker> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Task> _tasks = [];
  bool _loading = true, _more = false;
  String? _error;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _request++;
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.db.linkableQuests(
          search: _search.text,
          offset: more ? _tasks.length : 0,
          quantityOnly: widget.quantityOnly,
          pendingOnly: widget.priorityOnly);
      if (mounted && request == _request) {
        setState(() {
          _tasks = more ? [..._tasks, ...rows] : rows;
          _more = rows.length == 100;
        });
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Could not load quests. Retry.');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: RpgAppBar.adaptive(context, title: const Text('CHOOSE QUEST')),
      body: SafeArea(
          top: false,
          child: Column(children: [
            Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                    controller: _search,
                    maxLength: 200,
                    decoration:
                        const InputDecoration(labelText: 'Search quests'),
                    onChanged: (_) {
                      _debounce?.cancel();
                      _debounce = Timer(
                          const Duration(milliseconds: 300), () => _load());
                    })),
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              TextButton(onPressed: () => _load(), child: Text(_error!)),
            Expanded(
                child: ListView(padding: const EdgeInsets.all(16), children: [
              if (!_loading && _tasks.isEmpty)
                const Text('No matching quests. Create a quest first.'),
              for (final task in _tasks)
                Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: PixelCard(
                        child: InkWell(
                            onTap: _loading
                                ? null
                                : () => Navigator.pop(context, task),
                            child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(task.title,
                                          style: PixelFonts.body(size: 19)),
                                      const SizedBox(height: 10),
                                      Text(
                                          '${task.questType.name.toUpperCase()} • ${task.hasProgressTracking ? task.progressLabel : 'Checkbox'}'),
                                    ]))))),
              if (_more)
                TextButton(
                    onPressed: _loading ? null : () => _load(more: true),
                    child: const Text('Load more quests')),
            ])),
          ])));
}
