import 'package:material_ui/material_ui.dart';

import '../models/todo_item.dart';

IconData categoryIcon(TodoCategory category) {
  return switch (category) {
    TodoCategory.personal => Icons.person_outline,
    TodoCategory.work => Icons.work_outline,
    TodoCategory.study => Icons.school_outlined,
    TodoCategory.shopping => Icons.shopping_cart_outlined,
    TodoCategory.health => Icons.favorite_outline,
    TodoCategory.other => Icons.label_outline,
  };
}

Color categoryColor(TodoCategory category) {
  return switch (category) {
    TodoCategory.personal => Colors.indigo,
    TodoCategory.work => Colors.blueGrey,
    TodoCategory.study => Colors.deepPurple,
    TodoCategory.shopping => Colors.orange,
    TodoCategory.health => Colors.teal,
    TodoCategory.other => Colors.grey,
  };
}

Color priorityColor(TodoPriority priority, ColorScheme scheme) {
  return switch (priority) {
    TodoPriority.low => Colors.teal,
    TodoPriority.medium => scheme.primary,
    TodoPriority.high => scheme.error,
  };
}
