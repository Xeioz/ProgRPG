import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/device_files.dart';

// Run on an emulator/test device. Uses an isolated database, never the app profile.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android plugins, native version and persisted backup round trip',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final previousProfile = prefs.getInt('local_profile_id');
    addTearDown(() async {
      if (previousProfile == null) {
        await prefs.remove('local_profile_id');
      } else {
        await prefs.setInt('local_profile_id', previousProfile);
      }
    });
    final db = DatabaseService(databasePath: 'phase-one-smoke.db');
    final profile = await db.saveLocalProfile('Android smoke test');
    final goal = await db.createGoal(Goal(
        id: 0,
        userId: profile['id'] as int,
        title: 'Smoke test',
        status: 'active'));
    final task = await db.createTask(Task(
        id: 0,
        userId: db.currentUserId,
        goalId: goal.id,
        title: 'Persistence smoke test'));
    await db.setTaskCompletion(task.id, true);
    final backup = await db.exportBackup();
    await db.deleteTask(task.id);
    await db.restoreBackup(backup);
    expect(
        (await db.getTasks())
            .any((t) => t.id == task.id && t.status == TaskStatus.completed),
        isTrue);
    expect(await DeviceFiles.version(), isNot('Version unavailable'));
    await (await db.database).close();
    final reopened = DatabaseService(databasePath: 'phase-one-smoke.db');
    expect(await reopened.restoreLocalProfile(), isNotNull);
    expect((await reopened.getTasks()).any((t) => t.id == task.id), isTrue);
    await (await reopened.database).close();
  });
}
