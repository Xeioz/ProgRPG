import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/task.dart';
import '../../theme/pixel_theme.dart';
import '../../providers/goal_provider.dart';
import '../../providers/task_provider.dart';

/// Used for both creating a new task and editing an existing one.
/// Pass [existingTask] to pre-fill the form for editing.
class TaskFormScreen extends StatefulWidget {
  final int? initialGoalId;
  final Task? existingTask;

  const TaskFormScreen({super.key, this.initialGoalId, this.existingTask});

  bool get isEditing => existingTask != null;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  int? _selectedGoalId;
  QuestType _questType = QuestType.main;
  TaskPriority _priority = TaskPriority.medium;
  DateTime? _selectedDueDate;
  TimeOfDay? _selectedDueTime;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      final t = widget.existingTask!;
      _titleController.text = t.title;
      _descController.text = t.description ?? '';
      _questType = t.questType;
      _priority = t.priority;
      _selectedGoalId = t.goalId;
      if (t.dueDate != null) {
        _selectedDueDate =
            DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
        _selectedDueTime =
            TimeOfDay(hour: t.dueDate!.hour, minute: t.dueDate!.minute);
      }
    } else {
      _selectedGoalId = widget.initialGoalId;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final goalProvider = context.read<GoalProvider>();
      if (goalProvider.goals.isEmpty) {
        goalProvider.fetchGoals().then((_) {
          if (mounted &&
              !widget.isEditing &&
              _selectedGoalId == null &&
              goalProvider.goals.isNotEmpty) {
            setState(() => _selectedGoalId = goalProvider.goals.first.id);
          }
        });
      } else if (mounted &&
          !widget.isEditing &&
          _selectedGoalId == null &&
          goalProvider.goals.isNotEmpty) {
        setState(() => _selectedGoalId = goalProvider.goals.first.id);
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGoalId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or create a goal first!')),
      );
      return;
    }

    DateTime? combinedDueDateTime;
    if (_selectedDueDate != null) {
      final time = _selectedDueTime ?? const TimeOfDay(hour: 17, minute: 0);
      combinedDueDateTime = DateTime(
        _selectedDueDate!.year,
        _selectedDueDate!.month,
        _selectedDueDate!.day,
        time.hour,
        time.minute,
      );
    }

    bool success;

    if (widget.isEditing) {
      final updated = widget.existingTask!.copyWith(
        questType: _questType,
        goalId: _selectedGoalId!,
        title: _titleController.text.trim(),
        description: _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
        priority: _priority,
        dueDate: combinedDueDateTime,
      );
      success = await context.read<TaskProvider>().updateTask(updated);
    } else {
      success = await context.read<TaskProvider>().createTask(
            questType: _questType,
            goalId: _selectedGoalId!,
            title: _titleController.text.trim(),
            description: _descController.text.trim().isEmpty
                ? null
                : _descController.text.trim(),
            priority: _priority,
            dueDate: combinedDueDateTime,
          );
    }

    if (!mounted) return;
    final warning = context.read<TaskProvider>().errorMessage;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(warning ??
            (success
                ? (widget.isEditing ? 'Task updated.' : 'Task created.')
                : 'Could not save your task. Please try again.'))));
    if (success && mounted) {
      await context.read<GoalProvider>().fetchGoals();
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final goalProvider = context.watch<GoalProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final isEditing = widget.isEditing;

    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      appBar: AppBar(
        title: Text(
          isEditing ? 'EDIT QUEST' : 'NEW QUEST',
          style:
              const TextStyle(fontFamily: 'VT323', fontWeight: FontWeight.bold),
        ),
        backgroundColor: PixelColors.bgCard,
        foregroundColor: PixelColors.textBright,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<QuestType>(
                style: const TextStyle(
                    fontFamily: 'VT323',
                    color: PixelColors.textBright,
                    fontSize: 16),
                dropdownColor: PixelColors.bgCard,
                initialValue: _questType,
                decoration: const InputDecoration(
                    labelText: 'Quest type',
                    labelStyle: TextStyle(
                        fontFamily: 'VT323', color: PixelColors.textBright)),
                items: QuestType.values
                    .map((t) => DropdownMenuItem(
                        value: t, child: Text(t.name.toUpperCase())))
                    .toList(),
                onChanged: (t) => setState(() => _questType = t!),
              ),
              if (_questType == QuestType.daily)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Repeats daily. Resets at local midnight.',
                        style: TextStyle(
                            fontFamily: 'VT323',
                            color: PixelColors.textBright))),
              // Goal Selection Dropdown
              const Text(
                'Assign to Goal *',
                style: TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: PixelColors.textBright),
              ),
              const SizedBox(height: 8),
              if (goalProvider.goals.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: const Text(
                    'No goals available. Please create a goal first before creating tasks.',
                    style: TextStyle(
                        fontFamily: 'VT323', color: Color(0xFFDC2626)),
                  ),
                )
              else
                DropdownButtonFormField<int>(
                  initialValue: _selectedGoalId,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.flag_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: PixelColors.bgCard,
                  ),
                  items: goalProvider.goals.map((g) {
                    return DropdownMenuItem<int>(
                      value: g.id,
                      child: Text(g.title, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedGoalId = val),
                  validator: (val) =>
                      val == null ? 'Please select a goal' : null,
                ),
              const SizedBox(height: 20),

              // Title
              const Text(
                'Task Title *',
                style: TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: PixelColors.textBright),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'e.g. Write Introduction Section',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: PixelColors.bgCard,
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Please enter a task title'
                    : null,
              ),
              const SizedBox(height: 20),

              // Description
              const Text(
                'Description (Optional)',
                style: TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: PixelColors.textBright),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Add details, references, or checklist notes...',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: PixelColors.bgCard,
                ),
              ),
              const SizedBox(height: 20),

              // Priority
              const Text(
                'Priority Level',
                style: TextStyle(
                    fontFamily: 'VT323',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: PixelColors.textBright),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildPriorityChip(
                      TaskPriority.low, 'Low', const Color(0xFF3B82F6)),
                  const SizedBox(width: 10),
                  _buildPriorityChip(
                      TaskPriority.medium, 'Medium', const Color(0xFFF59E0B)),
                  const SizedBox(width: 10),
                  _buildPriorityChip(
                      TaskPriority.high, 'High', const Color(0xFFEF4444)),
                ],
              ),
              const SizedBox(height: 20),

              // Due Date & Time
              if (_questType != QuestType.daily) ...[
                const Text(
                  'Deadline & Reminder',
                  style: TextStyle(
                      fontFamily: 'VT323',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: PixelColors.textBright),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(
                          _selectedDueDate == null
                              ? 'Select Date'
                              : '${_selectedDueDate!.year}-${_selectedDueDate!.month.toString().padLeft(2, '0')}-${_selectedDueDate!.day.toString().padLeft(2, '0')}',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          backgroundColor: PixelColors.bgCard,
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _selectedDueDate ?? DateTime.now(),
                            firstDate: DateTime.now()
                                .subtract(const Duration(days: 30)),
                            lastDate: DateTime.now()
                                .add(const Duration(days: 365 * 3)),
                          );
                          if (picked != null) {
                            setState(() => _selectedDueDate = picked);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.access_time),
                        label: Text(
                          _selectedDueTime == null
                              ? 'Select Time'
                              : '${_selectedDueTime!.hour.toString().padLeft(2, '0')}:${_selectedDueTime!.minute.toString().padLeft(2, '0')}',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          backgroundColor: PixelColors.bgCard,
                        ),
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _selectedDueTime ??
                                const TimeOfDay(hour: 17, minute: 0),
                          );
                          if (picked != null) {
                            setState(() => _selectedDueTime = picked);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (_selectedDueDate != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextButton.icon(
                      icon: const Icon(Icons.clear, size: 16),
                      label: const Text('Clear deadline'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF94A3B8),
                      ),
                      onPressed: () => setState(() {
                        _selectedDueDate = null;
                        _selectedDueTime = null;
                      }),
                    ),
                  ),
                const SizedBox(height: 32),
              ],
              // Submit Button
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: taskProvider.isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PixelColors.xpBlue,
                    foregroundColor: PixelColors.textBright,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: taskProvider.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: PixelColors.textBright),
                        )
                      : Text(
                          isEditing ? 'Update Task' : 'Create Task',
                          style: const TextStyle(
                              fontFamily: 'VT323',
                              fontSize: 16,
                              fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityChip(TaskPriority priority, String label, Color color) {
    final isSelected = _priority == priority;
    return Expanded(
      child: ChoiceChip(
        label: Center(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'VT323',
              fontWeight: FontWeight.bold,
              color: isSelected ? PixelColors.textBright : color,
            ),
          ),
        ),
        selected: isSelected,
        selectedColor: color,
        backgroundColor: color.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
              color: isSelected ? color : color.withValues(alpha: 0.3)),
        ),
        onSelected: (val) {
          if (val) setState(() => _priority = priority);
        },
      ),
    );
  }
}
