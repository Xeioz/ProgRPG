import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/goal_provider.dart';
import '../models/task.dart';
import 'tasks/task_form_screen.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';

// ──────────────────────────────────────────────────────────────────────────────
// QUEST BOARD SCREEN — Tab 2 (Adventurer Tavern Notice Board)
// Where users post new quests into their log
// ──────────────────────────────────────────────────────────────────────────────
class QuestBoardScreen extends StatefulWidget {
  final QuestType initialType;
  final bool manageInitially;
  const QuestBoardScreen(
      {super.key,
      this.initialType = QuestType.daily,
      this.manageInitially = false});

  @override
  State<QuestBoardScreen> createState() => _QuestBoardScreenState();
}

class _QuestBoardScreenState extends State<QuestBoardScreen>
    with SingleTickerProviderStateMixin {
  bool _manage = false;
  @override
  void initState() {
    super.initState();
    _manage = widget.manageInitially;
    _questType = widget.initialType.name;
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<TaskProvider>().fetchTasks());
  }

  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController();

  String _questType = 'daily'; // daily | main | side
  String _difficulty = 'medium'; // easy | medium | hard
  String _deadline = 'daily'; // daily | weekly | specific

  DateTime? _specificDue;

  bool _isSubmitting = false;
  bool _submitted = false;

  // XP / Gold by difficulty
  static const _rewards = {
    'easy': {'xp': 30, 'gold': 50},
    'medium': {'xp': 75, 'gold': 120},
    'hard': {'xp': 150, 'gold': 300},
  };

  @override
  void dispose() {
    _titleCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final goalProvider = context.read<GoalProvider>();
    final taskProvider = context.read<TaskProvider>();

    // Ensure there's at least one goal to attach to
    List<dynamic> goals = goalProvider.goals;
    if (goals.isEmpty) {
      await goalProvider.fetchGoals();
      goals = goalProvider.goals;
    }

    if (goals.isEmpty) {
      final created = await goalProvider.createGoal(
          'Quest Log', 'Your personal quests', null);
      if (!mounted) return;
      if (!created) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Could not prepare your quest log. Please try again.')));
        return;
      }
      goals = goalProvider.goals;
    }
    final goalId = goals.first.id;

    final priority = _difficulty == 'hard'
        ? TaskPriority.high
        : _difficulty == 'easy'
            ? TaskPriority.low
            : TaskPriority.medium;

    DateTime? due = _deadline == 'specific' ? _specificDue : null;
    if (_deadline == 'daily') {
      due = DateTime.now().copyWith(hour: 23, minute: 59);
    } else if (_deadline == 'weekly') {
      due = DateTime.now().add(const Duration(days: 7));
    }

    final ok = await taskProvider.createTask(
      questType: QuestType.values.byName(_questType),
      goalId: goalId,
      title: _titleCtrl.text.trim(),
      description: _detailsCtrl.text.trim().isEmpty
          ? _questTypeLabel(_questType)
          : _detailsCtrl.text.trim(),
      priority: priority,
      dueDate: due,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    final warning = taskProvider.errorMessage;
    if (!ok || warning != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(warning ?? 'Could not save your quest. Please try again.')));
    }

    if (ok && mounted) {
      setState(() => _submitted = true);
      _titleCtrl.clear();
      _detailsCtrl.clear();
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) setState(() => _submitted = false);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: PixelColors.emerald,
        content: Row(
          children: [
            const Text('⚔', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text('QUEST POSTED! Head to the quest log!',
                  style: PixelFonts.label(size: 8, color: Colors.white)),
            ),
          ],
        ),
      ));
    }
  }

  Widget _management() {
    final provider = context.watch<TaskProvider>();
    final tasks =
        provider.tasks.where((t) => t.questType.name == _questType).toList();
    return Scaffold(
        appBar: AppBar(
            title: Text('QUEST BOARD', style: PixelFonts.title(size: 12))),
        body: Column(children: [
          Wrap(spacing: 8, children: [
            for (final type in QuestType.values)
              ChoiceChip(
                  label: Text(type.name.toUpperCase()),
                  selected: _questType == type.name,
                  onSelected: (_) => setState(() => _questType = type.name))
          ]),
          TextButton.icon(
              onPressed: () => setState(() => _manage = false),
              icon: const Icon(Icons.add),
              label: const Text('Create a quest')),
          Expanded(
              child: provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: provider.fetchTasks,
                      child: ListView(
                          padding: const EdgeInsets.all(16),
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            if (provider.errorMessage != null)
                              Text(provider.errorMessage!,
                                  style: PixelFonts.body(
                                      size: 20, color: PixelColors.fire)),
                            if (tasks.isEmpty)
                              Text('No $_questType quests yet.',
                                  style: PixelFonts.body(size: 24)),
                            for (final t in tasks)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: PixelCard(
                                      child: Material(
                                          color: Colors.transparent,
                                          child: ListTile(
                                              contentPadding: EdgeInsets.zero,
                                              title: Text(t.title,
                                                  style: PixelFonts.body(
                                                      size: 24)),
                                              subtitle: Text(
                                                  t.status ==
                                                          TaskStatus.completed
                                                      ? 'Completed'
                                                      : 'Pending',
                                                  style: PixelFonts.body(
                                                      size: 18)),
                                              trailing: const Icon(
                                                  Icons.edit_outlined,
                                                  color: PixelColors.gold),
                                              onTap: () async {
                                                await Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                        builder: (_) =>
                                                            TaskFormScreen(
                                                                existingTask:
                                                                    t)));
                                                if (mounted) {
                                                  await provider.fetchTasks();
                                                }
                                              })))),
                          ]))),
        ]));
  }

  String _questTypeLabel(String type) {
    if (type == 'daily') return 'Daily Habit / Routine';
    if (type == 'main') return 'Major Project';
    return 'Personal Skill / Certificate';
  }

  @override
  Widget build(BuildContext context) {
    if (_manage) return _management();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => setState(() => _manage = true),
          icon: const Icon(Icons.edit_note),
          label: const Text('Manage quests')),
      backgroundColor: PixelColors.bgCanvas,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header Banner ─────────────────────────────────────────────
            SliverToBoxAdapter(child: _buildHeader()),

            // ── Quest Form ───────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                child: PixelCard(
                  goldBorder: true,
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Quest Title
                        Text('QUEST TITLE',
                            style: PixelFonts.label(
                                size: 7, color: PixelColors.textMuted)),
                        const SizedBox(height: 6),
                        _buildParchmentField(
                          controller: _titleCtrl,
                          hint: 'e.g., Study for Math Exam...',
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Enter a quest title'
                              : null,
                        ),

                        const SizedBox(height: 18),

                        // Quest Type Selector
                        Text('QUEST TYPE',
                            style: PixelFonts.label(
                                size: 7, color: PixelColors.textMuted)),
                        const SizedBox(height: 8),
                        _buildTypeSelector(),

                        const SizedBox(height: 18),

                        // Quest Details
                        Text('QUEST DETAILS',
                            style: PixelFonts.label(
                                size: 7, color: PixelColors.textMuted)),
                        const SizedBox(height: 6),
                        _buildParchmentField(
                          controller: _detailsCtrl,
                          hint: 'Describe your quest (optional)',
                          maxLines: 3,
                        ),

                        const SizedBox(height: 18),

                        // Difficulty / Rewards
                        Text('DIFFICULTY / REWARDS',
                            style: PixelFonts.label(
                                size: 7, color: PixelColors.textMuted)),
                        const SizedBox(height: 8),
                        _buildDifficultySelector(),
                        const SizedBox(height: 10),
                        _buildRewardDisplay(),

                        const SizedBox(height: 18),

                        // Deadline
                        Text('DEADLINE',
                            style: PixelFonts.label(
                                size: 7, color: PixelColors.textMuted)),
                        const SizedBox(height: 8),
                        if (_questType == 'daily')
                          Text('Repeats every day • resets at local midnight',
                              style: PixelFonts.body(size: 17))
                        else
                          _buildDeadlineSelector(),

                        const SizedBox(height: 24),

                        // Submit button
                        SizedBox(
                          width: double.infinity,
                          child: PixelButton(
                            label: _submitted
                                ? 'QUEST POSTED! ✓'
                                : 'ACCEPT & POST QUEST',
                            color: _submitted
                                ? PixelColors.emeraldDim
                                : PixelColors.emerald,
                            fontSize: 9,
                            isLoading: _isSubmitting,
                            icon: Text(_submitted ? '✓' : '⚔',
                                style: const TextStyle(fontSize: 14)),
                            onPressed:
                                (_isSubmitting || _submitted) ? null : _submit,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: PixelColors.bgCardDark,
        border:
            Border(bottom: BorderSide(color: PixelColors.bevelGold, width: 2)),
      ),
      child: Column(
        children: [
          Text('📜 QUEST BOARD',
              style: PixelFonts.title(size: 13, color: PixelColors.gold)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: PixelColors.bevelLight.withValues(alpha: 0.15),
              border: Border.all(color: PixelColors.bevelLight, width: 1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text('POST A NEW QUEST',
                style:
                    PixelFonts.label(size: 7, color: PixelColors.bevelLight)),
          ),
        ],
      ),
    );
  }

  Widget _buildParchmentField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: PixelFonts.body(size: 16, color: PixelColors.textBright),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: PixelFonts.body(size: 16, color: PixelColors.textMuted),
        filled: true,
        fillColor: PixelColors.bgCanvas,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: PixelColors.bevelDark, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: PixelColors.bevelDark, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: PixelColors.bevelGold, width: 2),
        ),
      ),
      validator: validator,
    );
  }

  Widget _buildTypeSelector() {
    final types = [
      {'id': 'daily', 'label': '☀ DAILY', 'sub': 'Habits'},
      {'id': 'main', 'label': '🗡 MAIN', 'sub': 'Projects'},
      {'id': 'side', 'label': '📜 SIDE', 'sub': 'Skills'},
    ];
    return Row(
      children: types.map((t) {
        final active = _questType == t['id'];
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _questType = t['id']!),
            child: Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: active
                    ? PixelColors.gold.withValues(alpha: 0.2)
                    : PixelColors.bgCanvas,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: active ? PixelColors.gold : PixelColors.bevelDark,
                  width: active ? 2 : 1.5,
                ),
              ),
              child: Column(
                children: [
                  Text(t['label']!,
                      style: PixelFonts.label(
                        size: 7,
                        color:
                            active ? PixelColors.gold : PixelColors.textMuted,
                      ),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 2),
                  Text(t['sub']!,
                      style: PixelFonts.body(
                        size: 12,
                        color: active
                            ? PixelColors.bevelLight
                            : PixelColors.textMuted,
                      ),
                      textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDifficultySelector() {
    final diffs = [
      {'id': 'easy', 'label': 'EASY', 'color': PixelColors.emerald},
      {'id': 'medium', 'label': 'MEDIUM', 'color': PixelColors.gold},
      {'id': 'hard', 'label': 'HARD', 'color': PixelColors.crimsonBright},
    ];
    return Row(
      children: diffs.map((d) {
        final active = _difficulty == d['id'];
        final color = d['color'] as Color;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _difficulty = d['id'] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: active
                    ? color.withValues(alpha: 0.25)
                    : PixelColors.bgCanvas,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                    color: active ? color : PixelColors.bevelDark,
                    width: active ? 2 : 1.5),
              ),
              child: Text(
                d['label'] as String,
                style: PixelFonts.label(
                    size: 7, color: active ? color : PixelColors.textMuted),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRewardDisplay() {
    final r = _rewards[_difficulty]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: PixelColors.bgCanvas,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: PixelColors.bevelGold.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PixelRewardPill(
              text: '+${r['xp']} XP', color: PixelColors.xpBlueBright),
          const SizedBox(width: 10),
          PixelRewardPill(text: '+${r['gold']} GOLD', color: PixelColors.gold),
        ],
      ),
    );
  }

  Widget _buildDeadlineSelector() {
    final options = [
      {'id': 'daily', 'label': 'DAILY'},
      {'id': 'weekly', 'label': 'WEEKLY'},
      {'id': 'specific', 'label': 'DATE 📅'},
    ];
    return Row(
      children: options.map((o) {
        final active = _deadline == o['id'];
        return Expanded(
          child: GestureDetector(
            onTap: () async {
              if (o['id'] == 'specific') {
                final now = DateTime.now();
                final date = await showDatePicker(
                    context: context,
                    initialDate: now,
                    firstDate: DateTime(now.year, now.month, now.day),
                    lastDate: DateTime(now.year + 10));
                if (date == null || !mounted) return;
                final time = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 17, minute: 0));
                if (time == null || !mounted) return;
                _specificDue = DateTime(
                    date.year, date.month, date.day, time.hour, time.minute);
              }
              setState(() => _deadline = o['id']!);
            },
            child: Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: active
                    ? PixelColors.xpBlueBright.withValues(alpha: 0.2)
                    : PixelColors.bgCanvas,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color:
                      active ? PixelColors.xpBlueBright : PixelColors.bevelDark,
                  width: active ? 2 : 1.5,
                ),
              ),
              child: Text(
                o['label']!,
                style: PixelFonts.label(
                  size: 6,
                  color:
                      active ? PixelColors.xpBlueBright : PixelColors.textMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
