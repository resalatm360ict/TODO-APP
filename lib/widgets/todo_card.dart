import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/todo_item.dart';
import 'category_style.dart';

String formatShortDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String formatDateTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${formatShortDate(date)} $hour:$minute';
}

String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  if (h > 0) {
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }
  if (m > 0) {
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }
  return '${s}s';
}

class TodoCard extends StatefulWidget {
  const TodoCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onToggle,
    required this.onTogglePin,
    required this.onToggleSubtask,
    required this.onDelete,
    this.customCategories = const <CustomCategory>[],
    this.isTrackingTime = false,
    this.onToggleTimeTracking,
    this.onToggleMyDay,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onSelectChanged,
    this.reorderIndex,
    this.enableDismiss = true,
  });

  final TodoItem item;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final VoidCallback onTogglePin;
  final void Function(String subtaskId) onToggleSubtask;
  final VoidCallback onDelete;
  final List<CustomCategory> customCategories;
  final bool isTrackingTime;
  final VoidCallback? onToggleTimeTracking;
  final VoidCallback? onToggleMyDay;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onSelectChanged;
  final int? reorderIndex;
  final bool enableDismiss;

  @override
  State<TodoCard> createState() => _TodoCardState();
}

class _TodoCardState extends State<TodoCard> {
  bool _subtasksExpanded = false;

  String _dueLabel(TodoItem item) {
    if (item.dueDate == null) {
      return '';
    }
    if (item.isOverdue) {
      return 'Overdue · ${formatShortDate(item.dueDate!)}';
    }
    if (item.isDueToday) {
      return 'Today';
    }
    if (item.isDueTomorrow) {
      return 'Tomorrow';
    }
    return 'Due ${formatShortDate(item.dueDate!)}';
  }

  CustomCategory? _findCustomCategory(String? id) {
    if (id == null) {
      return null;
    }
    for (final cat in widget.customCategories) {
      if (cat.id == id) {
        return cat;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = widget.item;
    final isOverdue = item.isOverdue;
    final customCat = _findCustomCategory(item.customCategoryId);
    final catColor = customCat?.color ?? categoryColor(item.category);
    final catLabel = customCat?.name ?? item.category.label;

    final card = Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: widget.isSelected
          ? scheme.secondaryContainer.withValues(alpha: 0.7)
          : item.isPinned
              ? scheme.primaryContainer.withValues(alpha: 0.32)
              : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: widget.isSelected
            ? BorderSide(color: scheme.secondary, width: 1.5)
            : item.isPinned
                ? BorderSide(color: scheme.primary.withValues(alpha: 0.45))
                : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: widget.isSelectionMode
            ? (widget.onSelectChanged ?? widget.onTap)
            : widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (widget.reorderIndex != null && !widget.isSelectionMode)
                    ReorderableDragStartListener(
                      index: widget.reorderIndex!,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, left: 4),
                        child: Icon(
                          Icons.drag_indicator,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  Checkbox(
                    value: widget.isSelectionMode
                        ? widget.isSelected
                        : item.isCompleted,
                    onChanged: (_) => widget.isSelectionMode
                        ? widget.onSelectChanged?.call()
                        : widget.onToggle(),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const SizedBox(height: 8),
                        Text(
                          item.title,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    decoration: item.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: item.isCompleted
                                        ? scheme.onSurfaceVariant
                                        : scheme.onSurface,
                                    fontWeight: item.isPinned
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                        ),
                        if (item.notes.trim().isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            item.notes,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            _PillBadge(
                              label: catLabel,
                              icon: customCat != null
                                  ? Icons.bookmark_outline
                                  : categoryIcon(item.category),
                              color: catColor,
                            ),
                            _PillBadge(
                              label: item.priority.label,
                              color: priorityColor(item.priority, scheme),
                            ),
                            if (item.isMyDay)
                              const _PillBadge(
                                label: 'My Day',
                                icon: Icons.wb_sunny_outlined,
                                color: Colors.amber,
                              ),
                            if (item.dueDate != null)
                              _PillBadge(
                                label: _dueLabel(item),
                                icon: isOverdue
                                    ? Icons.warning_amber_rounded
                                    : Icons.calendar_today_outlined,
                                color: isOverdue ? scheme.error : scheme.secondary,
                              ),
                            if (item.recurrence != RecurrenceRule.none)
                              _PillBadge(
                                label: item.recurrence.label,
                                icon: Icons.repeat,
                                color: Colors.indigo,
                              ),
                            if (item.reminderAt != null)
                              _PillBadge(
                                label: formatDateTime(item.reminderAt!),
                                icon: item.reminderFired
                                    ? Icons.notifications_off_outlined
                                    : Icons.notifications_active_outlined,
                                color: item.reminderFired
                                    ? scheme.outline
                                    : Colors.deepOrange,
                              ),
                            if (item.trackedSeconds > 0 || widget.isTrackingTime)
                              _PillBadge(
                                label: formatDuration(item.trackedSeconds),
                                icon: Icons.timer_outlined,
                                color: widget.isTrackingTime
                                    ? Colors.redAccent
                                    : Colors.blueGrey,
                              ),
                            if (item.subtasks.isNotEmpty)
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => setState(
                                  () => _subtasksExpanded = !_subtasksExpanded,
                                ),
                                child: _PillBadge(
                                  label:
                                      '${item.completedSubtasksCount}/${item.subtasks.length} steps',
                                  icon: _subtasksExpanded
                                      ? Icons.expand_less
                                      : Icons.checklist,
                                  color: scheme.primary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!widget.isSelectionMode)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (widget.onToggleMyDay != null)
                              IconButton(
                                tooltip: item.isMyDay
                                    ? 'Remove from My Day'
                                    : 'Add to My Day',
                                visualDensity: VisualDensity.compact,
                                onPressed: widget.onToggleMyDay,
                                icon: Icon(
                                  item.isMyDay
                                      ? Icons.wb_sunny
                                      : Icons.wb_sunny_outlined,
                                  size: 18,
                                  color: item.isMyDay
                                      ? Colors.amber
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            IconButton(
                              tooltip: item.isPinned ? 'Unpin task' : 'Pin task',
                              visualDensity: VisualDensity.compact,
                              onPressed: widget.onTogglePin,
                              icon: Icon(
                                item.isPinned
                                    ? Icons.push_pin
                                    : Icons.push_pin_outlined,
                                size: 18,
                                color: item.isPinned
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (widget.onToggleTimeTracking != null)
                              IconButton(
                                tooltip: widget.isTrackingTime
                                    ? 'Stop timer'
                                    : 'Start timer',
                                visualDensity: VisualDensity.compact,
                                onPressed: widget.onToggleTimeTracking,
                                icon: Icon(
                                  widget.isTrackingTime
                                      ? Icons.stop_circle_outlined
                                      : Icons.play_circle_outline,
                                  size: 18,
                                  color: widget.isTrackingTime
                                      ? scheme.error
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            IconButton(
                              tooltip: 'Delete task',
                              visualDensity: VisualDensity.compact,
                              onPressed: widget.onDelete,
                              icon: Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
              if (item.subtasks.isNotEmpty && _subtasksExpanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(44, 6, 12, 6),
                  child: Column(
                    children: item.subtasks
                        .map(
                          (subtask) => InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => widget.onToggleSubtask(subtask.id),
                            child: Row(
                              children: <Widget>[
                                Checkbox(
                                  value: subtask.isCompleted,
                                  visualDensity: VisualDensity.compact,
                                  onChanged: (_) =>
                                      widget.onToggleSubtask(subtask.id),
                                ),
                                Expanded(
                                  child: Text(
                                    subtask.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          decoration: subtask.isCompleted
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: subtask.isCompleted
                                              ? scheme.onSurfaceVariant
                                              : scheme.onSurface,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (!widget.enableDismiss || widget.isSelectionMode) {
      return card;
    }

    return Dismissible(
      key: ValueKey<String>(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => widget.onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          Icons.delete_outline,
          color: scheme.onErrorContainer,
        ),
      ),
      child: card,
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
