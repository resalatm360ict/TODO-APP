class AppStrings {
  const AppStrings._(this.lang);

  final String lang;

  bool get isBn => lang == 'bn';

  static AppStrings of(String lang) => AppStrings._(lang == 'bn' ? 'bn' : 'en');

  // Navigation & Titles
  String get navTasks => isBn ? 'কাজসমূহ' : 'Tasks';
  String get navCalendar => isBn ? 'ক্যালেন্ডার' : 'Calendar';
  String get navHabits => isBn ? 'অভ্যাস' : 'Habits';
  String get navFocus => isBn ? 'ফোকাস' : 'Focus';
  String get navStats => isBn ? 'পরিসংখ্যান' : 'Stats';

  String get titleTasks => isBn ? 'আমার কাজসমূহ' : 'My Tasks';
  String get titleCalendar => isBn ? 'ক্যালেন্ডার' : 'Calendar';
  String get titleHabits => isBn ? 'অভ্যাস ট্র্যাকার' : 'Habits';
  String get titleFocus => isBn ? 'ফোকাস টাইমার' : 'Focus Timer';
  String get titleStats => isBn ? 'পরিসংখ্যান' : 'Statistics';
  String get titleSettings => isBn ? 'সেটিংস' : 'Settings';
  String get titleTrash => isBn ? 'ট্র্যাশ' : 'Trash';
  String get titleTemplates => isBn ? 'টেমপ্লেট' : 'Templates';

  // Common Actions
  String get addTask => isBn ? 'কাজ যোগ করুন' : 'Add Task';
  String get quickAddHint => isBn
      ? 'দ্রুত যোগ করুন (যেমন: Bill tomorrow 5pm #work !high)'
      : 'Quick add (e.g. Pay bill tomorrow 5pm #work !high)';
  String get searchHint => isBn ? 'কাজ খুঁজুন...' : 'Search tasks...';
  String get clearDone => isBn ? 'সম্পন্ন মুছুন' : 'Clear done';
  String get progress => isBn ? 'অগ্রগতি' : 'Progress';
  String get total => isBn ? 'মোট' : 'Total';
  String get active => isBn ? 'চলমান' : 'Active';
  String get done => isBn ? 'সম্পন্ন' : 'Done';
  String get overdue => isBn ? 'মেয়াদোত্তীর্ণ' : 'Overdue';
  String get select => isBn ? 'বাছাই' : 'Select';
  String get cancel => isBn ? 'বাতিল' : 'Cancel';

  // Views
  String get viewList => isBn ? 'তালিকা' : 'List';
  String get viewKanban => isBn ? 'কানবান' : 'Kanban';
  String get viewMatrix => isBn ? 'ম্যাট্রিক্স' : 'Matrix';

  // Filters
  String get filterAll => isBn ? 'সব' : 'All';
  String get filterMyDay => isBn ? 'আমার দিন' : 'My Day';
  String get filterActive => isBn ? 'চলমান' : 'Active';
  String get filterCompleted => isBn ? 'সম্পন্ন' : 'Completed';
  String get filterToday => isBn ? 'আজ' : 'Today';
  String get filterOverdue => isBn ? 'মেয়াদোত্তীর্ণ' : 'Overdue';
}
