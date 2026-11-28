import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

const dbFileName = 'medtracker.db';

/// Thin wrapper around the on-device SQLite database.
class AppDatabase {
  AppDatabase._(this._db, this.path);

  Database _db;
  final String path;

  static Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reports(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profileId INTEGER NOT NULL,
        data TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS appointments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profileId INTEGER NOT NULL,
        data TEXT NOT NULL
      )''');
  }

  static Future<Database> _openAt(String path) => openDatabase(
        path,
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE profiles(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              relation TEXT,
              avatar INTEGER,
              color INTEGER,
              meals TEXT,
              extra TEXT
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
          await db.execute('CREATE INDEX idx_logs_sched ON dose_logs(scheduledAt)');
          await db.execute('CREATE TABLE settings(k TEXT PRIMARY KEY, v TEXT)');
          await _createV2Tables(db);
        },
        onUpgrade: (db, oldV, newV) async {
          if (oldV < 2) {
            await db.execute('ALTER TABLE profiles ADD COLUMN extra TEXT');
            await _createV2Tables(db);
          }
        },
      );

  static Future<AppDatabase> open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, dbFileName);
    return AppDatabase._(await _openAt(path), path);
  }

  /// Closes the database so its file can be replaced (restore), then reopens.
  Future<void> close() => _db.close();

  Future<void> reopen() async {
    _db = await _openAt(path);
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
    await _db.delete('reports', where: 'profileId = ?', whereArgs: [id]);
    await _db.delete('appointments', where: 'profileId = ?', whereArgs: [id]);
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

  Future<List<DoseLog>> allLogs() async {
    final rows = await _db.query('dose_logs', orderBy: 'scheduledAt');
    return rows.map(DoseLog.fromRow).toList();
  }

  Future<void> saveLog(DoseLog log) async {
    await _db.insert('dose_logs', log.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteLog(String key) async {
    await _db.delete('dose_logs', where: 'key = ?', whereArgs: [key]);
  }

  // Reports ------------------------------------------------------------------

  Future<List<Report>> reports() async {
    final rows = await _db.query('reports', orderBy: 'id DESC');
    return rows.map(Report.fromRow).toList();
  }

  Future<int> saveReport(Report r) async {
    final row = r.toRow();
    if (r.id == null) {
      row.remove('id');
      return _db.insert('reports', row);
    }
    await _db.update('reports', row, where: 'id = ?', whereArgs: [r.id]);
    return r.id!;
  }

  Future<void> deleteReport(int id) =>
      _db.delete('reports', where: 'id = ?', whereArgs: [id]);

  // Appointments -------------------------------------------------------------

  Future<List<Appointment>> appointments() async {
    final rows = await _db.query('appointments', orderBy: 'id');
    return rows.map(Appointment.fromRow).toList();
  }

  Future<int> saveAppointment(Appointment a) async {
    final row = a.toRow();
    if (a.id == null) {
      row.remove('id');
      return _db.insert('appointments', row);
    }
    await _db.update('appointments', row, where: 'id = ?', whereArgs: [a.id]);
    return a.id!;
  }

  Future<void> deleteAppointment(int id) =>
      _db.delete('appointments', where: 'id = ?', whereArgs: [id]);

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
