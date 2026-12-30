import 'package:material_ui/material_ui.dart';

import '../models/todo_item.dart';
import '../widgets/todo_card.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.todos,
    required this.onOpenEditor,
    required this.onToggleTodo,
    required this.onTogglePin,
    required this.onToggleSubtask,
    required this.onSoftDelete,
  });

  final List<TodoItem> todos;
  final void Function({TodoItem? existing, DateTime? initialDueDate})
      onOpenEditor;
  final ValueChanged<TodoItem> onToggleTodo;
  final ValueChanged<TodoItem> onTogglePin;
  final void Function(TodoItem item, String subtaskId) onToggleSubtask;
  final ValueChanged<TodoItem> onSoftDelete;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const List<String> _monthNames = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late DateTime _focusedMonth =
      DateTime(DateTime.now().year, DateTime.now().month);
  late DateTime _selectedDate = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<TodoItem> _tasksForDay(DateTime day) {
    return widget.todos
        .where((item) => item.dueDate != null && _isSameDay(item.dueDate!, day))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = _dateOnly(DateTime.now());
    final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingEmptyCells = firstOfMonth.weekday - 1; // Mon = 0
    final totalCells = leadingEmptyCells + daysInMonth;
    final selectedTasks = _tasksForDay(_selectedDate);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: <Widget>[
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Previous month',
                      onPressed: () => setState(
                        () => _focusedMonth = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month - 1,
                        ),
                      ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _focusedMonth = DateTime(today.year, today.month);
                        _selectedDate = today;
                      }),
                      child: const Text('Today'),
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      onPressed: () => setState(
                        () => _focusedMonth = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month + 1,
                        ),
                      ),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: _weekdays
                      .map(
                        (day) => Expanded(
                          child: Center(
                            child: Text(
                              day,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 6),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                  ),
                  itemCount: totalCells,
                  itemBuilder: (context, index) {
                    if (index < leadingEmptyCells) {
                      return const SizedBox.shrink();
                    }
                    final dayNumber = index - leadingEmptyCells + 1;
                    final date = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month,
                      dayNumber,
                    );
                    final isSelected = _isSameDay(date, _selectedDate);
                    final isToday = _isSameDay(date, today);
                    final hasTasks = _tasksForDay(date).isNotEmpty;

                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _selectedDate = date),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? scheme.primary
                              : isToday
                                  ? scheme.primaryContainer
                                  : null,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              '$dayNumber',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: isSelected
                                        ? scheme.onPrimary
                                        : isToday
                                            ? scheme.onPrimaryContainer
                                            : scheme.onSurface,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                            ),
                            if (hasTasks)
                              Container(
                                margin: const EdgeInsets.only(top: 2),
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? scheme.onPrimary
                                      : scheme.primary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Agenda · ${formatShortDate(_selectedDate)}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  widget.onOpenEditor(initialDueDate: _selectedDate),
              icon: const Icon(Icons.add),
              label: const Text('Add for day'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (selectedTasks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'No tasks due on this day.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          )
        else
          ...selectedTasks.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TodoCard(
                item: item,
                enableDismiss: false,
                onTap: () => widget.onOpenEditor(existing: item),
                onToggle: () => widget.onToggleTodo(item),
                onTogglePin: () => widget.onTogglePin(item),
                onToggleSubtask: (subtaskId) =>
                    widget.onToggleSubtask(item, subtaskId),
                onDelete: () => widget.onSoftDelete(item),
              ),
            ),
          ),
      ],
    );
  }
}
