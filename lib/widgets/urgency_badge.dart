import 'pixel/pixel_icon.dart';
import 'package:flutter/material.dart';
import '../models/task.dart';

class UrgencyBadge extends StatelessWidget {
  final TaskUrgency urgency;

  const UrgencyBadge({super.key, required this.urgency});

  @override
  Widget build(BuildContext context) {
    if (urgency == TaskUrgency.none) {
      return const SizedBox.shrink();
    }

    Color bgColor;
    Color textColor;
    String label;
    IconData icon;

    switch (urgency) {
      case TaskUrgency.overdue:
        bgColor = const Color(0xFFFFEBEE);
        textColor = const Color(0xFFD32F2F);
        label = 'OVERDUE';
        icon = Icons.warning_amber_rounded;
        break;
      case TaskUrgency.dueSoon:
        bgColor = const Color(0xFFFBE9E7);
        textColor = const Color(0xFFE64A19);
        label = 'DUE SOON';
        icon = Icons.timer_outlined;
        break;
      case TaskUrgency.dueToday:
        bgColor = const Color(0xFFFFF8E1);
        textColor = const Color(0xFFF57F17);
        label = 'TODAY';
        icon = Icons.calendar_today_outlined;
        break;
      case TaskUrgency.upcoming:
        bgColor = const Color(0xFFE8F5E9);
        textColor = const Color(0xFF2E7D32);
        label = 'UPCOMING';
        icon = Icons.event_available_outlined;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withValues(alpha: 0.3), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixelIcon(icon, size: 12, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
