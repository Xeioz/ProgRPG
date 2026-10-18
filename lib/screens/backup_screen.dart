import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../services/device_files.dart';
import '../services/notification_service.dart';
import '../services/app_session.dart';
import '../providers/task_provider.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});
  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (context.read<TaskProvider>().isMutating) {
        throw DatabaseException(
            'Wait for your quest to finish saving, then try again.');
      }
      await action();
    } catch (e) {
      if (mounted) {
        setState(() => _message = e is DatabaseException
            ? e.message
            : e is PlatformException
                ? e.message ??
                    'The file operation failed. Your progress was not changed.'
                : 'Could not complete this operation. Your progress was not changed.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export({bool recovery = false}) => _run(() async {
        final db = context.read<DatabaseService>();
        final data =
            recovery ? await db.recoveryBackup() : await db.exportBackup();
        if (data == null) {
          throw DatabaseException(
              'No recovery copy exists yet. One is saved before each restore.');
        }
        final saved = await DeviceFiles.saveBackup(data,
            'ProgRPG-${recovery ? 'recovery' : 'backup'}-${DateTime.now().millisecondsSinceEpoch}.json');
        if (mounted) {
          setState(() => _message = saved
              ? 'Backup saved to your selected location.'
              : 'Save cancelled.');
        }
      });

  Future<void> _restore() => _run(() async {
        final db = context.read<DatabaseService>();
        if (await db.activeTimer() != null) {
          throw DatabaseException('End your active timer before restoring.');
        }
        final text = await DeviceFiles.pickBackup();
        if (text == null || !mounted) return;
        final info = await db.inspectBackup(text);
        if (!mounted) return;
        final approved = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                  title: const Text('Replace progress?'),
                  content: Text(
                      'This backup contains ${info.questCount} quests and was saved on ${info.createdAt}.\n\n'
                      'It will replace all profiles and progress on this device. A local recovery copy is saved first. '
                      'Export your current backup to a safe location if you want to keep it permanently.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Restore backup')),
                  ],
                ));
        if (approved != true || !mounted) return;
        await db.restoreBackup(text);
        // OS notices reference old task IDs; rebuild them from the restored records.
        try {
          await NotificationService().resetAfterRestore(await db.getTasks());
        } catch (_) {/* Reconciliation will retry at the next app resume. */}
        appSession.value++;
      });

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: Scaffold(
          appBar: RpgAppBar.adaptive(context,
              title: const Text('Backup & restore'),
              automaticallyImplyLeading: !_busy),
          body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Keep a copy of your progress',
                      style: TextStyle(fontSize: 22)),
                  const SizedBox(height: 16),
                  const Text(
                      'Save your profiles, quests, XP, avatars and history to a file outside the app. '
                      'End your active timer first.'),
                  const SizedBox(height: 24),
                  FilledButton(
                      onPressed: _busy ? null : () => _export(),
                      child: const Text('Export backup')),
                  const SizedBox(height: 12),
                  OutlinedButton(
                      onPressed: _busy ? null : _restore,
                      child: const Text('Restore from file')),
                  const SizedBox(height: 12),
                  const SizedBox(height: 12),
                  const Text(
                      'Backup files are not encrypted. Keep them private. Maximum file size: 20 MB.'),
                  const SizedBox(height: 12),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Recover progress from before a restore'),
                    children: [
                      const Text(
                          'Before restoring, the app keeps one local recovery copy. '
                          'The next restore replaces it, and uninstalling may remove it. '
                          'Export it below if you need to keep it.'),
                      const SizedBox(height: 12),
                      OutlinedButton(
                          onPressed:
                              _busy ? null : () => _export(recovery: true),
                          child: const Text('Export recovery copy')),
                    ],
                  ),
                  if (_busy)
                    const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator())),
                  if (_message != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Semantics(
                            liveRegion: true, child: Text(_message!))),
                ],
              )),
        ),
      );
}
