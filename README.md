# TODO-APP

A modern, feature-rich **My Tasks** productivity app built with **Flutter** (Web & Android).

## Features
- **Tasks & Subtasks:** Create/edit tasks with notes, priority, due dates, reminders, recurrence (`Daily`, `Weekly`, `Monthly`), pin, and checklists.
- **Natural Language Quick Add:** e.g. `Pay electricity bill tomorrow 5pm #work !high monthly`
- **Multiple Views:** List (drag-to-reorder), **Kanban Board** (`To Do` / `In Progress` / `Done`), and **Eisenhower Matrix**.
- **Calendar & Agenda:** Month view with task indicators and per-day agenda.
- **Daily Habit Tracker:** Check-in streaks and 28-day heatmap grid.
- **Pomodoro Focus Timer:** `25m` Focus / `5m` Short Break / `15m` Long Break + session tracking.
- **Stats, XP & Badges:** Completion rate, streak, 7-day chart, category/priority breakdown, level & achievements.
- **Templates & Trash:** Built-in + custom task templates, soft-delete Trash with restore.
- **Personalization & Security:** Light/Dark mode, 6 accent colors, English / বাংলা UI, 4-digit PIN lock.
- **Export & Backup:** JSON export/import, CSV export, and `.ics` calendar export.
- **Guest-First Auth & Cloud Sync:** Ready for Firebase Auth (Email/Password + Google Sign-In) and Cloud Firestore sync.

## Getting Started

### Run on Web (Chrome)
```powershell
flutter pub get
flutter run -d chrome
```

### Build Release Android APK
```powershell
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`

## Firebase Setup (Optional)
1. Create a Firebase project and enable **Authentication** (`Email/Password` + `Google`) and **Cloud Firestore**.
2. Publish the rules from `firestore.rules`.
3. Run:
   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
