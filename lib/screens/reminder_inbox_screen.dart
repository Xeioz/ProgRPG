import '../widgets/pixel/pixel_icon.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/reminder_health_panel.dart';

class ReminderInboxScreen extends StatefulWidget {
  const ReminderInboxScreen({super.key});
  @override
  State<ReminderInboxScreen> createState() => _ReminderInboxScreenState();
}

class _ReminderInboxScreenState extends State<ReminderInboxScreen> {
  List<Map<String, Object?>> _notices = [];
  Timer? _timer;
  String? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  Future<void> _load() async {
    try {
      final data = await context.read<DatabaseService>().reminderInbox();
      if (mounted) {
        setState(() {
          _notices = data;
          _loading = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load reminders. Pull down to retry.';
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: RpgAppBar.adaptive(context,
            title: Text('REMINDERS', style: PixelFonts.title(size: 11))),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      const ReminderHealthPanel(),
                      const SizedBox(height: 24),
                      Text(
                          'Tap a notice to mark it read. Your quest stays unchanged.',
                          style: PixelFonts.body(size: 16)),
                      const SizedBox(height: 16),
                      Text(
                          'Phone reminders may be delayed without precise reminder permission. The inbox records reminders independently of phone delivery.',
                          style: PixelFonts.body(size: 16)),
                      TextButton(
                          onPressed: () async {
                            final db = context.read<DatabaseService>();
                            try {
                              final allowed = await NotificationService()
                                  .enablePreciseReminders();
                              await NotificationService()
                                  .reconcile(await db.getTasks());
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                    content: Text(allowed
                                        ? 'Reminder permissions enabled.'
                                        : 'Permission not enabled. Phone reminders may be delayed or disabled.')));
                              }
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Could not update reminder settings. Please try again.')));
                              }
                            }
                          },
                          child:
                              const Text('Enable phone / precise reminders')),
                      if (_error != null) Text(_error!),
                      if (_notices.isEmpty && _error == null)
                        Text('No reminders yet.',
                            style: PixelFonts.body(size: 16)),
                      ..._notices.map((n) => Card(
                            child: ListTile(
                              leading: PixelIcon(
                                  n['read_at'] == null
                                      ? Icons.notifications_active
                                      : Icons.notifications_none,
                                  color: PixelColors.gold),
                              title: Text(n['title'] as String,
                                  style: PixelFonts.body(size: 17)),
                              subtitle: Text(
                                  'Due ${DateTime.parse(n['due_at'] as String).toLocal().toString().substring(0, 16)}${n['read_at'] == null ? ' • Unread' : ' • Read'}',
                                  style: PixelFonts.body(size: 16)),
                              onTap: () async {
                                try {
                                  await context
                                      .read<DatabaseService>()
                                      .readReminder(n['id'] as int);
                                  if (mounted) await _load();
                                } catch (_) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                'Could not mark this reminder read. Try again.')));
                                  }
                                }
                              },
                            ),
                          )),
                    ]),
              ),
      );
}
