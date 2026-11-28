import '../data/app_state.dart';
import '../data/models.dart';
import 'schedule_engine.dart';

enum DayMark { none, upcoming, allTaken, someMissed, allMissed }

class DayStat {
  final DateTime day;
  int scheduled = 0;
  int taken = 0;
  int missedOrSkipped = 0;
  int pending = 0;
  DayStat(this.day);

  double? get adherence => scheduled == 0 ? null : taken / scheduled;
}

class MedicineStat {
  final Medicine medicine;
  int scheduled = 0;
  int taken = 0;
  MedicineStat(this.medicine);
  double get adherence => scheduled == 0 ? 0 : taken / scheduled;
}

class StatsResult {
  final List<DayStat> days;
  final List<MedicineStat> medicines;
  final List<(PlannedDose, DoseLog?)> notTaken;
  final int scheduled;
  final int taken;
  final int onTime;

  StatsResult(this.days, this.medicines, this.notTaken, this.scheduled, this.taken, this.onTime);

  double? get adherence => scheduled == 0 ? null : taken / scheduled;
  double? get onTimeRate => taken == 0 ? null : onTime / taken;
}

class Stats {
  static bool _matches(PlannedDose d, int? profileId) =>
      profileId == null || d.profile.id == profileId;

  /// Mark for one calendar day.
  static DayMark markFor(AppState s, DateTime day, int? profileId) {
    final now = DateTime.now();
    final doses = s.dosesForDay(day).where((d) => _matches(d, profileId)).toList();
    if (doses.isEmpty) return DayMark.none;
    var taken = 0, bad = 0, past = 0;
    for (final d in doses) {
      final log = s.logFor(d);
      if (log?.status == DoseStatus.taken) {
        taken++;
        past++;
      } else if (log != null) {
        bad++;
        past++;
      } else if (d.at.isBefore(now)) {
        past++;
      }
    }
    if (past == 0) return DayMark.upcoming;
    if (taken == doses.length) return DayMark.allTaken;
    final notTakenPast = past - taken;
    if (taken == 0 && notTakenPast == doses.length) return DayMark.allMissed;
    if (notTakenPast > 0 || bad > 0) return DayMark.someMissed;
    return DayMark.upcoming;
  }

  static StatsResult compute(AppState s, int days, int? profileId) {
    final now = DateTime.now();
    final today = dateOnly(now);
    final dayStats = <DayStat>[];
    final medStats = <int, MedicineStat>{};
    final notTaken = <(PlannedDose, DoseLog?)>[];
    var scheduled = 0, taken = 0, onTime = 0;

    for (var i = days - 1; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final ds = DayStat(day);
      for (final d in s.dosesForDay(day)) {
        if (!_matches(d, profileId)) continue;
        if (d.at.isAfter(now)) continue;
        final log = s.logFor(d);
        ds.scheduled++;
        scheduled++;
        final ms = medStats.putIfAbsent(d.medicine.id!, () => MedicineStat(d.medicine));
        ms.scheduled++;
        if (log?.status == DoseStatus.taken) {
          ds.taken++;
          taken++;
          ms.taken++;
          if (log!.actionAt.difference(d.at).inMinutes.abs() <= 30) onTime++;
        } else if (log == null && now.difference(d.at).inMinutes < 16) {
          ds.pending++;
        } else {
          ds.missedOrSkipped++;
          notTaken.add((d, log));
        }
      }
      dayStats.add(ds);
    }
    final meds = medStats.values.toList()
      ..sort((a, b) => a.adherence.compareTo(b.adherence));
    notTaken.sort((a, b) => b.$1.at.compareTo(a.$1.at));
    return StatsResult(dayStats, meds, notTaken, scheduled, taken, onTime);
  }

  /// Days in a row (ending today or yesterday) where every dose was taken.
  static int streak(AppState s, int? profileId) {
    final now = DateTime.now();
    var day = dateOnly(now);
    var count = 0;
    // Today counts only once all of today's doses so far are taken.
    for (var i = 0; i < 400; i++) {
      final doses = s
          .dosesForDay(day)
          .where((d) => _matches(d, profileId) && d.at.isBefore(now))
          .toList();
      if (doses.isEmpty) {
        if (i > 0 && !_hasAnyMedicineOn(s, day, profileId)) {
          day = day.subtract(const Duration(days: 1));
          continue;
        }
        if (i == 0) {
          day = day.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
      final allTaken = doses.every((d) => s.logFor(d)?.status == DoseStatus.taken);
      if (!allTaken) {
        if (i == 0) {
          day = day.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  static bool _hasAnyMedicineOn(AppState s, DateTime day, int? profileId) => s.medicines.any(
      (m) => (profileId == null || m.profileId == profileId) && !day.isBefore(dateOnly(m.startDate)));

  /// Suggestions to move a reminder that is usually taken late.
  static List<Nudge> nudges(AppState s) {
    final now = DateTime.now();
    final out = <Nudge>[];
    for (final m in s.medicines) {
      final p = s.profileById(m.profileId);
      if (p == null || m.schedule.frequency == Frequency.asNeeded) continue;
      if (m.schedule.frequency == Frequency.everyXHours) continue;
      for (final slot in ScheduleEngine.timesFor(m, p)) {
        var lateDays = 0;
        var totalDelay = 0;
        for (var i = 1; i <= 7; i++) {
          final day = dateOnly(now).subtract(Duration(days: i));
          if (!ScheduleEngine.isDoseDay(m, day)) continue;
          final at = day.add(Duration(minutes: slot.minutes));
          final log = s.logFor(PlannedDose(medicine: m, profile: p, at: at));
          if (log?.status != DoseStatus.taken) continue;
          final delay = log!.actionAt.difference(at).inMinutes;
          if (delay > 30 && delay < 240) {
            lateDays++;
            totalDelay += delay;
          }
        }
        if (lateDays >= 5) {
          final avg = totalDelay ~/ lateDays;
          final suggested = (((slot.minutes + avg) / 5).round() * 5) % (24 * 60);
          final key = 'nudge_${m.id}_${slot.minutes}';
          final dismissed = s.setting(key);
          if (dismissed.isNotEmpty) continue;
          out.add(Nudge(m, slot.time, slot.minutes, suggested, key));
        }
      }
    }
    return out;
  }
}

class Nudge {
  final Medicine medicine;
  final DoseTime time;
  final int fromMinutes;
  final int toMinutes;
  final String key;
  Nudge(this.medicine, this.time, this.fromMinutes, this.toMinutes, this.key);
}
