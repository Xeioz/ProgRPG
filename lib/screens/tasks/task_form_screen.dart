import '../../models/daily_quest_template.dart';
import 'package:flutter/material.dart';
import '../../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import '../../models/task.dart';
import '../../models/progression_policy.dart';
import '../../providers/goal_provider.dart';
import '../../providers/task_provider.dart';
import '../../theme/pixel_theme.dart';
import '../../widgets/quest_type_selector.dart';
import '../../widgets/pixel/pixel_widgets.dart';

/// Shared create/edit flow. Returns true after the saved quest is persisted.
class TaskFormScreen extends StatefulWidget {
  final int? initialGoalId;
  final Task? existingTask;
  final QuestType initialType;
  final VoidCallback? onManage;
  const TaskFormScreen(
      {super.key,
      this.initialGoalId,
      this.existingTask,
      this.initialType = QuestType.main,
      this.onManage});
  bool get isEditing => existingTask != null;
  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(),
      _description = TextEditingController();
  late TrackingMethod _tracking;
  final _target = TextEditingController(text: '10'),
      _unit = TextEditingController();
  late QuestType _type;
  late TaskPriority _priority;
  DateTime? _due;
  int? _goal;
  bool _saving = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;
    _tracking = task?.tracking ?? TrackingMethod.checkbox;
    if (task?.isQuantity ?? false) {
      _target.text = formatQuantity(task!.target);
      _unit.text = task.unit;
    }
    if (task?.isMilestone ?? false) {
      _unit.text = 'milestones';
    }
    _type = task?.questType ?? widget.initialType;
    _priority = task?.priority ?? TaskPriority.medium;
    _goal = task?.goalId ?? widget.initialGoalId;
    _due = task?.dueDate;
    _title.text = task?.title ?? '';
    _description.text = task?.description ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GoalProvider>().fetchGoals();
    });
  }

  @override
  void dispose() {
    _target.dispose();
    _unit.dispose();
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _date() async {
    final now = DateTime.now();
    final chosen = await showDatePicker(
        builder: pixelDatePickerBuilder,
        context: context,
        initialDate: _due != null && _due!.isAfter(now) ? _due! : now,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: DateTime(now.year + 10));
    if (chosen == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_due ?? now));
    if (time != null && mounted) {
      setState(() => _due = DateTime(
          chosen.year, chosen.month, chosen.day, time.hour, time.minute));
    }
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final goals = context.read<GoalProvider>();
      final tasks = context.read<TaskProvider>();
      if (_goal == null) {
        if (goals.goals.isEmpty) await goals.fetchGoals();
        if (goals.goals.isEmpty) {
          if (!await goals.createGoal(
              'Quest Log', 'Your personal quests', null)) {
            throw StateError('Could not prepare your quest log. Please retry.');
          }
        }
        _goal = goals.goals.first.id;
      }
      final saved = widget.isEditing
          ? await tasks.updateTask(widget.existingTask!.copyWith(
              tracking: _tracking,
              target: _tracking == TrackingMethod.quantity
                  ? double.parse(_target.text.trim())
                  : 1,
              unit: _tracking == TrackingMethod.quantity
                  ? _unit.text.trim()
                  : _tracking == TrackingMethod.milestones
                      ? 'milestones'
                      : '',
              goalId: _goal!,
              title: _title.text.trim(),
              description: _description.text.trim(),
              questType: _type,
              priority: _priority,
              dueDate: _type == QuestType.daily ? null : _due))
          : await tasks.createTask(
              tracking: _tracking,
              target: _tracking == TrackingMethod.quantity
                  ? double.parse(_target.text.trim())
                  : 1,
              unit: _tracking == TrackingMethod.quantity
                  ? _unit.text.trim()
                  : _tracking == TrackingMethod.milestones
                      ? 'milestones'
                      : '',
              goalId: _goal!,
              title: _title.text.trim(),
              description: _description.text.trim(),
              questType: _type,
              priority: _priority,
              dueDate: _type == QuestType.daily ? null : _due);
      if (!mounted) return;
      if (!saved) {
        setState(() => _error =
            tasks.errorMessage ?? 'Could not save your quest. Please retry.');
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tasks.errorMessage ??
              (widget.isEditing ? 'Quest updated.' : 'Quest created.'))));
      Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save your quest. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalProvider>().goals;
    return PopScope(
        canPop: !_saving,
        child: Scaffold(
          appBar: RpgAppBar.adaptive(context,
              title: Text(widget.isEditing ? 'EDIT QUEST' : 'CREATE QUEST',
                  style: PixelFonts.title(size: 12)),
              automaticallyImplyLeading: !_saving,
              actions: [
                if (widget.onManage != null)
                  IconButton(
                      tooltip: 'Manage quests',
                      onPressed: _saving ? null : widget.onManage,
                      icon: const Icon(Icons.list_alt))
              ]),
          body: AbsorbPointer(
              absorbing: _saving,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                    key: _form,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          QuestTypeSelector(
                              value: _type,
                              onChanged: (v) => setState(() {
                                    if (_type == QuestType.daily &&
                                        v != QuestType.daily) {
                                      _due = null;
                                    }
                                    _type = v;
                                    if (_type != QuestType.main &&
                                        _tracking ==
                                            TrackingMethod.milestones) {
                                      _tracking = TrackingMethod.checkbox;
                                    }
                                  })),
                          const SizedBox(height: 20),
                          Text(
                              switch (_type) {
                                QuestType.daily =>
                                  'A habit that resets every day.',
                                QuestType.main =>
                                  'A project task you complete once.',
                                QuestType.side =>
                                  'A personal goal or skill you complete once.'
                              },
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(size: 18)),
                          const SizedBox(height: 20),
                          if (_type == QuestType.daily &&
                              !widget.isEditing) ...[
                            Text('Start with a template',
                                style: PixelFonts.title()),
                            const SizedBox(height: 12),
                            Wrap(spacing: 10, runSpacing: 10, children: [
                              for (final template in dailyQuestTemplates)
                                OutlinedButton(
                                    onPressed: () async {
                                      if (_title.text.trim().isNotEmpty ||
                                          _description.text.trim().isNotEmpty) {
                                        final replace = await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                                    title: const Text(
                                                        'Use this template?'),
                                                    content: const Text(
                                                        'This replaces the title, details and tracking fields you entered.'),
                                                    actions: [
                                                      TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, false),
                                                          child: const Text(
                                                              'Keep editing')),
                                                      TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, true),
                                                          child: const Text(
                                                              'Use template'))
                                                    ]));
                                        if (replace != true || !mounted) return;
                                      }
                                      setState(() {
                                        _title.text = template.title;
                                        _description.text =
                                            template.description;
                                        _tracking = template.tracking;
                                        _target.text =
                                            formatQuantity(template.target);
                                        _unit.text = template.unit;
                                      });
                                    },
                                    child: Text(template.name)),
                            ]),
                            const SizedBox(height: 12),
                            const Text(
                                'Starting examples only. Customize every field, or create your own below. Daily reminders are not enabled.'),
                            const SizedBox(height: 24),
                          ],
                          PixelCard(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                TextFormField(
                                    controller: _title,
                                    maxLength: 200,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    style: PixelFonts.body(size: 19),
                                    decoration: const InputDecoration(
                                        labelText: 'Quest title'),
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                            ? 'Enter a quest title.'
                                            : null),
                                const SizedBox(height: 28),
                                TextFormField(
                                    controller: _description,
                                    maxLength: 2000,
                                    minLines: 2,
                                    maxLines: 5,
                                    style: PixelFonts.body(size: 18),
                                    decoration: const InputDecoration(
                                        labelText: 'Details (optional)')),
                                if (goals.length > 1) ...[
                                  const SizedBox(height: 16),
                                  DropdownButtonFormField<int>(
                                      initialValue:
                                          goals.any((g) => g.id == _goal)
                                              ? _goal
                                              : null,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                          labelText: 'Goal'),
                                      items: goals
                                          .map((g) => DropdownMenuItem(
                                              value: g.id,
                                              child: Text(g.title,
                                                  overflow:
                                                      TextOverflow.ellipsis)))
                                          .toList(),
                                      onChanged: (v) =>
                                          setState(() => _goal = v)),
                                ],
                              ])),
                          const SizedBox(height: 20),
                          Text('Tracking',
                              textAlign: TextAlign.center,
                              style: PixelFonts.title()),
                          const SizedBox(height: 12),
                          Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final method in TrackingMethod.values
                                    .where((m) =>
                                        m != TrackingMethod.milestones ||
                                        _type == QuestType.main))
                                  ChoiceChip(
                                      label: Text(method ==
                                              TrackingMethod.checkbox
                                          ? 'Checkbox'
                                          : method == TrackingMethod.quantity
                                              ? 'Quantity'
                                              : 'Milestones'),
                                      selected: method == _tracking,
                                      onSelected: widget.isEditing &&
                                              !(widget.existingTask!.tracking ==
                                                      TrackingMethod.checkbox &&
                                                  widget.existingTask!.status ==
                                                      TaskStatus.pending)
                                          ? null
                                          : (_) => setState(
                                              () => _tracking = method)),
                              ]),
                          if (_tracking == TrackingMethod.milestones) ...[
                            const SizedBox(height: 16),
                            const Text(
                                'Create the quest, then add ordered stages. Stages count completed items; effort may differ.'),
                          ],
                          if (_tracking == TrackingMethod.quantity) ...[
                            const SizedBox(height: 20),
                            PixelCard(
                                child: Column(children: [
                              TextFormField(
                                  controller: _target,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: InputDecoration(
                                      labelText: _type == QuestType.daily
                                          ? 'Daily target'
                                          : 'Total target',
                                      helperText: 'Up to 2 decimal places'),
                                  validator: (v) {
                                    final n = double.tryParse(v?.trim() ?? '');
                                    return n == null ||
                                            !n.isFinite ||
                                            n <= 0 ||
                                            n > 1000000000 ||
                                            (n * 100 - (n * 100).round())
                                                    .abs() >
                                                .00001
                                        ? 'Use a positive amount, up to 1 billion (2 decimals).'
                                        : null;
                                  }),
                              const SizedBox(height: 28),
                              TextFormField(
                                  controller: _unit,
                                  onChanged: (_) => setState(() {}),
                                  maxLength: 24,
                                  readOnly: widget.isEditing,
                                  decoration: const InputDecoration(
                                      labelText: 'Unit',
                                      hintText: 'pages, lessons, minutes…'),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                          ? 'Enter a unit.'
                                          : null),
                              if (Task.timeUnitMilliseconds(_unit.text) !=
                                  null) ...[
                                const SizedBox(height: 12),
                                const Text(
                                    'Timer-driven target: linked sessions add active time. Manual time logging is unavailable.'),
                              ],
                              const SizedBox(height: 12),
                              Text(widget.isEditing
                                  ? 'Units stay fixed to protect recorded history. Changing the target can reopen a quest and reconcile its XP.'
                                  : 'Progress starts at zero. Record progress after creating the quest.'),
                            ])),
                          ],
                          const SizedBox(height: 24),
                          Text('Difficulty',
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(size: 19)),
                          const SizedBox(height: 8),
                          Wrap(
                              alignment: WrapAlignment.center,
                              runAlignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: TaskPriority.values
                                  .map((p) => ChoiceChip(
                                      label: Text(switch (p) {
                                        TaskPriority.low => 'Easy',
                                        TaskPriority.medium => 'Medium',
                                        TaskPriority.high => 'Hard'
                                      }),
                                      selected: p == _priority,
                                      onSelected: (_) =>
                                          setState(() => _priority = p)))
                                  .toList()),
                          const SizedBox(height: 8),
                          Text(
                              '+${ProgressionPolicy.questXp(_priority.name)} XP on completion',
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(
                                  size: 18, color: PixelColors.xpBlueBright)),
                          const SizedBox(height: 20),
                          if (_type != QuestType.daily) ...[
                            Text(
                                _due == null
                                    ? 'No deadline'
                                    : 'Due ${MaterialLocalizations.of(context).formatMediumDate(_due!)} at ${TimeOfDay.fromDateTime(_due!).format(context)}',
                                style: PixelFonts.body(size: 18)),
                            Wrap(
                                alignment: WrapAlignment.center,
                                runAlignment: WrapAlignment.center,
                                spacing: 12,
                                children: [
                                  TextButton.icon(
                                      onPressed: _date,
                                      icon: const Icon(Icons.calendar_today),
                                      label: const Text('Set deadline')),
                                  if (_due != null)
                                    TextButton(
                                        onPressed: () =>
                                            setState(() => _due = null),
                                        child: const Text('Remove deadline')),
                                ]),
                          ],
                          if (_error != null)
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Semantics(
                                    liveRegion: true,
                                    child: Text(_error!,
                                        style: PixelFonts.body(
                                            size: 18,
                                            color: PixelColors.fire)))),
                          const SizedBox(height: 16),
                          PixelButton(
                              label: widget.isEditing
                                  ? 'Save changes'
                                  : 'Create quest',
                              isLoading: _saving,
                              onPressed: _saving ? null : _save),
                          const SizedBox(height: 24),
                        ])),
              )),
        ));
  }
}
