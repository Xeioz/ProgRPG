import '../../widgets/pixel/pixel_icon.dart';
import '../../widgets/pixel/rpg_frame.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/realm_theme.dart';
import '../../models/task.dart';
import '../../providers/task_provider.dart';
import '../../providers/timer_provider.dart';
import '../../services/database_service.dart';
import '../../theme/pixel_theme.dart';
import '../../widgets/pixel/craft/rpg_craft.dart';
import '../../widgets/pixel/pixel_widgets.dart';
import '../../widgets/pixel/rpg_app_bar.dart';
import '../../widgets/quest_details_panel.dart';
import '../../widgets/milestone_section.dart';
import 'task_form_screen.dart';
import '../timer_screen.dart';

class QuestProgressScreen extends StatefulWidget {
  final Task task;
  const QuestProgressScreen({super.key, required this.task});
  @override
  State<QuestProgressScreen> createState() => _QuestProgressScreenState();
}

class _QuestProgressScreenState extends State<QuestProgressScreen> {
  late Task _task = widget.task;
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  void _clearMessages() {
    _messenger.currentState?.clearSnackBars();
    _messenger.currentState?.removeCurrentSnackBar();
  }

  Future<void> _openTimer() async {
    _clearMessages();
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => TimerScreen(initialTask: _task)));
    if (mounted) await _load();
  }

  String _timerLabel(BuildContext context) {
    final timer = context.watch<TimerProvider?>();
    if (timer?.session?.isActive != true) return 'Start linked timer';
    return timer!.questLink?['task_id'] == _task.id &&
            timer.session?.isRunning != true
        ? 'Resume session'
        : 'View active timer';
  }

  List<Map<String, Object?>> _entries = [], _milestones = [];
  List<Map<String, Object?>> _effort = [];
  final Map<String, Map<String, Object?>> _summaries = {};
  int _loadRequest = 0;
  bool _loading = true, _working = false, _more = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false, String? missingMessage}) async {
    final request = ++_loadRequest;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = context.read<DatabaseService>();
      final task = await db.getTask(widget.task.id);
      if (task == null) {
        if (mounted && request == _loadRequest && Navigator.canPop(context)) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(missingMessage ?? 'This quest no longer exists.')));
          Navigator.pop(context, true);
          return;
        }
        throw StateError('This quest no longer exists.');
      }
      final entries =
          await db.questTimeline(task.id, offset: more ? _entries.length : 0);
      final effort = await db.questEffortSummary(task.id);
      final milestones = task.isMilestone
          ? await db.milestones(task.id)
          : <Map<String, Object?>>[];
      final summaries = task.questType == QuestType.daily
          ? await db.progressDaySummaries(
              task.id,
              entries
                  .where((e) => e['kind'] == 'progress')
                  .map((e) => e['day'] as String))
          : <Map<String, Object?>>[];
      if (!mounted || request != _loadRequest) return;
      setState(() {
        if (!more) _summaries.clear();
        for (final summary in summaries) {
          _summaries[summary['day'] as String] = summary;
        }
        _task = task;
        _effort = effort;
        _milestones = milestones;
        _entries = more ? [..._entries, ...entries] : entries;
        _more = entries.length == 200;
      });
    } catch (_) {
      if (mounted && request == _loadRequest) {
        setState(() =>
            _error = 'Could not load progress. Retry to refresh this quest.');
      }
    } finally {
      if (mounted && request == _loadRequest) setState(() => _loading = false);
    }
  }

  Future<void> _log([Map<String, Object?>? entry]) async {
    final id = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        builder: (_) => ProgressEntrySheet(task: _task, entry: entry));
    if (!mounted || id == null) return;
    await _load();
    if (!mounted) return;
    _messenger.currentState!
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
          duration: const Duration(seconds: 10),
          content: Text(
              entry == null ? 'Progress recorded.' : 'Progress corrected.'),
          action: entry == null
              ? SnackBarAction(label: 'Undo', onPressed: () => _delete(id))
              : null));
  }

  Future<void> _delete(int id) async {
    if (_working) return;
    setState(() => _working = true);
    final provider = context.read<TaskProvider>();
    final saved = await provider.deleteProgress(_task, id);
    if (!mounted) return;
    setState(() => _working = false);
    if (saved) {
      await _load();
    } else {
      _messenger.currentState?.showSnackBar(SnackBar(
          content:
              Text(provider.errorMessage ?? 'Could not remove entry. Retry.')));
    }
  }

  Future<void> _edit() async {
    _clearMessages();
    final changed = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => TaskFormScreen(existingTask: _task)));
    if (mounted) {
      await _load(
          missingMessage: changed == true
              ? context.read<TaskProvider>().errorMessage ?? 'Quest deleted.'
              : null);
    }
  }

  Future<void> _toggle() async {
    if (_working) return;
    setState(() => _working = true);
    final provider = context.read<TaskProvider>();
    final saved = await provider.toggleTaskStatus(_task);
    if (!mounted) return;
    setState(() => _working = false);
    if (saved) {
      await _load();
    } else {
      _messenger.currentState?.showSnackBar(SnackBar(
          content: Text(provider.errorMessage ?? 'Could not save quest.')));
    }
  }

  Future<void> _note() async {
    final note = await showDialog<String>(
        context: context, builder: (_) => const _QuestNoteEditor());
    if (note == null || !mounted) return;
    setState(() => _working = true);
    try {
      await context.read<DatabaseService>().addQuestNote(_task.id, note,
          '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}');
      await _load();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save note. Refresh and retry.');
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final craft = context.craft;
    return ScaffoldMessenger(
        key: _messenger,
        child: Scaffold(
            backgroundColor: palette.bgCanvas,
            appBar: RpgAppBar.adaptive(context,
                title: const Text('QUEST PROGRESS')),
            body: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      Text(_task.title,
                          style: PixelFonts.title(
                              size: 20, color: palette.accent)),
                      const SizedBox(height: 16),
                      if (_loading) const LinearProgressIndicator(),
                      if (_error != null)
                        RpgCraftButton(
                          label: _error!,
                          style: RpgButtonStyle.chiseledStone,
                          compact: true,
                          onPressed: () => _load(),
                        ),
                      if (_task.isQuantity) ...[
                        PixelCard(
                            withVines: _task.questType == QuestType.daily,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(_task.progressLabel,
                                      style: PixelFonts.stat(
                                          size: 22, color: palette.textBright),
                                      textAlign: TextAlign.center),
                                  const SizedBox(height: 16),
                                  Semantics(
                                      label: 'Quest progress',
                                      value:
                                          '${(_task.fraction * 100).round()} percent complete',
                                      child: PixelProgressBar(
                                          value: _task.fraction,
                                          fillColor: palette.secondary)),
                                  const SizedBox(height: 10),
                                  Text(
                                      '${(_task.fraction * 100).round()}% complete${_task.questType == QuestType.daily ? ' today' : ''}',
                                      textAlign: TextAlign.center,
                                      style: PixelFonts.body(
                                          color: palette.textMuted)),
                                  const SizedBox(height: 16),
                                  PixelButton(
                                      label: _task.isTimerDriven
                                          ? _timerLabel(context)
                                          : 'Log progress',
                                      onPressed:
                                          _loading || _working || _error != null
                                              ? null
                                              : _task.isTimerDriven
                                                  ? _openTimer
                                                  : () => _log()),
                                ])),
                        const SizedBox(height: 16),
                        if (_task.isTimerDriven) ...[
                          Text(
                            'Linked timers add active time when a session ends. Breaks are excluded. Existing manual time is kept in history as self-reported.',
                            style: PixelFonts.body(
                                size: 14, color: palette.textMuted),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Text(
                          _task.questType == QuestType.daily
                              ? 'Each day starts at zero. Earlier amounts and targets remain in history.'
                              : 'Every entry contributes to this quest’s total.',
                          style: PixelFonts.body(
                              size: 14, color: palette.textMuted),
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (_task.isMilestone)
                        MilestoneSection(
                            task: _task,
                            milestones: _milestones,
                            onChanged: _load,
                            disabled: _loading || _working || _error != null),
                      if (!_task.hasProgressTracking) ...[
                        PixelButton(
                            label: _task.status == TaskStatus.completed
                                ? 'Reopen quest'
                                : 'Complete quest',
                            isLoading: _working,
                            onPressed: _working || _loading || _error != null
                                ? null
                                : _toggle),
                        const SizedBox(height: 20)
                      ],
                      QuestDetailsPanel(
                          task: _task,
                          onEdit: _working || _loading ? null : _edit),
                      const SizedBox(height: 20),
                      if (_task.status == TaskStatus.pending &&
                          !_task.isTimerDriven) ...[
                        RpgCraftButton(
                          label: 'Work on this quest',
                          style: RpgButtonStyle.carvedOak,
                          compact: true,
                          fontSize: 14,
                          icon: PixelIcon(
                            Icons.timer_outlined,
                            color: craft.woodTextPrimary,
                          ),
                          onPressed: _working || _loading ? null : _openTimer,
                        ),
                        const SizedBox(height: 18),
                      ],
                      if (_effort.isNotEmpty) ...[
                        PixelCard(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text('RECORDED EFFORT',
                                      style: PixelFonts.title(
                                          color: palette.accent)),
                                  const SizedBox(height: 14),
                                  for (final record in _effort)
                                    Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: Text(
                                            '${record['mode'].toString().toUpperCase()} • ${formatQuantity((record['milliseconds'] as num) / 60000)} active min • ${record['sessions']} sessions')),
                                  Text(
                                    'Ended sessions only. Breaks are excluded. Effort is separate from completion.',
                                    style: PixelFonts.body(
                                        size: 13.5, color: palette.textMuted),
                                  ),
                                ])),
                        const SizedBox(height: 20),
                      ],
                      const RpgSectionHeader(title: 'PROGRESS HISTORY'),
                      const SizedBox(height: 10),
                      RpgCraftButton(
                        label: 'Add journal note',
                        style: RpgButtonStyle.carvedOak,
                        compact: true,
                        fontSize: 14,
                        icon: PixelIcon(
                          Icons.edit_note,
                          color: craft.woodTextPrimary,
                        ),
                        onPressed: _loading || _working ? null : _note,
                      ),
                      const SizedBox(height: 14),
                      if (!_loading && _entries.isEmpty && _error == null)
                        RpgCraftFrame(
                          style: RpgCraftStyle.woodInset,
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            'No history yet. Take your first step above.',
                            textAlign: TextAlign.center,
                            style: PixelFonts.body(
                                size: 15, color: craft.insetText),
                          ),
                        ),
                      for (final entry in _entries)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: PixelCard(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (entry['kind'] == 'progress') ...[
                                        if (_task.isTimerDriven) ...[
                                          Text(
                                              (entry['request_key']
                                                              as String? ??
                                                          '')
                                                      .startsWith('timer:')
                                                  ? 'RECORDED BY TIMER'
                                                  : 'SELF-REPORTED • LEGACY',
                                              style: PixelFonts.label(
                                                  color: palette.accent)),
                                          const SizedBox(height: 10),
                                        ],
                                        Text(
                                            '+${formatQuantity((entry['amount'] as num).toDouble())} ${_task.unit}',
                                            style: PixelFonts.body(
                                                color: palette.secondary)),
                                        const SizedBox(height: 8),
                                        Text(entry['day'] as String,
                                            style: PixelFonts.body(
                                                color: palette.textMuted)),
                                        if (_summaries[entry['day']]
                                            case final summary?) ...[
                                          const SizedBox(height: 10),
                                          Text(
                                              'Day total: ${formatQuantity((summary['quantity'] as num).toDouble())} / ${formatQuantity((summary['target'] as num).toDouble())} ${summary['unit']}')
                                        ],
                                        if ((entry['note'] as String)
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 12),
                                          Text(entry['note'] as String)
                                        ],
                                        const SizedBox(height: 16),
                                        Wrap(
                                            spacing: 10,
                                            runSpacing: 10,
                                            children: [
                                              RpgCraftButton(
                                                label: 'Correct',
                                                style: RpgButtonStyle.carvedOak,
                                                compact: true,
                                                fontSize: 13.5,
                                                onPressed: _working || _loading
                                                    ? null
                                                    : () => _log(entry),
                                              ),
                                              RpgCraftButton(
                                                label: 'Delete',
                                                style: RpgButtonStyle.crimson3D,
                                                compact: true,
                                                fontSize: 13.5,
                                                onPressed: _working || _loading
                                                    ? null
                                                    : () async {
                                                        final remove =
                                                            await showDialog<
                                                                    bool>(
                                                                context:
                                                                    context,
                                                                builder: (ctx) => AlertDialog(
                                                                        title: const Text(
                                                                            'Delete progress entry?'),
                                                                        content: const Text(
                                                                            'The amount and any completion XP will be recalculated.'),
                                                                        actions: [
                                                                          TextButton(
                                                                              onPressed: () => Navigator.pop(ctx, false),
                                                                              child: const Text('Keep')),
                                                                          TextButton(
                                                                              onPressed: () => Navigator.pop(ctx, true),
                                                                              child: const Text('Delete'))
                                                                        ]));
                                                        if (remove == true &&
                                                            mounted) {
                                                          await _delete(
                                                              entry['id']
                                                                  as int);
                                                        }
                                                      },
                                              ),
                                            ])
                                      ] else ...[
                                        Text(
                                            entry['kind'] == 'note'
                                                ? 'JOURNAL NOTE'
                                                : 'QUEST UPDATE',
                                            style: PixelFonts.label(
                                                color: palette.accent)),
                                        const SizedBox(height: 8),
                                        Text(entry['day'] as String,
                                            style: PixelFonts.body(
                                                color: palette.textMuted)),
                                        const SizedBox(height: 12),
                                        Text(entry['note'] as String,
                                            style: PixelFonts.body()
                                                .copyWith(height: 1.6)),
                                      ],
                                    ]))),
                      if (_more)
                        RpgCraftButton(
                          label: 'Load older entries',
                          style: RpgButtonStyle.indigoChip,
                          compact: true,
                          fontSize: 13.5,
                          onPressed: _loading || _working
                              ? null
                              : () => _load(more: true),
                        ),
                      const SizedBox(height: 16),
                    ]))));
  }
}

class _QuestNoteEditor extends StatefulWidget {
  const _QuestNoteEditor();
  @override
  State<_QuestNoteEditor> createState() => _QuestNoteEditorState();
}

class _QuestNoteEditorState extends State<_QuestNoteEditor> {
  final _note = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          shape: const RpgBorder(),
          title: const Text('JOURNAL NOTE'),
          content: SingleChildScrollView(
              child: Form(
                  key: _form,
                  child: TextFormField(
                      controller: _note,
                      minLines: 3,
                      maxLines: 7,
                      maxLength: 1000,
                      decoration:
                          const InputDecoration(labelText: 'What changed?'),
                      validator: (s) => s == null || s.trim().isEmpty
                          ? 'Enter a note.'
                          : null))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    Navigator.pop(context, _note.text.trim());
                  }
                },
                child: const Text('Save note'))
          ]);
}

class ProgressEntrySheet extends StatefulWidget {
  final Task task;
  final Map<String, Object?>? entry;
  const ProgressEntrySheet({super.key, required this.task, this.entry});
  @override
  State<ProgressEntrySheet> createState() => _ProgressEntrySheetState();
}

class _ProgressEntrySheetState extends State<ProgressEntrySheet> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController(), _note = TextEditingController();
  final _requestKey =
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
  late DateTime _date;
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _date = widget.entry == null
        ? context.read<DatabaseService>().clock()
        : DateTime.parse(widget.entry!['day'] as String);
    _amount.text = widget.entry == null
        ? ''
        : formatQuantity((widget.entry!['amount'] as num).toDouble());
    _note.text = widget.entry?['note'] as String? ?? '';
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final provider = context.read<TaskProvider>();
    final id = await provider.saveProgress(widget.task,
        amount: double.parse(_amount.text.trim()),
        date: _date,
        requestKey: _requestKey,
        note: _note.text,
        entryId: widget.entry?['id'] as int?,
        expectedRevision: widget.entry?['revision'] as int?);
    if (!mounted) return;
    if (id != null) {
      Navigator.pop(context, id);
    } else {
      setState(() {
        _saving = false;
        _error = provider.errorMessage ?? 'Could not save progress. Retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_saving,
      child: SafeArea(
          child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                  20, 24, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
              child: AbsorbPointer(
                  absorbing: _saving,
                  child: Form(
                      key: _form,
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                widget.entry == null
                                    ? 'LOG PROGRESS'
                                    : widget.task.isTimerDriven
                                        ? 'REDUCE RECORDED TIME'
                                        : 'CORRECT ENTRY',
                                style: PixelFonts.title(),
                                textAlign: TextAlign.center),
                            const SizedBox(height: 24),
                            TextFormField(
                                controller: _amount,
                                autofocus: true,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                    labelText: 'Amount (${widget.task.unit})',
                                    helperText: widget.task.isTimerDriven
                                        ? 'Reduce only; date stays unchanged'
                                        : 'Add an amount, not your running total'),
                                validator: (v) {
                                  final n = double.tryParse(v?.trim() ?? '');
                                  if (widget.task.isTimerDriven &&
                                      n != null &&
                                      (widget.entry == null ||
                                          n >
                                              (widget.entry!['amount']
                                                  as num))) {
                                    return 'Recorded time can only be reduced.';
                                  }
                                  return n == null ||
                                          !n.isFinite ||
                                          n <= 0 ||
                                          n > 1000000000 ||
                                          (n * 100 - (n * 100).round()).abs() >
                                              .00001
                                      ? 'Use a positive amount (up to 2 decimals).'
                                      : null;
                                }),
                            const SizedBox(height: 20),
                            TextButton.icon(
                                onPressed: widget.task.isTimerDriven
                                    ? null
                                    : () async {
                                        final now = context
                                            .read<DatabaseService>()
                                            .clock();
                                        final created =
                                            widget.task.createdAt ?? now;
                                        final first = created.isAfter(now)
                                            ? now
                                            : created;
                                        final date = await showDatePicker(
                                            builder: pixelDatePickerBuilder,
                                            context: context,
                                            initialDate: _date,
                                            firstDate: DateTime(first.year,
                                                first.month, first.day),
                                            lastDate: now);
                                        if (date != null && mounted) {
                                          setState(() => _date = date);
                                        }
                                      },
                                icon: const PixelIcon(Icons.calendar_today),
                                label: Text('Date: ${localDay(_date)}')),
                            const SizedBox(height: 20),
                            TextFormField(
                                controller: _note,
                                maxLength: 1000,
                                minLines: 2,
                                maxLines: 4,
                                decoration: const InputDecoration(
                                    labelText: 'Note (optional)')),
                            if (_error != null)
                              Semantics(
                                  liveRegion: true,
                                  child: Text(_error!,
                                      style: PixelFonts.body(
                                          color: PixelColors.fire))),
                            const SizedBox(height: 16),
                            PixelButton(
                                label: 'Save progress',
                                isLoading: _saving,
                                onPressed: _saving ? null : _save),
                            TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => Navigator.pop(context),
                                child: const Text('Cancel')),
                          ]))))));
}
