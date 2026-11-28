import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../logic/backup.dart';
import '../widgets/common.dart';
import 'reports_screen.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${t('Something went wrong')}: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final last = int.tryParse(state.setting('lastBackup'));
    return Scaffold(
      appBar: AppBar(title: Text(t('Backup and restore'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            t('Everything stays on this phone. Make a backup file and keep it somewhere safe, like Google Drive or WhatsApp to yourself. If you change or reset your phone, restore from it.'),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            last == null
                ? t('No backup made yet.')
                : tf('Last backup: {date}',
                    {'date': formatDate(DateTime.fromMillisecondsSinceEpoch(last))}),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (_busy) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _busy
                ? null
                : () => _run(() async {
                      final path = await exportBackup(state);
                      await shareFiles([path], t('Medicine Tracker backup'));
                    }),
            icon: const Icon(Icons.backup_outlined),
            label: Text(t('Make backup file')),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _busy
                ? null
                : () => _run(() async {
                      final res = await FilePicker.platform.pickFiles(type: FileType.any);
                      final path = res?.files.single.path;
                      if (path == null) return;
                      final info = await readBackup(path);
                      if (!context.mounted) return;
                      if (info == null) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(t('That file is not a Medicine Tracker backup.'))));
                        return;
                      }
                      final ok = await confirm(
                        context,
                        t('Restore this backup?'),
                        tf('Backup from {date}: {p} profiles, {m} medicines, {r} reports.\n\nEverything currently in the app will be replaced.',
                            {
                              'date': formatDate(info.created),
                              'p': info.profiles,
                              'm': info.medicines,
                              'r': info.reports,
                            }),
                        ok: t('Restore'),
                      );
                      if (!ok) return;
                      await restoreBackup(state, info);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(t('Backup restored.'))));
                      }
                    }),
            icon: const Icon(Icons.restore),
            label: Text(t('Restore from backup file')),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _busy
                ? null
                : () => _run(() async {
                      final path = await exportHistoryCsv(state);
                      await shareFiles([path], t('Dose history'));
                    }),
            icon: const Icon(Icons.table_chart_outlined),
            label: Text(t('Export history as CSV')),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Monthly backup reminder')),
            value: state.setting('backupReminder') != '0',
            onChanged: (v) => state.setSetting('backupReminder', v ? '1' : '0'),
          ),
        ],
      ),
    );
  }
}
