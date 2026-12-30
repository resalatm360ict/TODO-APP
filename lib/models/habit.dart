class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.colorArgb,
    this.completedDates = const <String>[],
    required this.createdAt,
  });

  final String id;
  final String title;
  final int colorArgb;
  final List<String> completedDates;
  final DateTime createdAt;

  static String dateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  bool isCompletedOn(DateTime date) => completedDates.contains(dateKey(date));

  int get currentStreak {
    final set = completedDates.toSet();
    final now = DateTime.now();
    var streak = 0;
    for (var i = 0; i < 365; i++) {
      final day = DateTime(now.year, now.month, now.day - i);
      if (set.contains(dateKey(day))) {
        streak++;
      } else if (i == 0) {
        continue;
      } else {
        break;
      }
    }
    return streak;
  }

  Habit toggleDate(DateTime date) {
    final key = dateKey(date);
    final updated = List<String>.from(completedDates);
    if (updated.contains(key)) {
      updated.remove(key);
    } else {
      updated.add(key);
    }
    return Habit(
      id: id,
      title: title,
      colorArgb: colorArgb,
      completedDates: updated,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'colorArgb': colorArgb,
      'completedDates': completedDates,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Habit.fromJson(Map<String, dynamic> json) {
    final datesRaw = json['completedDates'];
    final dates = datesRaw is List
        ? datesRaw.whereType<String>().toList()
        : <String>[];
    final createdRaw = json['createdAt'] as String?;
    return Habit(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: (json['title'] as String?) ?? '',
      colorArgb: (json['colorArgb'] as int?) ?? 0xFF3F51B5,
      completedDates: dates,
      createdAt: createdRaw != null
          ? DateTime.tryParse(createdRaw) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
