import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Thin wrapper around the on-device SQLite database.
class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static Future<AppDatabase> open() async {
    final dir = await getDatabasesPath();
    final db = await openDatabase(
      p.join(dir, 'medtracker.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE profiles(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            relation TEXT,
            avatar INTEGER,
            color INTEGER,
            meals TEXT
          )''');
        await db.execute('''
          CREATE TABLE medicines(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            profileId INTEGER NOT NULL,
            data TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE dose_logs(
            key TEXT PRIMARY KEY,
            medicineId INTEGER NOT NULL,
            profileId INTEGER NOT NULL,
            scheduledAt INTEGER NOT NULL,
            status TEXT NOT NULL,
            actionAt INTEGER NOT NULL,
            amount REAL,
            reason TEXT
          )''');
        await db.execute(
            'CREATE INDEX idx_logs_sched ON dose_logs(scheduledAt)');
        await db.execute('''
          CREATE TABLE settings(
            k TEXT PRIMARY KEY,
            v TEXT
          )''');
      },
    );
    return AppDatabase._(db);
  }

  // Profiles -----------------------------------------------------------------

  Future<List<Profile>> profiles() async {
    final rows = await _db.query('profiles', orderBy: 'id');
    return rows.map(Profile.fromRow).toList();
  }

  Future<int> saveProfile(Profile pr) async {
    final row = pr.toRow();
    if (pr.id == null) {
      row.remove('id');
      return _db.insert('profiles', row);
    }
    await _db.update('profiles', row, where: 'id = ?', whereArgs: [pr.id]);
    return pr.id!;
  }

  Future<void> deleteProfile(int id) async {
    await _db.delete('profiles', where: 'id = ?', whereArgs: [id]);
    await _db.delete('medicines', where: 'profileId = ?', whereArgs: [id]);
    await _db.delete('dose_logs', where: 'profileId = ?', whereArgs: [id]);
  }

  // Medicines ----------------------------------------------------------------

  Future<List<Medicine>> medicines() async {
    final rows = await _db.query('medicines', orderBy: 'id');
    return rows.map(Medicine.fromRow).toList();
  }

  Future<int> saveMedicine(Medicine m) async {
    final row = m.toRow();
    if (m.id == null) {
      row.remove('id');
      return _db.insert('medicines', row);
    }
    await _db.update('medicines', row, where: 'id = ?', whereArgs: [m.id]);
    return m.id!;
  }

  Future<void> deleteMedicine(int id) async {
    await _db.delete('medicines', where: 'id = ?', whereArgs: [id]);
    await _db.delete('dose_logs', where: 'medicineId = ?', whereArgs: [id]);
  }

  // Dose logs ----------------------------------------------------------------

  Future<List<DoseLog>> logsSince(DateTime from) async {
    final rows = await _db.query('dose_logs',
        where: 'scheduledAt >= ?', whereArgs: [from.millisecondsSinceEpoch]);
    return rows.map(DoseLog.fromRow).toList();
  }

  Future<void> saveLog(DoseLog log) async {
    await _db.insert('dose_logs', log.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteLog(String key) async {
    await _db.delete('dose_logs', where: 'key = ?', whereArgs: [key]);
  }

  // Settings -----------------------------------------------------------------

  Future<Map<String, String>> settings() async {
    final rows = await _db.query('settings');
    return {
      for (final r in rows) r['k'] as String: (r['v'] as String?) ?? '',
    };
  }

  Future<void> setSetting(String k, String v) async {
    await _db.insert('settings', {'k': k, 'v': v},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
