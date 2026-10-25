import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/timer_session.dart';
import '../services/database_service.dart';
import '../providers/timer_provider.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/activity_stopped_notice.dart';

class SavedActivitiesScreen extends StatefulWidget {
  const SavedActivitiesScreen({super.key});
  @override
  State<SavedActivitiesScreen> createState() => _SavedActivitiesScreenState();
}

class _SavedActivitiesScreenState extends State<SavedActivitiesScreen> {
  final List<Map<String, Object?>> _records = [];
  bool _loading = false, _more = true;
  int? _stopping;
  String? _error;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _stopNotice;
  void _clearStopNotice() {
    _stopNotice?.close();
    _stopNotice = null;
  }

  @override
  void dispose() {
    _clearStopNotice();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context
          .read<TimerProvider>()
          .db
          .savedActivities(offset: refresh ? 0 : _records.length);
      if (!mounted) return;
      setState(() {
        if (refresh) _records.clear();
        _records.addAll(page);
        _more = page.length == 20;
      });
    } catch (_) {
      if (mounted) {
        setState(
            () => _error = 'Could not load saved activities. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _stop(int id) async {
    if (_stopping != null) return;
    final timer = context.read<TimerProvider>();
    setState(() => _stopping = id);
    final saved = await timer.setActivitySaved(id, false);
    if (!mounted) return;
    setState(() => _stopping = null);
    if (!saved) {
      setState(() => _error = timer.error);
      return;
    }
    await _load(refresh: true);
    if (!mounted) return;
    _stopNotice = showActivityStoppedNotice(context, () async {
      if (await timer.setActivitySaved(id, true) && mounted) {
        await _load(refresh: true);
      }
    });
    final current = _stopNotice;
    current!.closed.then((_) {
      if (identical(_stopNotice, current)) _stopNotice = null;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            RpgAppBar.adaptive(context, title: const Text('SAVED ACTIVITIES')),
        body: RefreshIndicator(
            onRefresh: () => _load(refresh: true),
            child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                      'Choose an activity to continue manually as a new session. Stop removes it from this list and keeps recorded progress.'),
                  const SizedBox(height: 20),
                  for (final record in _records)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: PixelCard(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                              Text(record['activity_title'] as String),
                              const SizedBox(height: 12),
                              Text(
                                  '${(record['mode'] as String).toUpperCase()} · ${DateFormat('MMM d, h:mm a').format(DateTime.parse(record['ended_at'] as String).toLocal())}'),
                              const SizedBox(height: 12),
                              Text(
                                  '${((record['active_ms'] as int) / 60000).toStringAsFixed(1)} active min · ${record['xp']} XP recorded'),
                              if (record['linked_title'] != null) ...[
                                const SizedBox(height: 12),
                                Text('Quest: ${record['linked_title']}')
                              ],
                              const SizedBox(height: 16),
                              Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    TextButton.icon(
                                        onPressed: _stopping != null
                                            ? null
                                            : () {
                                                _clearStopNotice();
                                                Navigator.pop(
                                                    context,
                                                    TimerSession.fromRow(
                                                        record));
                                              },
                                        icon: const PixelIcon(Icons.play_arrow),
                                        label: const Text('Continue activity')),
                                    TextButton.icon(
                                        onPressed: _stopping != null
                                            ? null
                                            : () => _stop(record['id'] as int),
                                        icon: const PixelIcon(Icons.stop),
                                        label: const Text('Stop activity')),
                                  ]),
                            ]))),
                  if (_loading)
                    const Center(child: CircularProgressIndicator()),
                  if (_error != null)
                    TextButton(onPressed: _load, child: Text(_error!)),
                  if (!_loading && _records.isEmpty && _error == null)
                    const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                            'No saved activities. End and save a timer session to continue it later.')),
                  if (!_loading && _more && _records.isNotEmpty)
                    TextButton(
                        onPressed: _load, child: const Text('Load more')),
                ])),
      );
}
