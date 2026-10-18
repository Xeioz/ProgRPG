import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/task.dart';
import '../../providers/task_provider.dart';
import '../../services/database_service.dart';
import '../../theme/pixel_theme.dart';
import '../../widgets/pixel/pixel_widgets.dart';
import '../../widgets/pixel/rpg_app_bar.dart';
import 'task_form_screen.dart';

class QuestProgressScreen extends StatefulWidget {
  final Task task;
  const QuestProgressScreen({super.key, required this.task});
  @override
  State<QuestProgressScreen> createState() => _QuestProgressScreenState();
}

class _QuestProgressScreenState extends State<QuestProgressScreen> {
  late Task _task = widget.task;
  List<Map<String, Object?>> _entries = [];
  final Map<String, Map<String, Object?>> _summaries = {};
  int _loadRequest = 0;
  bool _loading = true, _working = false, _more = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    final request = ++_loadRequest;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final db = context.read<DatabaseService>();
      final task = await db.getTask(widget.task.id);
      if (task == null) throw StateError('This quest no longer exists.');
      final entries =
          await db.progressEntries(task.id, offset: more ? _entries.length : 0);
      final summaries = task.questType == QuestType.daily
          ? await db.progressDaySummaries(
              task.id, entries.map((e) => e['day'] as String))
          : <Map<String, Object?>>[];
      if (!mounted || request != _loadRequest) return;
      setState(() {
        if (!more) _summaries.clear();
        for (final summary in summaries) {
          _summaries[summary['day'] as String] = summary;
        }
        _task = task;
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
    final savedId = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        builder: (_) => ProgressEntrySheet(task: _task, entry: entry));
    if (!mounted || savedId == null) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(entry == null ? 'Progress recorded.' : 'Progress corrected.'),
        action: entry == null
            ? SnackBarAction(label: 'Undo', onPressed: () => _delete(savedId))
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(provider.errorMessage ?? 'Could not remove entry. Retry.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            RpgAppBar.adaptive(context, title: const Text('QUEST PROGRESS')),
        body: RefreshIndicator(
            onRefresh: _load,
            child: ListView(padding: const EdgeInsets.all(18), children: [
              Text(_task.title,
                  style: PixelFonts.title(size: 23, color: PixelColors.gold)),
              const SizedBox(height: 16),
              PixelCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    Text(_task.progressLabel,
                        style: PixelFonts.stat(size: 22),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 18),
                    Semantics(
                        value:
                            '${(_task.fraction * 100).round()} percent complete',
                        label: 'Quest progress',
                        child: PixelProgressBar(
                            value: _task.fraction,
                            fillColor: PixelColors.xpBlueBright)),
                    const SizedBox(height: 12),
                    Text(
                        '${(_task.fraction * 100).round()}% complete${_task.questType == QuestType.daily ? ' today' : ''}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    PixelButton(
                        label: 'Log progress',
                        onPressed: _loading || _working || _error != null
                            ? null
                            : () => _log()),
                  ])),
              const SizedBox(height: 16),
              Text(_task.questType == QuestType.daily
                  ? 'Each day starts at zero. Earlier amounts and targets remain in history.'
                  : 'Every entry contributes to this quest’s total.'),
              TextButton.icon(
                  onPressed: _working || _loading
                      ? null
                      : () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      TaskFormScreen(existingTask: _task)));
                          if (mounted) await _load();
                        },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit quest and target')),
              const SizedBox(height: 20),
              Text('PROGRESS HISTORY', style: PixelFonts.title()),
              const SizedBox(height: 12),
              if (_loading) const LinearProgressIndicator(),
              if (_error != null)
                TextButton(onPressed: () => _load(), child: Text(_error!)),
              if (!_loading && _entries.isEmpty && _error == null)
                const Text('No entries yet. Record your first step above.'),
              for (final entry in _entries)
                Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PixelCard(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(
                              '+${formatQuantity((entry['amount'] as num).toDouble())} ${_task.unit}',
                              style: PixelFonts.body(
                                  color: PixelColors.xpBlueBright)),
                          const SizedBox(height: 8),
                          Text(entry['day'] as String),
                          if (_summaries[entry['day']] case final summary?) ...[
                            const SizedBox(height: 8),
                            Text(
                                'Day total: ${formatQuantity((summary['quantity'] as num).toDouble())} / ${formatQuantity((summary['target'] as num).toDouble())} ${summary['unit']}'),
                          ],
                          if ((entry['note'] as String).isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(entry['note'] as String)
                          ],
                          Wrap(spacing: 12, runSpacing: 8, children: [
                            TextButton(
                                onPressed: _working || _loading
                                    ? null
                                    : () => _log(entry),
                                child: const Text('Correct')),
                            TextButton(
                                onPressed: _working || _loading
                                    ? null
                                    : () async {
                                        final remove = await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                                    title: const Text(
                                                        'Delete progress entry?'),
                                                    content: const Text(
                                                        'The amount and any completion XP will be recalculated.'),
                                                    actions: [
                                                      TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, false),
                                                          child: const Text(
                                                              'Keep')),
                                                      TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, true),
                                                          child: const Text(
                                                              'Delete'))
                                                    ]));
                                        if (remove == true && mounted) {
                                          await _delete(entry['id'] as int);
                                        }
                                      },
                                child: const Text('Delete')),
                          ]),
                        ]))),
              if (_more)
                TextButton(
                    onPressed:
                        _loading || _working ? null : () => _load(more: true),
                    child: const Text('Load older entries')),
              const SizedBox(height: 24),
            ])),
      );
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
                                    helperText:
                                        'Add an amount, not your running total'),
                                validator: (v) {
                                  final n = double.tryParse(v?.trim() ?? '');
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
                                onPressed: () async {
                                  final now =
                                      context.read<DatabaseService>().clock();
                                  final created = widget.task.createdAt ?? now;
                                  final first =
                                      created.isAfter(now) ? now : created;
                                  final date = await showDatePicker(
                                      context: context,
                                      initialDate: _date,
                                      firstDate: DateTime(
                                          first.year, first.month, first.day),
                                      lastDate: now);
                                  if (date != null && mounted) {
                                    setState(() => _date = date);
                                  }
                                },
                                icon: const Icon(Icons.calendar_today),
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
