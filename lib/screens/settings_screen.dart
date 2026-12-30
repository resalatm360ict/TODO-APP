import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../services/auth_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.deletedCount,
    required this.currentUser,
    required this.isSyncing,
    required this.lastSyncedAt,
    required this.onOpenAuth,
    required this.onSyncNow,
    required this.onSignOut,
    required this.onToggleDarkMode,
    required this.onSelectAccent,
    required this.onChangeLanguage,
    required this.onSetPin,
    required this.onLockNow,
    required this.onAddCustomCategory,
    required this.onDeleteCustomCategory,
    required this.onExportJson,
    required this.onExportCsv,
    required this.onExportIcs,
    required this.onImportJson,
    required this.onOpenTrash,
  });

  final AppSettings settings;
  final int deletedCount;
  final AppUser? currentUser;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final VoidCallback onOpenAuth;
  final VoidCallback onSyncNow;
  final VoidCallback onSignOut;
  final ValueChanged<bool> onToggleDarkMode;
  final ValueChanged<String> onSelectAccent;
  final ValueChanged<String> onChangeLanguage;
  final ValueChanged<String?> onSetPin;
  final VoidCallback onLockNow;
  final void Function(String name, int colorArgb) onAddCustomCategory;
  final ValueChanged<String> onDeleteCustomCategory;
  final String Function() onExportJson;
  final String Function() onExportCsv;
  final String Function() onExportIcs;
  final String? Function(String raw, {required bool replaceAll}) onImportJson;
  final VoidCallback onOpenTrash;

  Future<void> _showExportDialog(
    BuildContext context, {
    required String title,
    required String content,
    required String copyLabel,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: SelectableText(
              content,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: content));
              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$copyLabel copied to clipboard')),
                );
              }
            },
            icon: const Icon(Icons.copy, size: 18),
            label: Text('Copy $copyLabel'),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Tasks (JSON)'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: controller,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Paste exported JSON array here...',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () {
              final error = onImportJson(controller.text, replaceAll: false);
              if (error != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error)),
                );
              } else {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Tasks merged from backup')),
                );
              }
            },
            child: const Text('Merge'),
          ),
          FilledButton(
            onPressed: () {
              final error = onImportJson(controller.text, replaceAll: true);
              if (error != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error)),
                );
              } else {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Tasks replaced from backup')),
                );
              }
            },
            child: const Text('Replace All'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _showPinDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set 4-Digit PIN'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: '4-digit PIN',
            border: OutlineInputBorder(),
          ),
        ),
        actions: <Widget>[
          if (settings.pinCode != null)
            TextButton(
              onPressed: () {
                onSetPin(null);
                Navigator.of(context).pop();
              },
              child: const Text('Remove PIN'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final pin = controller.text.trim();
              if (pin.length == 4 && int.tryParse(pin) != null) {
                onSetPin(pin);
                Navigator.of(context).pop();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter 4 digits')),
                );
              }
            },
            child: const Text('Save PIN'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final controller = TextEditingController();
    Color selectedColor = Colors.teal;
    const palette = <Color>[
      Colors.teal,
      Colors.indigo,
      Colors.pink,
      Colors.amber,
      Colors.green,
      Colors.deepPurple,
    ];
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Custom Category'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Category name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: palette.map((c) {
                  final selected = selectedColor.toARGB32() == c.toARGB32();
                  return InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setDialogState(() => selectedColor = c),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  onAddCustomCategory(name, selectedColor.toARGB32());
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Text(
            'Account & Cloud Sync',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: scheme.primaryContainer.withValues(alpha: 0.45),
            child: currentUser == null
                ? ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person_outline),
                    ),
                    title: const Text('Guest Mode (Local Draft)'),
                    subtitle: const Text(
                      'Sign in to save & sync your tasks across devices.',
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: onOpenAuth,
                      child: const Text('Sign In'),
                    ),
                  )
                : Column(
                    children: <Widget>[
                      ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            currentUser!.label.substring(0, 1).toUpperCase(),
                          ),
                        ),
                        title: Text(currentUser!.label),
                        subtitle: Text(
                          isSyncing
                              ? 'Syncing to cloud...'
                              : lastSyncedAt != null
                                  ? 'Synced · ${currentUser!.email}'
                                  : currentUser!.email,
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            TextButton.icon(
                              onPressed: isSyncing ? null : onSyncNow,
                              icon: const Icon(Icons.sync, size: 18),
                              label: const Text('Sync Now'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                onSignOut();
                              },
                              icon: const Icon(Icons.logout, size: 18),
                              label: const Text('Sign Out'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 20),
          Text(
            'Language',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment<String>(value: 'en', label: Text('English')),
              ButtonSegment<String>(value: 'bn', label: Text('বাংলা')),
            ],
            selected: <String>{settings.languageCode},
            onSelectionChanged: (selection) =>
                onChangeLanguage(selection.first),
          ),
          const SizedBox(height: 20),
          Text(
            'Appearance',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  secondary: Icon(
                    settings.isDarkMode
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                  ),
                  title: const Text('Dark Mode'),
                  subtitle: const Text('Saved automatically on this device'),
                  value: settings.isDarkMode,
                  onChanged: onToggleDarkMode,
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Accent Color',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: kAccentOptions.map((option) {
                          final selected = settings.accentKey == option.key;
                          return Tooltip(
                            message: option.label,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => onSelectAccent(option.key),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: option.color,
                                  shape: BoxShape.circle,
                                  border: selected
                                      ? Border.all(
                                          color: scheme.onSurface,
                                          width: 3,
                                        )
                                      : null,
                                ),
                                child: selected
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 18,
                                      )
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Security',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(
                    settings.pinCode == null ? 'Set App Lock PIN' : 'Change PIN',
                  ),
                  subtitle: Text(
                    settings.pinCode == null ? 'Not enabled' : '4-digit PIN active',
                  ),
                  onTap: () => _showPinDialog(context),
                ),
                if (settings.pinCode != null) ...<Widget>[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_person_outlined),
                    title: const Text('Lock App Now'),
                    onTap: () {
                      Navigator.of(context).pop();
                      onLockNow();
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Custom Categories',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
            child: Column(
              children: <Widget>[
                ...settings.customCategories.map(
                  (cat) => ListTile(
                    leading: Icon(Icons.bookmark_outline, color: cat.color),
                    title: Text(cat.name),
                    trailing: IconButton(
                      tooltip: 'Delete category',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => onDeleteCustomCategory(cat.id),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text('Add Custom Category'),
                  onTap: () => _showAddCategoryDialog(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Data & Export',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Trash / Recently Deleted'),
                  trailing: Text('$deletedCount'),
                  onTap: onOpenTrash,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Export Backup (JSON)'),
                  subtitle: const Text('Copy all tasks as JSON'),
                  onTap: () => _showExportDialog(
                    context,
                    title: 'Export Tasks (JSON)',
                    content: onExportJson(),
                    copyLabel: 'JSON',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Export CSV'),
                  subtitle: const Text('Spreadsheet-compatible task export'),
                  onTap: () => _showExportDialog(
                    context,
                    title: 'Export Tasks (CSV)',
                    content: onExportCsv(),
                    copyLabel: 'CSV',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: const Text('Export Calendar (.ics)'),
                  subtitle: const Text('Import due tasks into Google/Apple Calendar'),
                  onTap: () => _showExportDialog(
                    context,
                    title: 'Export Calendar (.ics)',
                    content: onExportIcs(),
                    copyLabel: 'ICS',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Import Backup (JSON)'),
                  subtitle: const Text('Merge or restore tasks from JSON'),
                  onTap: () => _showImportDialog(context),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.cloud_off_outlined),
                  title: Text('Cloud Sync'),
                  subtitle: Text(
                    'Local-first storage is active. Firebase or Supabase sync can be connected when credentials are provided.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
