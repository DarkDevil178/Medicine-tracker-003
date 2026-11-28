import 'dart:convert';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import 'schedule_engine.dart';

/// Turns the medicines, logs and appointments into the list of alarms the
/// Android side schedules.
class AlarmPlanner {
  static const horizonDays = 10;

  static List<Map<String, Object?>> build(AppState s) {
    final now = DateTime.now();
    final today = dateOnly(now);
    final out = <Map<String, Object?>>[];
    var code = 1000;

    // 1. Call-style rings for every unmarked dose group.
    for (var d = 0; d <= horizonDays; d++) {
      final day = today.add(Duration(days: d));
      final groups = groupByTime(s, day);
      for (final entry in groups.entries) {
        final at = entry.key;
        final doses = entry.value;
        int attempt;
        DateTime fireAt;
        if (now.isBefore(at)) {
          attempt = 0;
          fireAt = at;
        } else if (now.isBefore(at.add(const Duration(minutes: 10)))) {
          attempt = 1;
          fireAt = at.add(const Duration(minutes: 10));
        } else if (now.isBefore(at.add(const Duration(minutes: 15)))) {
          attempt = 2;
          fireAt = at.add(const Duration(minutes: 15));
        } else {
          continue;
        }
        final base = code;
        code += 4;
        out.add({
          'code': base + attempt,
          'notifId': base,
          'at': fireAt.millisecondsSinceEpoch,
          'type': 'ring',
          'attempt': attempt,
          'title': ringTitle(doses),
          'body': ringBody(doses),
          'payload': jsonEncode({'at': at.millisecondsSinceEpoch, 'notifId': base}),
          'sound': doses.first.profile.ringtone,
          'critical': doses.any((x) => x.medicine.critical),
        });
      }
    }

    // 2. Normal notifications.
    var info = 500000;
    void addInfo(DateTime at, String title, String body, [String payload = '{}']) {
      if (!at.isAfter(now)) return;
      out.add({
        'code': info,
        'notifId': info,
        'at': at.millisecondsSinceEpoch,
        'type': 'info',
        'attempt': 0,
        'title': title,
        'body': body,
        'payload': payload,
      });
      info++;
    }

    // Nightly missed-dose summary (today and tomorrow).
    if (s.summaryEnabled) {
      for (var d = 0; d <= 1; d++) {
        final day = today.add(Duration(days: d));
        final at = day.add(Duration(minutes: s.summaryMinutes));
        final missed = s
            .dosesForDay(day)
            .where((x) => x.at.isBefore(at) && s.logFor(x)?.status != DoseStatus.taken)
            .toList();
        if (missed.isEmpty) {
          if (!s.summaryQuietIfNone) {
            addInfo(at, t('All doses taken today'), t('Well done. Nothing was missed today.'));
          }
        } else {
          final lines = missed
              .map((x) =>
                  '${x.profile.name}: ${x.medicine.name} (${formatMinutes(x.at.hour * 60 + x.at.minute)})')
              .join('\n');
          addInfo(at, tf('Not taken today: {n} doses', {'n': missed.length}), lines,
              jsonEncode({'open': 'today'}));
        }
      }
    }

    // Refill alerts at 10:00, starting the day stock reaches the threshold.
    for (final m in s.medicines) {
      if (m.isCompleted(now)) continue;
      final left = m.daysLeft();
      if (left == null) continue;
      final startIn = (left - m.refillDays).clamp(0, 365);
      for (var k = 0; k < 3; k++) {
        final at = today.add(Duration(days: startIn + k, hours: 10));
        final p = s.profileById(m.profileId);
        addInfo(
          at,
          tf('Refill soon: {name}', {'name': m.name}),
          tf('{who} has about {days} days left. Tap Add stock after buying.',
              {'who': p?.name ?? '', 'days': (left - (startIn + k)).clamp(0, 999)}),
        );
      }
    }

    // Expiry alerts 30 and 7 days before, at 10:00.
    for (final m in s.medicines) {
      if (m.expiry == null || m.isCompleted(now)) continue;
      for (final before in [30, 7]) {
        final at = m.expiry!.subtract(Duration(days: before)).add(const Duration(hours: 10));
        addInfo(at, tf('{name} expires soon', {'name': m.name}),
            tf('Expires on {date}. Buy a fresh pack.', {'date': formatDate(m.expiry!)}));
      }
    }

    // Appointment reminders.
    for (final a in s.appointments) {
      final p = s.profileById(a.profileId);
      final when = '${formatDate(a.at)} ${formatMinutes(a.at.hour * 60 + a.at.minute)}';
      final who = [a.doctor, if (a.place.isNotEmpty) a.place].join(', ');
      if (a.remindDayBefore) {
        final dayBefore = dateOnly(a.at)
            .subtract(const Duration(days: 1))
            .add(const Duration(hours: 19));
        addInfo(dayBefore, tf('Tomorrow: {who}\'s doctor visit', {'who': p?.name ?? ''}),
            '$who · $when');
      }
      if (a.remindTwoHours) {
        addInfo(a.at.subtract(const Duration(hours: 2)),
            tf('In 2 hours: {who}\'s doctor visit', {'who': p?.name ?? ''}), '$who · $when');
      }
    }

    // Monthly backup reminder.
    if (s.setting('backupReminder') != '0' && s.medicines.isNotEmpty) {
      final last = int.tryParse(s.setting('lastBackup')) ??
          int.tryParse(s.setting('trackSince')) ??
          now.millisecondsSinceEpoch;
      var at = dateOnly(DateTime.fromMillisecondsSinceEpoch(last))
          .add(const Duration(days: 30, hours: 11));
      if (!at.isAfter(now)) at = today.add(const Duration(days: 1, hours: 11));
      addInfo(at, t('Time for a backup'),
          t('Make a backup file in Settings > Backup so your data is safe.'));
    }

    // Reminder to open the app before the planned alarms run out.
    if (s.medicines.isNotEmpty) {
      addInfo(
        today.add(const Duration(days: horizonDays - 1, hours: 10)),
        t('Open Medicine Tracker'),
        t('Open the app once so your reminders keep running.'),
      );
    }

    return out;
  }

  /// Unmarked doses on [day], grouped by their exact time.
  static Map<DateTime, List<PlannedDose>> groupByTime(AppState s, DateTime day) {
    final groups = <DateTime, List<PlannedDose>>{};
    for (final d in s.dosesForDay(day)) {
      if (s.logFor(d) != null) continue;
      groups.putIfAbsent(d.at, () => []).add(d);
    }
    return groups;
  }

  static String ringTitle(List<PlannedDose> doses) {
    final names = <String>[];
    for (final d in doses) {
      if (!names.contains(d.profile.name)) names.add(d.profile.name);
    }
    final who = names.length <= 1
        ? (names.isEmpty ? '' : names.first)
        : '${names.sublist(0, names.length - 1).join(', ')} & ${names.last}';
    return tf('Time for {name}\'s medicines', {'name': who});
  }

  static String ringBody(List<PlannedDose> doses) {
    return doses.map((d) {
      final m = d.medicine;
      return [
        m.displayName,
        m.doseText,
        if (m.purpose.isNotEmpty) m.purpose,
        d.foodLabel,
      ].join(' · ');
    }).join('\n');
  }

  /// Text for the home-screen widget: the next unmarked dose group.
  static (String, String) widgetText(AppState s) {
    final now = DateTime.now();
    for (var d = 0; d <= 2; d++) {
      final day = dateOnly(now).add(Duration(days: d));
      final groups = groupByTime(s, day);
      final times = groups.keys.where((at) => at.isAfter(now.subtract(const Duration(minutes: 15)))).toList()
        ..sort();
      if (times.isEmpty) continue;
      final at = times.first;
      final doses = groups[at]!;
      final dayLabel = d == 0 ? '' : (d == 1 ? '${t('Tomorrow')} · ' : '${formatDateShort(day)} · ');
      final names = doses.map((x) => x.profile.name).toSet().join(', ');
      return (
        '$dayLabel${formatMinutes(at.hour * 60 + at.minute)} · $names',
        doses.map((x) => x.medicine.displayName).join(', '),
      );
    }
    return (t('All done'), t('No upcoming doses'));
  }
}
