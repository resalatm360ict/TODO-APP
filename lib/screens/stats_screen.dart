import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';
import '../models/todo_item.dart';
import '../widgets/category_style.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({
    super.key,
    required this.todos,
    required this.habits,
    required this.completedPomodoros,
  });

  final List<TodoItem> todos;
  final List<Habit> habits;
  final int completedPomodoros;

  int _calculateStreak() {
    final now = DateTime.now();
    final completedDays = <String>{};
    for (final item in todos) {
      final completed = item.completedAt;
      if (completed != null) {
        completedDays.add('${completed.year}-${completed.month}-${completed.day}');
      }
    }

    var streak = 0;
    for (var i = 0; i < 365; i++) {
      final day = DateTime(now.year, now.month, now.day - i);
      final key = '${day.year}-${day.month}-${day.day}';
      if (completedDays.contains(key)) {
        streak++;
      } else if (i == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  List<_DayCount> _last7DaysCounts() {
    final now = DateTime.now();
    const labels = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final results = <_DayCount>[];
    for (var i = 6; i >= 0; i--) {
      final day = DateTime(now.year, now.month, now.day - i);
      final count = todos.where((item) {
        final c = item.completedAt;
        return c != null &&
            c.year == day.year &&
            c.month == day.month &&
            c.day == day.day;
      }).length;
      results.add(_DayCount(label: labels[day.weekday - 1], count: count));
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = todos.length;
    final completed = todos.where((item) => item.isCompleted).length;
    final rate = total == 0 ? 0 : ((completed / total) * 100).round();
    final overdue = todos.where((item) => item.isOverdue).length;
    final streak = _calculateStreak();
    final totalTrackedSeconds =
        todos.fold<int>(0, (sum, item) => sum + item.trackedSeconds);
    final habitCheckIns =
        habits.fold<int>(0, (sum, h) => sum + h.completedDates.length);

    final xp = completed * 10 + completedPomodoros * 25 + habitCheckIns * 5;
    final level = (xp ~/ 100) + 1;
    final levelProgress = (xp % 100) / 100.0;

    final badges = <_Achievement>[
      _Achievement(
        title: 'First Step',
        icon: Icons.star_outline,
        unlocked: completed >= 1,
      ),
      _Achievement(
        title: 'Task Master',
        icon: Icons.workspace_premium_outlined,
        unlocked: completed >= 10,
      ),
      _Achievement(
        title: 'Streak Hero',
        icon: Icons.local_fire_department_outlined,
        unlocked: streak >= 3,
      ),
      _Achievement(
        title: 'Focus Pro',
        icon: Icons.timer_outlined,
        unlocked: completedPomodoros >= 3,
      ),
      _Achievement(
        title: 'Habit Builder',
        icon: Icons.loop_outlined,
        unlocked: habitCheckIns >= 5,
      ),
      _Achievement(
        title: 'Time Tracker',
        icon: Icons.schedule_outlined,
        unlocked: totalTrackedSeconds >= 60,
      ),
    ];

    final weekData = _last7DaysCounts();
    final maxCount = weekData.fold<int>(
      1,
      (prev, entry) => entry.count > prev ? entry.count : prev,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: <Widget>[
        Card(
          elevation: 0,
          color: scheme.primaryContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.bolt, color: scheme.onPrimaryContainer),
                    const SizedBox(width: 6),
                    Text(
                      'Level $level',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: scheme.onPrimaryContainer,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      '$xp XP',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: levelProgress,
                    minHeight: 8,
                    backgroundColor: scheme.surface.withValues(alpha: 0.45),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: <Widget>[
            _KpiCard(
              label: 'Completion Rate',
              value: '$rate%',
              icon: Icons.pie_chart_outline,
            ),
            _KpiCard(
              label: 'Current Streak',
              value: '$streak day${streak == 1 ? '' : 's'}',
              icon: Icons.local_fire_department_outlined,
            ),
            _KpiCard(
              label: 'Focus Sessions',
              value: '$completedPomodoros',
              icon: Icons.timer_outlined,
            ),
            _KpiCard(
              label: 'Overdue Tasks',
              value: '$overdue',
              icon: Icons.warning_amber_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Achievements',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: badges.map((badge) {
                    return Chip(
                      avatar: Icon(
                        badge.icon,
                        size: 16,
                        color: badge.unlocked
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                      label: Text(badge.title),
                      backgroundColor: badge.unlocked
                          ? scheme.primaryContainer
                          : scheme.surface.withValues(alpha: 0.5),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Last 7 Days Completed',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 130,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: weekData.map((entry) {
                      final ratio = entry.count / maxCount;
                      return Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              '${entry.count}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 20,
                              height: 80 * ratio + 6,
                              decoration: BoxDecoration(
                                color: entry.count > 0
                                    ? scheme.primary
                                    : scheme.outlineVariant,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              entry.label,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'By Category',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                ...TodoCategory.values.map((category) {
                  final count =
                      todos.where((item) => item.category == category).length;
                  final ratio = total == 0 ? 0.0 : count / total;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              categoryIcon(category),
                              size: 16,
                              color: categoryColor(category),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(category.label)),
                            Text('$count'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            color: categoryColor(category),
                            backgroundColor:
                                scheme.surface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'By Priority',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 10),
                ...TodoPriority.values.map((priority) {
                  final count =
                      todos.where((item) => item.priority == priority).length;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        Expanded(child: Text(priority.label)),
                        Chip(
                          label: Text('$count'),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayCount {
  const _DayCount({required this.label, required this.count});

  final String label;
  final int count;
}

class _Achievement {
  const _Achievement({
    required this.title,
    required this.icon,
    required this.unlocked,
  });

  final String title;
  final IconData icon;
  final bool unlocked;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: scheme.primaryContainer.withValues(alpha: 0.55),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 20, color: scheme.onPrimaryContainer),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onPrimaryContainer,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
