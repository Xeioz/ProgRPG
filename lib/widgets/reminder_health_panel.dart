import 'pixel/pixel_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/notification_service.dart';
import '../services/database_service.dart';
import '../services/app_sounds.dart';
import '../models/task.dart';
import 'pixel/pixel_widgets.dart';
import '../theme/pixel_theme.dart';

class ReminderHealthPanel extends StatefulWidget {
  final NotificationService? service;
  const ReminderHealthPanel({super.key, this.service});
  @override
  State<ReminderHealthPanel> createState() => _ReminderHealthPanelState();
}

class _ReminderHealthPanelState extends State<ReminderHealthPanel>
    with WidgetsBindingObserver {
  NotificationService get service => widget.service ?? NotificationService();
  Map<String, String> _health = {};
  String? _error;
  bool _busy = false;
  bool _expanded = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _run(() async {
        await service
            .reconcile(await context.read<DatabaseService>().getTasks());
      });
    }
  }

  Future<void> _refresh() async {
    try {
      final health = await service.reminderHealth();
      if (!mounted) return;
      final db = context.read<DatabaseService>();
      final tasks = await db.getTasks();
      final future = tasks
          .where((t) =>
              t.questType != QuestType.daily &&
              t.status == TaskStatus.pending &&
              t.dueDate != null &&
              t.dueDate!.isAfter(db.clock()))
          .toList()
        ..sort((a, b) =>
            (a.reminderAt ?? a.dueDate!).compareTo(b.reminderAt ?? b.dueDate!));
      health[
          service.usesNativeAlarms
              ? 'Next deadline in quest data'
              : 'Next deadline reminder'] = future.isEmpty
          ? 'None'
          : (future.first.reminderAt ??
                  future.first.dueDate!.subtract(const Duration(minutes: 15)))
              .toLocal()
              .toString()
              .substring(0, 16);
      health['Daily reminders enabled in quests'] =
          '${tasks.where((t) => t.questType == QuestType.daily && t.dailyReminderMinute != null).length}';
      health['Main/Side quests with future deadlines'] = '${future.length}';
      if (context.mounted) setState(() => _health = health);
    } catch (_) {
      if (context.mounted) {
        setState(() =>
            _error = 'Could not inspect phone reminders. Refresh and retry.');
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      await _refresh();
    } catch (e) {
      if (context.mounted) {
        setState(() => _error = e is StateError
            ? e.message.toString()
            : 'Reminder operation failed. Check Android settings and retry.');
      }
    } finally {
      if (context.mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PixelCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('PHONE REMINDERS',
            style: PixelFonts.title(color: PixelColors.gold)),
        const SizedBox(height: 8),
        Text(_health['Phone notifications'] ?? 'Checking notification status…'),
        TextButton.icon(
            onPressed: () => setState(() => _expanded = !_expanded),
            icon: PixelIcon(_expanded ? Icons.expand_less : Icons.expand_more),
            label: Text(_expanded
                ? 'Hide reminder settings'
                : 'Settings and notification tests')),
        if (_expanded) ...[
          const SizedBox(height: 12),
          const Text(
              'Daily reminders use their chosen local time. Main and Side quests remind 15 minutes before the deadline. Android runs scheduled reminders without keeping ProgRPG open. Receiver events show what actually ran; they do not prove you saw or heard an alert.'),
          const SizedBox(height: 16),
          for (final item in _health.entries)
            Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text('${item.key}: ${item.value}')),
          if (_error != null)
            Semantics(
                liveRegion: true,
                child: Text(_error!,
                    style: const TextStyle(color: PixelColors.fire))),
          Wrap(spacing: 8, runSpacing: 8, children: [
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          if (!await service.requestPermissions()) {
                            throw StateError(
                                'Notifications are blocked. Open Android settings to allow them.');
                          }
                          if (context.mounted) {
                            await service.reconcile(await context
                                .read<DatabaseService>()
                                .getTasks());
                          }
                        }),
                child: const Text('Allow phone notifications')),
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          if (!await service.enablePreciseReminders()) {
                            throw StateError(
                                'Precise alarms are not enabled. Approximate timing remains available.');
                          }
                          if (context.mounted) {
                            await service.reconcile(await context
                                .read<DatabaseService>()
                                .getTasks());
                          }
                        }),
                child: const Text('Enable precise timing')),
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(AppSounds.openNotificationSettings),
                child: const Text('Android notification settings')),
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          await AppSounds.channel
                              .invokeMethod('reminderSettings');
                        }),
                child: const Text('Quest channel settings')),
            TextButton(
                onPressed: _busy ? null : () => _run(service.testReminderSound),
                child: const Text('Show test notification')),
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          await service.scheduleTestReminder();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Test registered for one minute from now. Background or lock the phone; approximate alarms may arrive later.')));
                          }
                        }),
                child: const Text('Schedule test in one minute')),
            TextButton(
                onPressed: _busy ? null : () => _run(_refresh),
                child: const Text('Refresh status')),
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          await service.reconcile(
                              await context.read<DatabaseService>().getTasks(),
                              force: true);
                        }),
                child: const Text('Refresh and repair alarms')),
            if (service.usesNativeAlarms)
              TextButton(
                  onPressed:
                      _busy ? null : () => _run(service.openBackgroundSettings),
                  child: const Text('App background settings')),
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          await Clipboard.setData(ClipboardData(
                              text: _health.entries
                                  .map((e) => '${e.key}: ${e.value}')
                                  .join('\n')));
                        }),
                child: const Text('Copy diagnostics')),
          ]),
          if (_busy) const LinearProgressIndicator(),
        ],
      ]));
}
