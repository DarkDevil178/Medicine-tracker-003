import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../logic/alarm_planner.dart';
import '../logic/schedule_engine.dart';
import '../platform/native_bridge.dart';
import '../theme/app_themes.dart';
import 'database.dart';
import 'models.dart';

/// Holds everything the screens show and saves changes to the database.
class AppState extends ChangeNotifier {
  AppState(this._db);

  final AppDatabase _db;
  AppDatabase get db => _db;

  bool loaded = false;
  List<Profile> profiles = [];
  List<Medicine> medicines = [];
  List<Report> reports = [];
  List<Appointment> appointments = [];
  final Map<String, DoseLog> _logs = {};
  Map<String, String> _settings = {};
  Timer? _scheduleTimer;

  // Settings -----------------------------------------------------------------

  String setting(String k, [String fallback = '']) => _settings[k] ?? fallback;

  bool get onboarded => _settings['onboarded'] == '1';
  String get themeId => _settings['theme'] ?? 'neon';
  String get language => _settings['language'] ?? 'en';
  ThemeMode get themeMode {
    switch (_settings['mode'] ?? 'dark') {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  double get textScale => double.tryParse(_settings['textScale'] ?? '') ?? 1.0;
  bool get elderlyMode => _settings['elderly'] == '1';
  double get effectiveTextScale =>
      elderlyMode && textScale < 1.3 ? 1.3 : textScale;
  bool get streaksEnabled => _settings['streaks'] == '1';
  bool get emergencyEnabled => _settings['emergency'] == '1';
  bool get summaryEnabled => _settings['summary'] != '0';
  bool get summaryQuietIfNone => _settings['summaryQuiet'] == '1';
  int get summaryMinutes => int.tryParse(_settings['summaryAt'] ?? '') ?? (21 * 60 + 30);
  bool get nudgeEnabled => _settings['nudge'] != '0';
  int get defaultRefillDays => int.tryParse(_settings['refillDays'] ?? '') ?? 5;

  AppThemeDef get theme => themeById(themeId);

  Future<void> setSetting(String k, String v) async {
    _settings[k] = v;
    if (k == 'language') currentLanguage = v;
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
    currentLanguage = language;
    profiles = await _db.profiles();
    medicines = await _db.medicines();
    reports = await _db.reports();
    appointments = await _db.appointments();
    _logs.clear();
    for (final l in await _db.allLogs()) {
      _logs[l.key] = l;
    }
    if (!_settings.containsKey('trackSince')) {
      final now = DateTime.now().millisecondsSinceEpoch.toString();
      _settings['trackSince'] = now;
      await _db.setSetting('trackSince', now);
    }
    loaded = true;
    await autoMarkMissed();
    notifyListeners();
  }

  /// Reload after a restore.
  Future<void> reload() async {
    await _db.reopen();
    await load();
  }

  /// Redraw screens and resync alarms.
  void refresh() => notifyListeners();

  @override
  void notifyListeners() {
    super.notifyListeners();
    _scheduleTimer?.cancel();
    _scheduleTimer = Timer(const Duration(milliseconds: 600), syncNative);
  }

  /// Push alarms, widget text and the emergency card to Android.
  Future<void> syncNative() async {
    if (!loaded) return;
    await NativeBridge.scheduleAll(AlarmPlanner.build(this));
    final (title, body) = AlarmPlanner.widgetText(this);
    await NativeBridge.updateWidget(title, body);
    await _syncEmergency();
  }

  Future<void> _syncEmergency() async {
    final shown = emergencyEnabled
        ? profiles.where((p) => p.emergencyOnLock && p.hasEmergencyInfo).toList()
        : <Profile>[];
    if (shown.isEmpty) {
      await NativeBridge.hideEmergency();
      return;
    }
    final body = shown.map((p) {
      final parts = <String>[
        p.name,
        if (p.bloodGroup.isNotEmpty) '${t('Blood group')}: ${p.bloodGroup}',
        if (p.allergies.isNotEmpty) '${t('Allergies')}: ${p.allergies}',
        if (p.conditions.isNotEmpty) '${t('Conditions')}: ${p.conditions}',
        if (p.emergencyContacts.isNotEmpty) '${t('Contacts')}: ${p.emergencyContacts}',
      ];
      return parts.join(' · ');
    }).join('\n');
    await NativeBridge.showEmergency(t('Emergency card'), body);
  }

  /// Marks doses as missed once both retries have passed without an answer.
  Future<void> autoMarkMissed() async {
    final since = DateTime.fromMillisecondsSinceEpoch(
        int.tryParse(_settings['trackSince'] ?? '') ?? 0);
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(minutes: 25));
    for (var d = 1; d >= 0; d--) {
      final day = dateOnly(now).subtract(Duration(days: d));
      for (final dose in dosesForDay(day)) {
        if (dose.at.isBefore(since) || !dose.at.isBefore(cutoff)) continue;
        if (_logs.containsKey(dose.key)) continue;
        final log = DoseLog(
          key: dose.key,
          medicineId: dose.medicine.id!,
          profileId: dose.profile.id!,
          scheduledAt: dose.at,
          status: DoseStatus.missed,
          actionAt: now,
          amount: dose.medicine.doseAmount,
        );
        _logs[dose.key] = log;
        await _db.saveLog(log);
      }
    }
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
    reports.removeWhere((r) => r.profileId == p.id);
    appointments.removeWhere((a) => a.profileId == p.id);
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

  Future<void> moveDoseTime(Medicine m, DoseTime time, int newMinutes) async {
    time.useMeal = false;
    time.minutes = newMinutes;
    await saveMedicine(m);
  }

  // Doses --------------------------------------------------------------------

  List<PlannedDose> dosesForDay(DateTime day) =>
      ScheduleEngine.dosesForDay(medicines, profileMap, day);

  DoseLog? logFor(PlannedDose d) => _logs[d.key];

  Iterable<DoseLog> get allLogs => _logs.values;

  Future<void> markDose(PlannedDose d, DoseStatus status,
      {String reason = ''}) async {
    final existing = _logs[d.key];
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

  List<DoseLog> historyFor(Medicine m) {
    final list = _logs.values.where((l) => l.medicineId == m.id).toList();
    list.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    return list;
  }

  // Reports ------------------------------------------------------------------

  Future<Report> saveReport(Report r) async {
    final id = await _db.saveReport(r);
    r.id = id;
    final i = reports.indexWhere((x) => x.id == id);
    if (i >= 0) {
      reports[i] = r;
    } else {
      reports.insert(0, r);
    }
    notifyListeners();
    return r;
  }

  Future<void> deleteReport(Report r) async {
    if (r.id == null) return;
    await _db.deleteReport(r.id!);
    reports.removeWhere((x) => x.id == r.id);
    notifyListeners();
  }

  // Appointments -------------------------------------------------------------

  Future<Appointment> saveAppointment(Appointment a) async {
    final id = await _db.saveAppointment(a);
    a.id = id;
    final i = appointments.indexWhere((x) => x.id == id);
    if (i >= 0) {
      appointments[i] = a;
    } else {
      appointments.add(a);
    }
    appointments.sort((x, y) => x.at.compareTo(y.at));
    notifyListeners();
    return a;
  }

  Future<void> deleteAppointment(Appointment a) async {
    if (a.id == null) return;
    await _db.deleteAppointment(a.id!);
    appointments.removeWhere((x) => x.id == a.id);
    notifyListeners();
  }
}
