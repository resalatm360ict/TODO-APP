import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/habit.dart';
import '../models/task_template.dart';
import '../models/todo_item.dart';

class TodoStorage {
  static const String _todosKey = 'todo_items_v1';
  static const String _settingsKey = 'app_settings_v1';
  static const String _habitsKey = 'habits_v1';
  static const String _templatesKey = 'templates_v1';

  Future<List<TodoItem>> loadTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_todosKey);
    if (raw == null || raw.isEmpty) {
      return <TodoItem>[];
    }

    try {
      return parseTodosJson(raw);
    } catch (_) {
      return <TodoItem>[];
    }
  }

  Future<void> saveTodos(List<TodoItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.setString(_todosKey, encoded);
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      return const AppSettings();
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
      return const AppSettings();
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<List<Habit>> loadHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_habitsKey);
    if (raw == null || raw.isEmpty) {
      return <Habit>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <Habit>[];
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Habit.fromJson)
          .toList();
    } catch (_) {
      return <Habit>[];
    }
  }

  Future<void> saveHabits(List<Habit> habits) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _habitsKey,
      jsonEncode(habits.map((h) => h.toJson()).toList()),
    );
  }

  Future<List<TaskTemplate>> loadTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_templatesKey);
    if (raw == null || raw.isEmpty) {
      return defaultTaskTemplates();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return defaultTaskTemplates();
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TaskTemplate.fromJson)
          .toList();
    } catch (_) {
      return defaultTaskTemplates();
    }
  }

  Future<void> saveTemplates(List<TaskTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _templatesKey,
      jsonEncode(templates.map((t) => t.toJson()).toList()),
    );
  }

  String exportTodosJson(List<TodoItem> items) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(items.map((item) => item.toJson()).toList());
  }

  List<TodoItem> parseTodosJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Expected a JSON array of todo items.');
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TodoItem.fromJson)
        .toList();
  }

  String _csvCell(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  String exportTodosCsv(List<TodoItem> items) {
    final buffer = StringBuffer()
      ..writeln(
        'id,title,notes,status,completed,priority,category,dueDate,recurrence,isPinned,isMyDay,trackedSeconds',
      );
    for (final item in items) {
      buffer.writeln(
        <String>[
          _csvCell(item.id),
          _csvCell(item.title),
          _csvCell(item.notes),
          _csvCell(item.status.name),
          item.isCompleted ? 'true' : 'false',
          _csvCell(item.priority.name),
          _csvCell(item.category.name),
          _csvCell(item.dueDate?.toIso8601String() ?? ''),
          _csvCell(item.recurrence.name),
          item.isPinned ? 'true' : 'false',
          item.isMyDay ? 'true' : 'false',
          '${item.trackedSeconds}',
        ].join(','),
      );
    }
    return buffer.toString();
  }

  String _icsDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  String exportTodosIcs(List<TodoItem> items) {
    final buffer = StringBuffer()
      ..writeln('BEGIN:VCALENDAR')
      ..writeln('VERSION:2.0')
      ..writeln('PRODID:-//TodoApp//Flutter//EN');
    for (final item in items) {
      final due = item.dueDate;
      if (due == null || item.isDeleted) {
        continue;
      }
      final day = _icsDate(due);
      final nextDay = _icsDate(due.add(const Duration(days: 1)));
      buffer
        ..writeln('BEGIN:VEVENT')
        ..writeln('UID:${item.id}@todoapp.local')
        ..writeln('DTSTART;VALUE=DATE:$day')
        ..writeln('DTEND;VALUE=DATE:$nextDay')
        ..writeln('SUMMARY:${item.title.replaceAll('\n', ' ')}')
        ..writeln('DESCRIPTION:${item.notes.replaceAll('\n', ' ')}')
        ..writeln('END:VEVENT');
    }
    buffer.writeln('END:VCALENDAR');
    return buffer.toString();
  }
}
