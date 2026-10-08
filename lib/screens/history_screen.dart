import 'package:flutter/material.dart';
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
  late Future<List<Task>> _history;
  @override
  void initState() {
    super.initState();
    _history = context.read<DatabaseService>().getTasks(status: 'completed');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Completion history')),
    body: FutureBuilder<List<Task>>(
      future: _history,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() {
                _history = context.read<DatabaseService>().getTasks(
                  status: 'completed',
                );
              }),
              child: const Text('Could not load history. Retry'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final tasks = [...snapshot.data!]
          ..sort(
            (a, b) => (b.completedAt ?? DateTime(1970)).compareTo(
              a.completedAt ?? DateTime(1970),
            ),
          );
        if (tasks.isEmpty) {
          return const Center(
            child: Text('Your completed tasks will appear here.'),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: tasks.length,
          itemBuilder: (context, index) {
            final task = tasks[index];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(task.title),
                subtitle: Text(
                  '${task.goalTitle ?? 'Goal'}\n${task.completedAt == null ? '' : DateFormat('MMM d, yyyy · h:mm a').format(task.completedAt!)}',
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
