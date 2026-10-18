import '../../theme/pixel_theme.dart';
import 'package:flutter/material.dart';
import '../../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import '../../providers/goal_provider.dart';
import '../../providers/task_provider.dart';
import '../../models/goal.dart';
import '../../models/task.dart';
import '../../widgets/task_item_tile.dart';
import '../tasks/task_form_screen.dart';

class GoalDetailScreen extends StatefulWidget {
  final int goalId;
  final String goalTitle;

  const GoalDetailScreen({
    super.key,
    required this.goalId,
    required this.goalTitle,
  });

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refresh();
    });
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<GoalProvider>().fetchGoals(),
      context.read<TaskProvider>().fetchTasks(),
    ]);
  }

  /// Shows a bottom-sheet dialog to edit the goal's title, description, and target date.
  void _showEditGoalDialog(Goal goal) {
    final titleController = TextEditingController(text: goal.title);
    final descController = TextEditingController(text: goal.description ?? '');
    DateTime? selectedDate = goal.targetDate;
    String selectedStatus = goal.status;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.edit_outlined, color: Color(0xFF2563EB)),
                      SizedBox(width: 8),
                      Text(
                        'Edit Goal',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Goal Title *',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Description (Optional)',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Status selector
                  Row(
                    children: [
                      const Text(
                        'Status:',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(width: 12),
                      _buildStatusChip(
                          'active',
                          'Active',
                          const Color(0xFF22C55E),
                          selectedStatus,
                          setModalState,
                          (v) => selectedStatus = v),
                      const SizedBox(width: 8),
                      _buildStatusChip(
                          'completed',
                          'Completed',
                          const Color(0xFF2563EB),
                          selectedStatus,
                          setModalState,
                          (v) => selectedStatus = v),
                      const SizedBox(width: 8),
                      _buildStatusChip(
                          'archived',
                          'Archived',
                          const Color(0xFF94A3B8),
                          selectedStatus,
                          setModalState,
                          (v) => selectedStatus = v),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      selectedDate == null
                          ? 'Set Target Date'
                          : 'Target: ${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}',
                    ),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        builder: pixelDatePickerBuilder,
                        context: context,
                        initialDate: selectedDate ??
                            DateTime.now().add(const Duration(days: 14)),
                        firstDate:
                            DateTime.now().subtract(const Duration(days: 365)),
                        lastDate:
                            DateTime.now().add(const Duration(days: 365 * 5)),
                      );
                      if (picked != null && mounted) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      if (titleController.text.trim().isEmpty) return;
                      final modalNavigator = Navigator.of(ctx);
                      final success = await ctx.read<GoalProvider>().updateGoal(
                            widget.goalId,
                            titleController.text.trim(),
                            descController.text.trim().isEmpty
                                ? null
                                : descController.text.trim(),
                            selectedDate,
                            selectedStatus,
                          );
                      if (success && mounted) {
                        modalNavigator.pop();
                        await _refresh();
                      }
                    },
                    child: const Text('Save Changes',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatusChip(
    String value,
    String label,
    Color color,
    String selected,
    StateSetter setModalState,
    ValueChanged<String> onSelect,
  ) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => setModalState(() => onSelect(value)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected ? color : color.withValues(alpha: 0.4)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : color,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goalProvider = context.watch<GoalProvider>();
    final taskProvider = context.watch<TaskProvider>();

    // Safely find the current goal from the provider list
    Goal? goal;
    try {
      goal = goalProvider.goals.firstWhere((g) => g.id == widget.goalId);
    } catch (_) {
      goal = null;
    }

    if (goal == null) {
      return Scaffold(
        appBar: RpgAppBar.adaptive(context, title: Text(widget.goalTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final tasks =
        taskProvider.tasks.where((t) => t.goalId == widget.goalId).toList();
    final completedCount =
        tasks.where((t) => t.status == TaskStatus.completed).length;
    final totalCount = tasks.length;
    final progressPct =
        totalCount > 0 ? (completedCount / totalCount) * 100 : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: RpgAppBar.adaptive(
        context,
        title: Text(goal.title,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (val) async {
              if (val == 'edit') {
                _showEditGoalDialog(goal!);
              } else if (val == 'delete') {
                final navigator = Navigator.of(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Goal?'),
                    content: const Text(
                        'This will delete the goal and all associated tasks.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (confirm == true && mounted) {
                  await goalProvider.deleteGoal(widget.goalId);
                  if (!mounted) return;
                  navigator.pop();
                }
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined,
                        color: Color(0xFF2563EB), size: 20),
                    SizedBox(width: 8),
                    Text('Edit Goal'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Delete Goal', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
        onPressed: () async {
          final navigator = Navigator.of(context);
          await navigator.push(
            MaterialPageRoute(
              builder: (_) => TaskFormScreen(initialGoalId: widget.goalId),
            ),
          );
          if (!mounted) return;
          await _refresh();
        },
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Goal Summary Header Card
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            goal.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            '${progressPct.toStringAsFixed(1)}%',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (goal.description != null &&
                        goal.description!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        goal.description!,
                        style: const TextStyle(
                            fontSize: 14, color: Color(0xFF64748B)),
                      ),
                    ],
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (progressPct / 100).clamp(0.0, 1.0),
                        minHeight: 10,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          progressPct >= 100
                              ? const Color(0xFF22C55E)
                              : const Color(0xFF2563EB),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$completedCount of $totalCount tasks completed',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B)),
                        ),
                        if (goal.targetDate != null)
                          Text(
                            'Target: ${goal.targetDate!.year}-${goal.targetDate!.month.toString().padLeft(2, '0')}-${goal.targetDate!.day.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF64748B)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Tasks Section Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Goal Tasks ($totalCount)',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              if (tasks.isEmpty)
                Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.assignment_add,
                            size: 48, color: Color(0xFFCBD5E1)),
                        const SizedBox(height: 12),
                        const Text(
                          'No tasks under this goal yet.',
                          style:
                              TextStyle(fontSize: 15, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.add),
                          label: const Text('Create First Task'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.of(context)
                                .push(
                                  MaterialPageRoute(
                                    builder: (_) => TaskFormScreen(
                                        initialGoalId: widget.goalId),
                                  ),
                                )
                                .then((_) => _refresh());
                          },
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...tasks.map((task) {
                  return TaskItemTile(
                    onProgressChanged: _refresh,
                    task: task,
                    onToggle: (val) async {
                      await taskProvider.toggleTaskStatus(task);
                      await goalProvider.fetchGoals();
                    },
                    onEdit: () {
                      Navigator.of(context)
                          .push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  TaskFormScreen(existingTask: task),
                            ),
                          )
                          .then((_) => _refresh());
                    },
                    onDelete: () async {
                      await taskProvider.deleteTask(task.id);
                      await goalProvider.fetchGoals();
                    },
                  );
                }),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
