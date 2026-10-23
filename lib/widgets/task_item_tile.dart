import 'pixel/pixel_icon.dart';
import '../screens/tasks/quest_progress_screen.dart';
import 'package:flutter/material.dart';
import '../models/task.dart';
import 'urgency_badge.dart';

class TaskItemTile extends StatelessWidget {
  final Future<void> Function()? onProgressChanged;
  final Task task;
  final ValueChanged<bool?> onToggle;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const TaskItemTile({
    super.key,
    this.onProgressChanged,
    required this.task,
    required this.onToggle,
    this.onDelete,
    this.onEdit,
  });

  Future<void> _progress(BuildContext context) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => QuestProgressScreen(task: task)));
    await onProgressChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isDone = task.status == TaskStatus.completed;

    Color priorityColor;
    switch (task.priority) {
      case TaskPriority.high:
        priorityColor = const Color(0xFFEF4444);
        break;
      case TaskPriority.low:
        priorityColor = const Color(0xFF3B82F6);
        break;
      default:
        priorityColor = const Color(0xFFF59E0B);
    }

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: task.hasProgressTracking ? () => _progress(context) : onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (task.hasProgressTracking)
                IconButton(
                    tooltip: task.isTimerDriven
                        ? 'View timer progress'
                        : 'Log progress',
                    onPressed: () => _progress(context),
                    icon: PixelIcon(
                        task.isTimerDriven ? Icons.timer_outlined : Icons.add))
              else
                Checkbox(
                  value: isDone,
                  onChanged: onToggle,
                  activeColor: const Color(0xFF22C55E),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDone
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF1E293B),
                        decoration: isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (task.hasProgressTracking) Text(task.progressLabel),
                    if (task.description != null &&
                        task.description!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        task.description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: priorityColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          task.priority.name.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: priorityColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (task.dueDate != null) ...[
                          PixelIcon(Icons.access_time,
                              size: 12, color: Colors.grey.shade600),
                          const SizedBox(width: 4),
                          Text(
                            '${task.dueDate!.month}/${task.dueDate!.day} ${task.dueDate!.hour.toString().padLeft(2, '0')}:${task.dueDate!.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey.shade600),
                          ),
                          const SizedBox(width: 8),
                          UrgencyBadge(urgency: task.urgency),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (onEdit != null)
                IconButton(
                  icon: const PixelIcon(Icons.edit_outlined,
                      size: 20, color: Color(0xFF94A3B8)),
                  onPressed: onEdit,
                  splashRadius: 20,
                  tooltip: 'Edit task',
                ),
              if (onDelete != null)
                IconButton(
                  icon: const PixelIcon(Icons.delete_outline,
                      size: 20, color: Color(0xFF94A3B8)),
                  onPressed: onDelete,
                  splashRadius: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
