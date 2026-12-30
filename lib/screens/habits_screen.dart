import 'package:material_ui/material_ui.dart';

import '../models/habit.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({
    super.key,
    required this.habits,
    required this.onAddHabit,
    required this.onToggleHabitToday,
    required this.onDeleteHabit,
  });

  final List<Habit> habits;
  final void Function(String title, int colorArgb) onAddHabit;
  final ValueChanged<Habit> onToggleHabitToday;
  final ValueChanged<Habit> onDeleteHabit;

  static const List<Color> _palette = <Color>[
    Colors.indigo,
    Colors.teal,
    Colors.green,
    Colors.orange,
    Colors.pink,
    Colors.deepPurple,
  ];

  Future<void> _showAddDialog(BuildContext context) async {
    final controller = TextEditingController();
    var selectedColor = _palette.first;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Habit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Habit name',
                  hintText: 'e.g. Drink water, Read 20 mins',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                children: _palette.map((color) {
                  final selected = selectedColor.toARGB32() == color.toARGB32();
                  return InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setDialogState(() => selectedColor = color),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = controller.text.trim();
                if (title.isNotEmpty) {
                  onAddHabit(title, selectedColor.toARGB32());
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = DateTime.now();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Daily Habits',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _showAddDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Habit'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (habits.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(
              children: <Widget>[
                Icon(
                  Icons.loop_outlined,
                  size: 56,
                  color: scheme.primary.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 12),
                Text(
                  'No habits yet. Start tracking your daily routine!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          )
        else
          ...habits.map((habit) {
            final color = Color(habit.colorArgb);
            final doneToday = habit.isCompletedOn(today);
            final streak = habit.currentStreak;

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                habit.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                'Streak: $streak day${streak == 1 ? '' : 's'}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: color),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => onToggleHabitToday(habit),
                          icon: Icon(
                            doneToday
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: doneToday ? color : null,
                          ),
                          label: Text(doneToday ? 'Done' : 'Check in'),
                        ),
                        IconButton(
                          tooltip: 'Delete habit',
                          onPressed: () => onDeleteHabit(habit),
                          icon: const Icon(Icons.delete_outline, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Last 28 days',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: List<Widget>.generate(28, (index) {
                        final day = DateTime(
                          today.year,
                          today.month,
                          today.day - (27 - index),
                        );
                        final completed = habit.isCompletedOn(day);
                        return Tooltip(
                          message: Habit.dateKey(day),
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: completed
                                  ? color
                                  : scheme.surface.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: completed
                                    ? color
                                    : scheme.outlineVariant,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
