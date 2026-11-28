import '../data/models.dart';

/// One dose that should happen at a specific time.
class PlannedDose {
  final Medicine medicine;
  final Profile profile;
  final DateTime at;
  final DoseTime? time;

  PlannedDose({
    required this.medicine,
    required this.profile,
    required this.at,
    this.time,
  });

  String get key =>
      '${medicine.id}-${dateKey(at)}-${at.hour * 60 + at.minute}';

  String get foodLabel {
    if (time == null) return medicine.schedule.prnFood.label;
    return time!.describe();
  }
}

/// Works out which doses fall on which days.
class ScheduleEngine {
  /// Whether [m] has scheduled doses on [day] (ignores the time of day).
  static bool isDoseDay(Medicine m, DateTime day) {
    final d = dateOnly(day);
    final s = m.schedule;
    if (s.frequency == Frequency.asNeeded) return false;
    if (d.isBefore(dateOnly(m.startDate))) return false;
    if (m.endDate != null && d.isAfter(dateOnly(m.endDate!))) return false;
    if (m.isPausedOn(d)) return false;

    switch (s.frequency) {
      case Frequency.onceDaily:
      case Frequency.multipleDaily:
      case Frequency.everyXHours:
        return true;
      case Frequency.specificDays:
        return s.weekdays.contains(d.weekday);
      case Frequency.weekly:
        return s.weekdays.isNotEmpty && s.weekdays.first == d.weekday;
      case Frequency.everyXDays:
        final diff = d.difference(dateOnly(m.startDate)).inDays;
        final every = s.intervalDays < 1 ? 1 : s.intervalDays;
        return diff % every == 0;
      case Frequency.asNeeded:
        return false;
    }
  }

  /// Clock times (minutes from midnight) for one dose day.
  static List<TimeSlot> timesFor(Medicine m, Profile p) {
    final s = m.schedule;
    if (s.frequency == Frequency.everyXHours) {
      if (s.times.isEmpty) return [];
      final first = s.times.first;
      final start = first.minutes;
      final step = (s.intervalHours < 1 ? 1 : s.intervalHours) * 60;
      final out = <TimeSlot>[];
      for (var t = start; t <= s.windowEnd && t < 24 * 60; t += step) {
        out.add(TimeSlot(t, first));
      }
      return out;
    }
    final out = s.times.map((t) => TimeSlot(t.resolve(p.meals), t)).toList();
    out.sort((a, b) => a.minutes.compareTo(b.minutes));
    return out;
  }

  static List<PlannedDose> dosesForDay(
      List<Medicine> meds, Map<int, Profile> profiles, DateTime day) {
    final d = dateOnly(day);
    final out = <PlannedDose>[];
    for (final m in meds) {
      final p = profiles[m.profileId];
      if (p == null) continue;
      if (!isDoseDay(m, d)) continue;
      for (final slot in timesFor(m, p)) {
        out.add(PlannedDose(
          medicine: m,
          profile: p,
          at: d.add(Duration(minutes: slot.minutes)),
          time: slot.time,
        ));
      }
    }
    out.sort((a, b) {
      final c = a.at.compareTo(b.at);
      if (c != 0) return c;
      return a.profile.name.compareTo(b.profile.name);
    });
    return out;
  }
}

class TimeSlot {
  final int minutes;
  final DoseTime time;
  TimeSlot(this.minutes, this.time);
}
