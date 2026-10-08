import 'package:flutter_test/flutter_test.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/services/notification_service.dart';

void main() {
  final now = DateTime(2026, 10, 5, 12);
  Task task(DateTime? due, {TaskStatus status = TaskStatus.pending}) => Task(
    id: 1,
    goalId: 1,
    userId: 1,
    title: 'Test',
    dueDate: due,
    status: status,
  );
  test('reminder is scheduled fifteen minutes before a future deadline', () {
    expect(
      reminderTimeFor(task(now.add(const Duration(hours: 1))), now),
      now.add(const Duration(minutes: 45)),
    );
  });
  test('inside fifteen minutes schedules at deadline, never immediately', () {
    expect(
      reminderTimeFor(task(now.add(const Duration(minutes: 5))), now),
      now.add(const Duration(minutes: 5)),
    );
  });
  test('completed, overdue and undated tasks do not schedule', () {
    expect(reminderTimeFor(task(null), now), isNull);
    expect(
      reminderTimeFor(task(now.subtract(const Duration(minutes: 1))), now),
      isNull,
    );
    expect(
      reminderTimeFor(
        task(now.add(const Duration(days: 1)), status: TaskStatus.completed),
        now,
      ),
      isNull,
    );
  });
}
