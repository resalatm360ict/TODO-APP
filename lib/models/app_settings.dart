import 'package:material_ui/material_ui.dart';

class AccentOption {
  const AccentOption({
    required this.key,
    required this.label,
    required this.color,
  });

  final String key;
  final String label;
  final Color color;
}

const List<AccentOption> kAccentOptions = <AccentOption>[
  AccentOption(key: 'indigo', label: 'Indigo', color: Colors.indigo),
  AccentOption(key: 'teal', label: 'Teal', color: Colors.teal),
  AccentOption(key: 'rose', label: 'Rose', color: Colors.pink),
  AccentOption(key: 'amber', label: 'Amber', color: Colors.amber),
  AccentOption(key: 'emerald', label: 'Emerald', color: Colors.green),
  AccentOption(key: 'purple', label: 'Purple', color: Colors.deepPurple),
];

class CustomCategory {
  const CustomCategory({
    required this.id,
    required this.name,
    required this.colorArgb,
  });

  final String id;
  final String name;
  final int colorArgb;

  Color get color => Color(colorArgb);

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'colorArgb': colorArgb,
    };
  }

  factory CustomCategory.fromJson(Map<String, dynamic> json) {
    return CustomCategory(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: (json['name'] as String?) ?? '',
      colorArgb: (json['colorArgb'] as int?) ?? 0xFF3F51B5,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.isDarkMode = false,
    this.accentKey = 'indigo',
    this.completedPomodoros = 0,
    this.languageCode = 'en',
    this.pinCode,
    this.customCategories = const <CustomCategory>[],
  });

  final bool isDarkMode;
  final String accentKey;
  final int completedPomodoros;
  final String languageCode;
  final String? pinCode;
  final List<CustomCategory> customCategories;

  Color get seedColor {
    for (final option in kAccentOptions) {
      if (option.key == accentKey) {
        return option.color;
      }
    }
    return Colors.indigo;
  }

  AppSettings copyWith({
    bool? isDarkMode,
    String? accentKey,
    int? completedPomodoros,
    String? languageCode,
    String? pinCode,
    bool clearPinCode = false,
    List<CustomCategory>? customCategories,
  }) {
    return AppSettings(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      accentKey: accentKey ?? this.accentKey,
      completedPomodoros: completedPomodoros ?? this.completedPomodoros,
      languageCode: languageCode ?? this.languageCode,
      pinCode: clearPinCode ? null : (pinCode ?? this.pinCode),
      customCategories: customCategories ?? this.customCategories,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'isDarkMode': isDarkMode,
      'accentKey': accentKey,
      'completedPomodoros': completedPomodoros,
      'languageCode': languageCode,
      'pinCode': pinCode,
      'customCategories': customCategories.map((c) => c.toJson()).toList(),
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final catsRaw = json['customCategories'];
    final customCategories = catsRaw is List
        ? catsRaw
            .whereType<Map<String, dynamic>>()
            .map(CustomCategory.fromJson)
            .toList()
        : <CustomCategory>[];
    return AppSettings(
      isDarkMode: (json['isDarkMode'] as bool?) ?? false,
      accentKey: (json['accentKey'] as String?) ?? 'indigo',
      completedPomodoros: (json['completedPomodoros'] as int?) ?? 0,
      languageCode: (json['languageCode'] as String?) ?? 'en',
      pinCode: json['pinCode'] as String?,
      customCategories: customCategories,
    );
  }
}
