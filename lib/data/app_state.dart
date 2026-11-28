import 'package:flutter/material.dart';

import '../logic/schedule_engine.dart';
import '../theme/app_themes.dart';
import 'database.dart';
import 'models.dart';

/// Holds everything the screens show and saves changes to the database.
class AppState extends ChangeNotifier {
  AppState(this._db);

  final AppDatabase _db;

  bool loaded = false;
  List<Profile> profiles = [];
  List<Medicine> medicines = [];
  final Map<String, DoseLog> _logs = {};
  Map<String, String> _settings = {};

  // Settings -----------------------------------------------------------------

  bool get onboarded => _settings['onboarded'] == '1';
  String get themeId => _settings['theme'] ?? 'blush';
  ThemeMode get themeMode {
    switch (_settings['mode']) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  double get textScale => double.tryParse(_settings['textScale'] ?? '') ?? 1.0;

  AppThemeDef get theme => themeById(themeId);

  Future<void> setSetting(String k, String v) async {
    _settings[k] = v;
    notifyListeners();
    await _db.setSetting(k, v);
  }

  Future<void> setThemeMode(ThemeMode m) => setSetting(
      'mode',
      m == ThemeMode.light
          ? 'light'
          : m == ThemeMode.dark
              ? 'dark'
              : 'system');

  // Loading ------------------------------------------------------------------

  Future<void> load() async {
    _settings = await _db.settings();
    profiles = await _db.profiles();
    medicines = await _db.medicines();
    final since = DateTime.now().subtract(const Duration(days: 400));
    _logs.clear();
    for (final l in await _db.logsSince(since)) {
      _logs[l.key] = l;
    }
    loaded = true;
    notifyListeners();
  }

  Map<int, Profile> get profileMap => {for (final p in profiles) p.id!: p};

  Profile? profileById(int id) {
    for (final p in profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  Medicine? medicineById(int id) {
    for (final m in medicines) {
      if (m.id == id) return m;
    }
    return null;
  }

  // Profiles -----------------------------------------------------------------

  Future<Profile> saveProfile(Profile p) async {
    final id = await _db.saveProfile(p);
    p.id = id;
    final i = profiles.indexWhere((x) => x.id == id);
    if (i >= 0) {
      profiles[i] = p;
    } else {
      profiles.add(p);
    }
    notifyListeners();
    return p;
  }

  Future<void> deleteProfile(Profile p) async {
    if (p.id == null) return;
    await _db.deleteProfile(p.id!);
    profiles.removeWhere((x) => x.id == p.id);
    medicines.removeWhere((m) => m.profileId == p.id);
    _logs.removeWhere((_, l) => l.profileId == p.id);
    notifyListeners();
  }

  // Medicines ----------------------------------------------------------------

  Future<Medicine> saveMedicine(Medicine m) async {
    final id = await _db.saveMedicine(m);
    m.id = id;
    final i = medicines.indexWhere((x) => x.id == id);
    if (i >= 0) {
      medicines[i] = m;
    } else {
      medicines.add(m);
    }
    notifyListeners();
    return m;
  }

  Future<void> deleteMedicine(Medicine m) async {
    if (m.id == null) return;
    await _db.deleteMedicine(m.id!);
    medicines.removeWhere((x) => x.id == m.id);
    _logs.removeWhere((_, l) => l.medicineId == m.id);
    notifyListeners();
  }

  Future<void> addStock(Medicine m, double amount) async {
    m.stock = (m.stock ?? 0) + amount;
    await saveMedicine(m);
  }

  Future<void> setPaused(Medicine m, bool paused,
      {DateTime? from, DateTime? to}) async {
    m.paused = paused;
    m.pauseFrom = paused ? (from ?? dateOnly(DateTime.now())) : null;
    m.pauseTo = paused ? to : null;
    await saveMedicine(m);
  }

  // Doses --------------------------------------------------------------------

  List<PlannedDose> dosesForDay(DateTime day) =>
      ScheduleEngine.dosesForDay(medicines, profileMap, day);

  DoseLog? logFor(PlannedDose d) => _logs[d.key];

  Future<void> markDose(PlannedDose d, DoseStatus status,
      {String reason = ''}) async {
    final existing = _logs[d.key];
    // Put back stock taken by an earlier "Taken" on this dose.
    if (existing != null && existing.status == DoseStatus.taken) {
      _restoreStock(d.medicine, existing.amount);
    }
    final log = DoseLog(
      key: d.key,
      medicineId: d.medicine.id!,
      profileId: d.profile.id!,
      scheduledAt: d.at,
      status: status,
      actionAt: DateTime.now(),
      amount: d.medicine.doseAmount,
      reason: reason,
    );
    _logs[d.key] = log;
    if (status == DoseStatus.taken) {
      _useStock(d.medicine, d.medicine.doseAmount);
    }
    notifyListeners();
    await _db.saveLog(log);
    await _db.saveMedicine(d.medicine);
  }

  Future<void> clearDose(PlannedDose d) async {
    final existing = _logs.remove(d.key);
    if (existing == null) return;
    if (existing.status == DoseStatus.taken) {
      _restoreStock(d.medicine, existing.amount);
      await _db.saveMedicine(d.medicine);
    }
    notifyListeners();
    await _db.deleteLog(d.key);
  }

  /// As-needed doses logged on [day] for [m].
  List<DoseLog> prnLogs(Medicine m, DateTime day) {
    final d = dateOnly(day);
    return _logs.values
        .where((l) =>
            l.medicineId == m.id &&
            l.key.startsWith('prn-') &&
            dateOnly(l.scheduledAt) == d)
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  DoseLog? lastPrnLog(Medicine m) {
    DoseLog? last;
    for (final l in _logs.values) {
      if (l.medicineId != m.id || !l.key.startsWith('prn-')) continue;
      if (last == null || l.scheduledAt.isAfter(last.scheduledAt)) last = l;
    }
    return last;
  }

  Future<void> logPrn(Medicine m) async {
    final now = DateTime.now();
    final log = DoseLog(
      key: 'prn-${m.id}-${now.millisecondsSinceEpoch}',
      medicineId: m.id!,
      profileId: m.profileId,
      scheduledAt: now,
      status: DoseStatus.taken,
      actionAt: now,
      amount: m.doseAmount,
    );
    _logs[log.key] = log;
    _useStock(m, m.doseAmount);
    notifyListeners();
    await _db.saveLog(log);
    await _db.saveMedicine(m);
  }

  Future<void> deletePrnLog(Medicine m, DoseLog log) async {
    _logs.remove(log.key);
    _restoreStock(m, log.amount);
    notifyListeners();
    await _db.deleteLog(log.key);
    await _db.saveMedicine(m);
  }

  void _useStock(Medicine m, double amount) {
    if (m.stock == null) return;
    m.stock = (m.stock! - amount).clamp(0, double.infinity).toDouble();
  }

  void _restoreStock(Medicine m, double amount) {
    if (m.stock == null) return;
    m.stock = m.stock! + amount;
  }

  /// History for one medicine, newest first.
  List<DoseLog> historyFor(Medicine m) {
    final list = _logs.values.where((l) => l.medicineId == m.id).toList();
    list.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    return list;
  }
}
