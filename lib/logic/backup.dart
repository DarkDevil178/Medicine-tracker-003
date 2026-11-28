import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/app_state.dart';
import '../data/files.dart';
import '../data/models.dart';

const _format = 'medtracker-backup';

/// Summary of a backup file, shown before restoring.
class BackupInfo {
  final DateTime created;
  final int profiles;
  final int medicines;
  final int reports;
  final Map<String, dynamic> raw;
  BackupInfo(this.created, this.profiles, this.medicines, this.reports, this.raw);
}

/// Writes a backup file (database + report files) and returns its path.
Future<String> exportBackup(AppState s) async {
  List<int> dbBytes;
  await s.db.close();
  try {
    dbBytes = await File(s.db.path).readAsBytes();
  } finally {
    await s.db.reopen();
  }
  final files = <String, String>{};
  final dir = Directory(reportsDir);
  if (await dir.exists()) {
    await for (final e in dir.list()) {
      if (e is File) files[p.basename(e.path)] = base64Encode(await e.readAsBytes());
    }
  }
  final now = DateTime.now();
  final data = {
    'format': _format,
    'version': 1,
    'created': now.millisecondsSinceEpoch,
    'profiles': s.profiles.length,
    'medicines': s.medicines.length,
    'reports': s.reports.length,
    'db': base64Encode(dbBytes),
    'files': files,
  };
  final out = File(p.join((await getTemporaryDirectory()).path,
      'medtracker-backup-${dateKey(now)}.mtb'));
  await out.writeAsString(jsonEncode(data));
  await s.setSetting('lastBackup', now.millisecondsSinceEpoch.toString());
  return out.path;
}

/// Reads and checks a backup file. Returns null if it isn't one.
Future<BackupInfo?> readBackup(String path) async {
  try {
    final raw = jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
    if (raw['format'] != _format) return null;
    return BackupInfo(
      DateTime.fromMillisecondsSinceEpoch((raw['created'] as num).toInt()),
      (raw['profiles'] as num?)?.toInt() ?? 0,
      (raw['medicines'] as num?)?.toInt() ?? 0,
      (raw['reports'] as num?)?.toInt() ?? 0,
      raw,
    );
  } catch (_) {
    return null;
  }
}

/// Replaces everything in the app with the backup's contents.
Future<void> restoreBackup(AppState s, BackupInfo info) async {
  final raw = info.raw;
  final dbBytes = base64Decode(raw['db'] as String);
  await s.db.close();
  for (final suffix in ['', '-wal', '-shm', '-journal']) {
    final f = File('${s.db.path}$suffix');
    if (await f.exists()) await f.delete();
  }
  await File(s.db.path).writeAsBytes(dbBytes, flush: true);

  final dir = Directory(reportsDir);
  if (await dir.exists()) await dir.delete(recursive: true);
  await dir.create(recursive: true);
  final files = Map<String, dynamic>.from((raw['files'] as Map?) ?? const {});
  for (final e in files.entries) {
    await File(reportFilePath(e.key)).writeAsBytes(base64Decode(e.value as String));
  }
  await s.reload();
}

/// Dose history as CSV for spreadsheets. Returns the file path.
Future<String> exportHistoryCsv(AppState s) async {
  String q(String v) => '"${v.replaceAll('"', '""')}"';
  final rows = <String>['Date,Time,Person,Medicine,Dose,Status,Reason,Marked at'];
  final logs = s.allLogs.toList()..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  for (final l in logs) {
    final m = s.medicineById(l.medicineId);
    final pr = s.profileById(l.profileId);
    rows.add([
      dateKey(l.scheduledAt),
      formatMinutes(l.scheduledAt.hour * 60 + l.scheduledAt.minute),
      q(pr?.name ?? ''),
      q(m?.displayName ?? ''),
      q(m == null ? '' : '${formatAmount(l.amount)} ${m.form.unit(l.amount)}'),
      l.status.name,
      q(l.reason),
      '${dateKey(l.actionAt)} ${formatMinutes(l.actionAt.hour * 60 + l.actionAt.minute)}',
    ].join(','));
  }
  final out = File(p.join((await getTemporaryDirectory()).path,
      'medtracker-history-${dateKey(DateTime.now())}.csv'));
  await out.writeAsString(rows.join('\n'));
  return out.path;
}
