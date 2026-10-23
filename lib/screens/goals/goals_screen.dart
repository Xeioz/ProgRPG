import '../../widgets/pixel/pixel_icon.dart';
import '../../theme/pixel_theme.dart';
import 'package:flutter/material.dart';
import '../../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import '../../providers/goal_provider.dart';
import '../../models/goal.dart';
import '../../widgets/progress_bar_card.dart';
import 'goal_detail_screen.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GoalProvider>().fetchGoals();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddGoalDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    DateTime? selectedDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Create New Goal',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Goal Title *',
                      hintText: 'e.g. Complete Thesis Chapter 1',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Description (Optional)',
                      hintText: 'Key milestones or purpose...',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    icon: const PixelIcon(Icons.calendar_today_outlined),
                    label: Text(
                      selectedDate == null
                          ? 'Select Target Date'
                          : 'Target: ${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}',
                    ),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        builder: pixelDatePickerBuilder,
                        context: context,
                        initialDate:
                            DateTime.now().add(const Duration(days: 14)),
                        firstDate: DateTime.now(),
                        lastDate:
                            DateTime.now().add(const Duration(days: 365 * 5)),
                      );
                      if (picked != null && mounted) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      if (titleController.text.trim().isEmpty) return;
                      final modalNavigator = Navigator.of(ctx);
                      final success = await ctx.read<GoalProvider>().createGoal(
                            titleController.text.trim(),
                            descController.text.trim().isEmpty
                                ? null
                                : descController.text.trim(),
                            selectedDate,
                          );
                      if (success && mounted) {
                        modalNavigator.pop();
                      }
                    },
                    child: const Text('Save Goal',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final goalProvider = context.watch<GoalProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: RpgAppBar.adaptive(
        context,
        title:
            const Text('Goals', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF2563EB),
          unselectedLabelColor: const Color(0xFF64748B),
          indicatorColor: const Color(0xFF2563EB),
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Completed'),
            Tab(text: 'All'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        tooltip: 'New Goal',
        onPressed: _showAddGoalDialog,
        child: const PixelIcon(Icons.add),
      ),
      body: goalProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => goalProvider.fetchGoals(),
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildGoalList(goalProvider.goals
                      .where((g) => g.status == 'active')
                      .toList()),
                  _buildGoalList(goalProvider.goals
                      .where((g) => g.status == 'completed')
                      .toList()),
                  _buildGoalList(goalProvider.goals),
                ],
              ),
            ),
    );
  }

  Widget _buildGoalList(List<Goal> list) {
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const PixelIcon(Icons.flag_outlined,
                  size: 54, color: Color(0xFFCBD5E1)),
              const SizedBox(height: 12),
              const Text(
                'No goals in this tab.',
                style: TextStyle(fontSize: 16, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _showAddGoalDialog,
                child: const Text('Tap to add a new goal'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final goal = list[index];
        return ProgressBarCard(
          title: goal.title,
          description: goal.description,
          progressPercentage: goal.progressPercentage,
          completedTasks: goal.completedTasks,
          totalTasks: goal.totalTasks,
          targetDate: goal.targetDate,
          onTap: () async {
            final goalProvider = context.read<GoalProvider>();
            final navigator = Navigator.of(context);
            await navigator.push(
              MaterialPageRoute(
                builder: (_) => GoalDetailScreen(
                  goalId: goal.id,
                  goalTitle: goal.title,
                ),
              ),
            );
            if (!context.mounted) return;
            goalProvider.fetchGoals();
          },
        );
      },
    );
  }
}
