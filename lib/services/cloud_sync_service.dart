import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_settings.dart';
import '../models/habit.dart';
import '../models/task_template.dart';
import '../models/todo_item.dart';

class CloudUserData {
  const CloudUserData({
    required this.todos,
    required this.habits,
    required this.templates,
    required this.settings,
  });

  final List<TodoItem> todos;
  final List<Habit> habits;
  final List<TaskTemplate> templates;
  final AppSettings settings;

  bool get hasData => todos.isNotEmpty || habits.isNotEmpty;
}

CloudUserData mergeCloudAndGuest(CloudUserData cloud, CloudUserData guest) {
  final todoIds = cloud.todos.map((t) => t.id).toSet();
  final mergedTodos = <TodoItem>[
    ...cloud.todos,
    ...guest.todos.where((t) => !todoIds.contains(t.id)),
  ];

  final habitIds = cloud.habits.map((h) => h.id).toSet();
  final mergedHabits = <Habit>[
    ...cloud.habits,
    ...guest.habits.where((h) => !habitIds.contains(h.id)),
  ];

  final templateIds = cloud.templates.map((t) => t.id).toSet();
  final mergedTemplates = <TaskTemplate>[
    ...cloud.templates,
    ...guest.templates.where((t) => !templateIds.contains(t.id)),
  ];

  final catIds = cloud.settings.customCategories.map((c) => c.id).toSet();
  final mergedCategories = <CustomCategory>[
    ...cloud.settings.customCategories,
    ...guest.settings.customCategories.where((c) => !catIds.contains(c.id)),
  ];

  final maxPomodoros =
      cloud.settings.completedPomodoros >= guest.settings.completedPomodoros
          ? cloud.settings.completedPomodoros
          : guest.settings.completedPomodoros;

  return CloudUserData(
    todos: mergedTodos,
    habits: mergedHabits,
    templates: mergedTemplates,
    settings: cloud.settings.copyWith(
      customCategories: mergedCategories,
      completedPomodoros: maxPomodoros,
    ),
  );
}

abstract class CloudSyncService {
  Future<CloudUserData> fetchUserData(String uid);
  Future<void> syncAll(String uid, CloudUserData data);
}

class FirestoreCloudSyncService implements CloudSyncService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Future<CloudUserData> fetchUserData(String uid) async {
    final userRef = _userDoc(uid);
    final settingsSnap = await userRef.collection('settings').doc('app').get();
    final todosSnap = await userRef.collection('todos').get();
    final habitsSnap = await userRef.collection('habits').get();
    final templatesSnap = await userRef.collection('templates').get();

    final settings = settingsSnap.exists && settingsSnap.data() != null
        ? AppSettings.fromJson(settingsSnap.data()!)
        : const AppSettings();

    final todos =
        todosSnap.docs.map((doc) => TodoItem.fromJson(doc.data())).toList();
    final habits =
        habitsSnap.docs.map((doc) => Habit.fromJson(doc.data())).toList();
    final templates = templatesSnap.docs.isEmpty
        ? defaultTaskTemplates()
        : templatesSnap.docs
            .map((doc) => TaskTemplate.fromJson(doc.data()))
            .toList();

    return CloudUserData(
      todos: todos,
      habits: habits,
      templates: templates,
      settings: settings,
    );
  }

  @override
  Future<void> syncAll(String uid, CloudUserData data) async {
    final userRef = _userDoc(uid);
    final batch = _db.batch();

    batch.set(
      userRef.collection('settings').doc('app'),
      data.settings.toJson(),
    );

    await _replaceCollection(
      batch: batch,
      collection: userRef.collection('todos'),
      items: <String, Map<String, dynamic>>{
        for (final t in data.todos) t.id: t.toJson(),
      },
    );

    await _replaceCollection(
      batch: batch,
      collection: userRef.collection('habits'),
      items: <String, Map<String, dynamic>>{
        for (final h in data.habits) h.id: h.toJson(),
      },
    );

    await _replaceCollection(
      batch: batch,
      collection: userRef.collection('templates'),
      items: <String, Map<String, dynamic>>{
        for (final t in data.templates) t.id: t.toJson(),
      },
    );

    await batch.commit();
  }

  Future<void> _replaceCollection({
    required WriteBatch batch,
    required CollectionReference<Map<String, dynamic>> collection,
    required Map<String, Map<String, dynamic>> items,
  }) async {
    final existing = await collection.get();
    for (final doc in existing.docs) {
      if (!items.containsKey(doc.id)) {
        batch.delete(doc.reference);
      }
    }
    for (final entry in items.entries) {
      batch.set(collection.doc(entry.key), entry.value);
    }
  }
}
