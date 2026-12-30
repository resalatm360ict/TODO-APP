import '../models/app_settings.dart';
import '../models/todo_item.dart';

class ParsedTaskInput {
  const ParsedTaskInput({
    required this.title,
    this.dueDate,
    this.reminderAt,
    this.priority = TodoPriority.medium,
    this.category = TodoCategory.personal,
    this.customCategoryId,
    this.recurrence = RecurrenceRule.none,
    this.isMyDay = false,
  });

  final String title;
  final DateTime? dueDate;
  final DateTime? reminderAt;
  final TodoPriority priority;
  final TodoCategory category;
  final String? customCategoryId;
  final RecurrenceRule recurrence;
  final bool isMyDay;
}

class NaturalLanguageParser {
  static ParsedTaskInput parse(
    String input, {
    List<CustomCategory> customCategories = const <CustomCategory>[],
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    var working = input.trim();
    var priority = TodoPriority.medium;
    var category = TodoCategory.personal;
    String? customCategoryId;
    var recurrence = RecurrenceRule.none;
    var isMyDay = false;
    DateTime? dueDate;
    DateTime? reminderAt;

    // Priority tags: !high, !med, !medium, !low
    final priorityRegex = RegExp(r'(?:^|\s)!(high|medium|med|low)\b', caseSensitive: false);
    final priorityMatch = priorityRegex.firstMatch(working);
    if (priorityMatch != null) {
      final token = priorityMatch.group(1)!.toLowerCase();
      priority = switch (token) {
        'high' => TodoPriority.high,
        'low' => TodoPriority.low,
        _ => TodoPriority.medium,
      };
      working = working.replaceRange(priorityMatch.start, priorityMatch.end, ' ');
    }

    // Hashtags: #work, #personal, #myday, or #<customCategory>
    final tagRegex = RegExp(r'(?:^|\s)#([a-zA-Z0-9_-]+)');
    final tagMatches = tagRegex.allMatches(working).toList().reversed;
    for (final match in tagMatches) {
      final tag = match.group(1)!.toLowerCase();
      var matched = true;
      if (tag == 'myday' || tag == 'today') {
        isMyDay = true;
      } else {
        CustomCategory? customMatch;
        for (final custom in customCategories) {
          if (custom.name.toLowerCase().replaceAll(' ', '') == tag) {
            customMatch = custom;
            break;
          }
        }
        if (customMatch != null) {
          customCategoryId = customMatch.id;
        } else {
          final builtIn = TodoCategory.values.where((c) => c.name == tag);
          if (builtIn.isNotEmpty) {
            category = builtIn.first;
          } else {
            matched = false;
          }
        }
      }
      if (matched) {
        working = working.replaceRange(match.start, match.end, ' ');
      }
    }

    // Recurrence: daily / every day / weekly / every week / monthly / every month
    final recRegex = RegExp(
      r'\b(every\s+day|daily|every\s+week|weekly|every\s+month|monthly)\b',
      caseSensitive: false,
    );
    final recMatch = recRegex.firstMatch(working);
    if (recMatch != null) {
      final token = recMatch.group(1)!.toLowerCase();
      if (token.contains('day') || token == 'daily') {
        recurrence = RecurrenceRule.daily;
      } else if (token.contains('week') || token == 'weekly') {
        recurrence = RecurrenceRule.weekly;
      } else {
        recurrence = RecurrenceRule.monthly;
      }
      working = working.replaceRange(recMatch.start, recMatch.end, ' ');
    }

    // Dates: YYYY-MM-DD, next week, tomorrow, today
    final isoDateRegex = RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b');
    final isoMatch = isoDateRegex.firstMatch(working);
    if (isoMatch != null) {
      final y = int.parse(isoMatch.group(1)!);
      final m = int.parse(isoMatch.group(2)!);
      final d = int.parse(isoMatch.group(3)!);
      dueDate = DateTime(y, m, d);
      working = working.replaceRange(isoMatch.start, isoMatch.end, ' ');
    } else {
      final wordDateRegex =
          RegExp(r'\b(next\s+week|tomorrow|today)\b', caseSensitive: false);
      final wordMatch = wordDateRegex.firstMatch(working);
      if (wordMatch != null) {
        final token = wordMatch.group(1)!.toLowerCase();
        final today = DateTime(current.year, current.month, current.day);
        if (token == 'today') {
          dueDate = today;
          isMyDay = true;
        } else if (token == 'tomorrow') {
          dueDate = today.add(const Duration(days: 1));
        } else {
          dueDate = today.add(const Duration(days: 7));
        }
        working = working.replaceRange(wordMatch.start, wordMatch.end, ' ');
      }
    }

    // Time: 5pm, 7:30am, 14:00
    final timeRegex =
        RegExp(r'\b(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b|\b([01]?\d|2[0-3]):([0-5]\d)\b', caseSensitive: false);
    final timeMatch = timeRegex.firstMatch(working);
    if (timeMatch != null) {
      int hour;
      int minute;
      if (timeMatch.group(1) != null) {
        hour = int.parse(timeMatch.group(1)!);
        minute = int.tryParse(timeMatch.group(2) ?? '0') ?? 0;
        final period = timeMatch.group(3)!.toLowerCase();
        if (period == 'pm' && hour < 12) {
          hour += 12;
        } else if (period == 'am' && hour == 12) {
          hour = 0;
        }
      } else {
        hour = int.parse(timeMatch.group(4)!);
        minute = int.parse(timeMatch.group(5)!);
      }
      final base = dueDate ?? DateTime(current.year, current.month, current.day);
      reminderAt = DateTime(base.year, base.month, base.day, hour, minute);
      dueDate ??= base;
      working = working.replaceRange(timeMatch.start, timeMatch.end, ' ');
    }

    final cleanTitle = working.replaceAll(RegExp(r'\s+'), ' ').trim();
    return ParsedTaskInput(
      title: cleanTitle.isEmpty ? input.trim() : cleanTitle,
      dueDate: dueDate,
      reminderAt: reminderAt,
      priority: priority,
      category: category,
      customCategoryId: customCategoryId,
      recurrence: recurrence,
      isMyDay: isMyDay,
    );
  }
}
