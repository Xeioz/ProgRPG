import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/services/database_service.dart';

class DeferredDatabase extends DatabaseService {
  final requests = <Completer<List<Task>>>[];
  @override
  Future<List<Task>> getTasks({int? goalId, String? status, String? priority}) {
    final c = Completer<List<Task>>();
    requests.add(c);
    return c.future;
  }

  @override
  Future<Task> createTask(Task task) async => Task(
      id: 10,
      goalId: task.goalId,
      userId: task.userId,
      title: task.title,
      questType: task.questType);
}

class QuietGame extends GamificationProvider {
  QuietGame(super.db);
  @override
  Future<void> reload() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DeferredDatabase db;
  late TaskProvider provider;
  late QuietGame game;
  final quest = Task(id: 1, goalId: 1, userId: 1, title: 'Latest');
  setUp(() {
    db = DeferredDatabase();
    game = QuietGame(db);
    provider = TaskProvider(db, game,
        scheduleReminder: (_) async {},
        cancelReminder: (_) async {},
        notifyTaskCreated: (_) async {});
  });
  tearDown(() {
    provider.dispose();
    game.dispose();
  });
  test('older response cannot overwrite newest snapshot or loading state',
      () async {
    final old = provider.fetchTasks();
    final latest = provider.fetchTasks();
    db.requests[1].complete([quest]);
    await latest;
    db.requests[0].complete([]);
    await old;
    expect(provider.tasks.single.title, 'Latest');
    expect(provider.isLoading, isFalse);
    expect(() => provider.tasks.clear(), throwsUnsupportedError);
  });
  test('old refresh cannot erase a newly saved quest', () async {
    final old = provider.fetchTasks();
    expect(await provider.createTask(goalId: 1, title: 'Saved'), isTrue);
    db.requests.single.complete([]);
    await old;
    expect(provider.tasks.single.title, 'Saved');
    expect(provider.isMutating, isFalse);
  });
  test('stale error cannot replace a newer success', () async {
    final old = provider.fetchTasks();
    final latest = provider.fetchTasks();
    db.requests[1].complete([quest]);
    await latest;
    db.requests[0].completeError(StateError('old error'));
    await old;
    expect(provider.errorMessage, isNull);
  });
}
