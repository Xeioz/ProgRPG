import '../widgets/pixel/pixel_icon.dart';
import 'tasks/quest_progress_screen.dart';
import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../models/task.dart';
import 'tasks/task_form_screen.dart';
import '../theme/pixel_theme.dart';
import '../widgets/quest_type_selector.dart';

class QuestBoardScreen extends StatefulWidget {
  final QuestType initialType;
  final bool manageInitially;
  const QuestBoardScreen(
      {super.key,
      this.initialType = QuestType.daily,
      this.manageInitially = false});
  @override
  State<QuestBoardScreen> createState() => _QuestBoardScreenState();
}

class _QuestBoardScreenState extends State<QuestBoardScreen> {
  late bool _manage;
  late QuestType _type;
  @override
  void initState() {
    super.initState();
    _manage = widget.manageInitially;
    _type = widget.initialType;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TaskProvider>().fetchTasks();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_manage) {
      return TaskFormScreen(
          initialType: _type, onManage: () => setState(() => _manage = true));
    }
    final provider = context.watch<TaskProvider>();
    final tasks = provider.tasks.where((t) => t.questType == _type).toList();
    return Scaffold(
        appBar: RpgAppBar.adaptive(context,
            title: Text('QUEST BOARD', style: PixelFonts.title(size: 12))),
        body: Column(children: [
          Padding(
              padding: const EdgeInsets.all(16),
              child: QuestTypeSelector(
                  value: _type, onChanged: (v) => setState(() => _type = v))),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FilledButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                TaskFormScreen(initialType: _type)));
                    if (mounted) provider.fetchTasks();
                  },
                  icon: const PixelIcon(Icons.add),
                  label: const Text('Create a quest'))),
          if (provider.errorMessage != null)
            Padding(
                padding: const EdgeInsets.all(12),
                child: Text(provider.errorMessage!)),
          Expanded(
              child: provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: provider.fetchTasks,
                      child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: tasks.isEmpty ? 1 : tasks.length,
                          itemBuilder: (context, i) {
                            if (tasks.isEmpty) {
                              return Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text('No ${_type.name} quests yet.',
                                      style: PixelFonts.body(size: 19)));
                            }
                            final task = tasks[i];
                            return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                    title: Text(task.title,
                                        style: PixelFonts.body(size: 19)),
                                    subtitle: Text(task.hasProgressTracking
                                        ? task.progressLabel
                                        : task.status == TaskStatus.completed
                                            ? 'Completed'
                                            : 'Pending'),
                                    trailing: const PixelIcon(
                                        Icons.edit_outlined,
                                        color: PixelColors.gold),
                                    onTap: () async {
                                      await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) =>
                                                  task.hasProgressTracking
                                                      ? QuestProgressScreen(
                                                          task: task)
                                                      : TaskFormScreen(
                                                          existingTask: task)));
                                      if (mounted) provider.fetchTasks();
                                    }));
                          }))),
        ]));
  }
}
