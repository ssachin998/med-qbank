import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text('Profile',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          const Card(
              child: ListTile(
                  contentPadding: EdgeInsets.all(16),
                  leading: CircleAvatar(
                      radius: 25, child: Icon(Icons.person_rounded)),
                  title: Text('My study profile',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                      'Your content and progress remain on this device.'))),
          const SizedBox(height: 24),
          Text('Preferences',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Card(
              child: Column(children: [
            SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark mode'),
                subtitle: const Text('Use a darker appearance'),
                value: settings.themeMode == ThemeMode.dark,
                onChanged: (enabled) => ref
                        .read(settingsProvider.notifier)
                        .state =
                    settings.copyWith(
                        themeMode: enabled ? ThemeMode.dark : ThemeMode.light)),
            const Divider(height: 1),
            const ListTile(
                leading: Icon(Icons.timer_outlined),
                title: Text('Daily study goal'),
                trailing: Text('30 min')),
            const Divider(height: 1),
            const ListTile(
                leading: Icon(Icons.text_fields_rounded),
                title: Text('Question font size'),
                trailing: Text('Medium'))
          ])),
          const SizedBox(height: 24),
          Text('Data',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Card(
              child: Column(children: [
            ListTile(
                leading: const Icon(Icons.folder_zip_rounded),
                title: const Text('Import QBank JSON ZIP'),
                subtitle: const Text(
                    'Recommended: structured questions, images and tables'),
                onTap: () => context.push('/admin/json-import')),
            const Divider(height: 1),
            ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Import PDF content'),
                subtitle: const Text('Legacy extraction workflow'),
                onTap: () => context.push('/admin/import')),
            const Divider(height: 1),
            ListTile(
                leading: const Icon(Icons.ios_share_outlined),
                title: const Text('Export progress'),
                subtitle:
                    const Text('Creates a private progress-only JSON backup'),
                onTap: () async {
                  final file = await ref
                      .read(progressBackupServiceProvider)
                      .exportProgress();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Progress exported: ${file.path}')));
                  }
                }),
            const Divider(height: 1),
            ListTile(
                leading: const Icon(Icons.restore_rounded),
                title: const Text('Restore progress'),
                subtitle:
                    const Text('Restore a compatible private JSON backup'),
                onTap: () async {
                  final result = await FilePicker.platform.pickFiles(
                      type: FileType.custom, allowedExtensions: const ['json']);
                  final path = result?.files.single.path;
                  if (path == null || !context.mounted) return;
                  try {
                    final report = await ref
                        .read(progressRestoreServiceProvider)
                        .restore(File(path));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(
                              '${report.restored} records restored; ${report.skipped} skipped.')));
                    }
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('This backup could not be restored.')));
                    }
                  }
                }),
            const Divider(height: 1),
            ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Reset progress'),
                subtitle: const Text(
                    'Keeps imported content, clears attempts and saves'),
                onTap: () async {
                  final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                              title: const Text('Reset learning progress?'),
                              content: const Text(
                                  'Attempts, tests, bookmarks, flags, and revision schedules will be removed. Imported questions will remain.'),
                              actions: [
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, false),
                                    child: const Text('Cancel')),
                                FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, true),
                                    child: const Text('Reset'))
                              ]));
                  if (confirmed == true) {
                    await ref.read(appDatabaseProvider).resetProgress();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              'Progress reset. Imported content was kept.')));
                    }
                  }
                })
          ]))
        ]);
  }
}
