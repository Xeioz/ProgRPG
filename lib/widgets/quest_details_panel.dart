import 'package:flutter/material.dart';
import '../models/task.dart';
import '../theme/pixel_theme.dart';
import 'dashboard_quest_card.dart';
import 'pixel/pixel_widgets.dart';

class QuestDetailsPanel extends StatelessWidget {
  final Task task;
  final VoidCallback? onEdit, onOpen;
  const QuestDetailsPanel(
      {super.key, required this.task, this.onEdit, this.onOpen});
  @override
  Widget build(BuildContext context) => PixelCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('ABOUT THIS QUEST',
            style: PixelFonts.title(color: PixelColors.gold)),
        if (task.description?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 18),
          Text(task.description!.trim(),
              style: PixelFonts.body(size: 17).copyWith(height: 1.65)),
        ],
        const SizedBox(height: 24),
        _info('Schedule', questDeadline(task)),
        const SizedBox(height: 16),
        _info(
            'Tracking',
            task.isMilestone
                ? 'Ordered milestones'
                : task.isQuantity
                    ? '${task.isTimerDriven ? 'Timer-driven' : 'Quantity'} • Target: ${task.target.toStringAsFixed(task.target % 1 == 0 ? 0 : 2)} ${task.unit}'
                    : 'Checkbox completion'),
        const SizedBox(height: 16),
        _info('Reward', '${questXp(task)} XP on completion',
            color: PixelColors.emerald),
        if (onEdit != null || onOpen != null) ...[
          const SizedBox(height: 24),
          Wrap(spacing: 12, runSpacing: 12, children: [
            if (onOpen != null)
              TextButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.menu_book),
                  label: const Text('View quest')),
            if (onEdit != null)
              TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit quest')),
          ]),
        ],
      ]));
  Widget _info(String label, String value,
          {Color color = PixelColors.textBright}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(),
            style: PixelFonts.label(color: PixelColors.textMuted)),
        const SizedBox(height: 8),
        Text(value, style: PixelFonts.body(color: color)),
      ]);
}
