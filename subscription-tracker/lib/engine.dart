// Dates, money formatting and the 20-year projection. No Flutter imports, so
// everything here can be unit tested.
import 'dart:math' as math;

// ---------------------------------------------------------------- dates

/// Replaceable clock, so tests can fix "today".
DateTime Function() clock = DateTime.now;

/// A calendar day, stored in UTC so that adding days never hits a time change.
DateTime day(int y, int m, int d) => DateTime.utc(y, m, d);
DateTime dayOf(DateTime t) => DateTime.utc(t.year, t.month, t.day);
DateTime get today => dayOf(clock());

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];
String monthShort(int m) => monthNames[m - 1].substring(0, 3);

String iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime fromIso(String s) {
  final p = s.split('-').map(int.parse).toList();
  return day(p[0], p[1], p[2]);
}

int daysInMonth(int y, int m) => DateTime.utc(y, m + 1, 0).day;

/// Adds months and lands on [anchorDay], or the month's last day if shorter.
DateTime addMonths(DateTime d, int months, [int? anchorDay]) {
  final i = d.year * 12 + d.month - 1 + months;
  final y = i ~/ 12, m = i % 12 + 1;
  return day(y, m, math.min(anchorDay ?? d.day, daysInMonth(y, m)));
}

String niceDate(DateTime d) {
  final base = '${d.day} ${monthShort(d.month)}';
  // The year is only worth showing when it could be misread.
  final near = d.difference(today).inDays.abs() < 300;
  return near || d.year == today.year ? base : '$base ${d.year}';
}

/// "Today", "Tomorrow", "In 5 days", or a date.
String whenText(DateTime d) {
  final n = d.difference(today).inDays;
  if (n == 0) return 'Today';
  if (n == 1) return 'Tomorrow';
  if (n > 1 && n <= 7) return 'In $n days';
  return niceDate(d);
}

// ---------------------------------------------------------------- models

enum Cycle { day, week, month, year }

enum SubStatus { active, paused, cancelled }

class Sub {
  String id;
  String name;
  double amount;
  Cycle cycle;
  int every;
  DateTime nextDue;

  /// Day of the month it should fall on, so 31 Jan -> 28 Feb -> 31 Mar.
  int anchorDay;
  String category;
  String payWith;
  int color;
  SubStatus status;
  DateTime? statusSince;
  bool trial;
  List<int> remind;

  Sub({
    required this.id,
    required this.name,
    required this.amount,
    this.cycle = Cycle.month,
    this.every = 1,
    required this.nextDue,
    int? anchorDay,
    this.category = 'Other',
    this.payWith = '',
    this.color = 0,
    this.status = SubStatus.active,
    this.statusSince,
    this.trial = false,
    List<int>? remind,
  })  : anchorDay = anchorDay ?? nextDue.day,
        remind = remind ?? [1];

  bool get active => status == SubStatus.active;

  DateTime after(DateTime d) {
    switch (cycle) {
      case Cycle.day:
        return d.add(Duration(days: every));
      case Cycle.week:
        return d.add(Duration(days: 7 * every));
      case Cycle.month:
        return addMonths(d, every, anchorDay);
      case Cycle.year:
        return addMonths(d, 12 * every, anchorDay);
    }
  }

  /// Deductions from [nextDue] up to but not including [end].
  Iterable<DateTime> until(DateTime end) sync* {
    var d = nextDue;
    while (d.isBefore(end)) {
      yield d;
      d = after(d);
    }
  }

  double get perYear {
    switch (cycle) {
      case Cycle.day:
        return amount * 365.25 / every;
      case Cycle.week:
        return amount * 365.25 / 7 / every;
      case Cycle.month:
        return amount * 12 / every;
      case Cycle.year:
        return amount / every;
    }
  }

  double get perMonth => perYear / 12;

  String get cycleText {
    if (cycle == Cycle.month && every == 3) return 'every 3 months';
    if (cycle == Cycle.month && every == 6) return 'every 6 months';
    if (every == 1) {
      return const ['a day', 'a week', 'a month', 'a year'][cycle.index];
    }
    return 'every $every ${const ['days', 'weeks', 'months', 'years'][cycle.index]}';
  }

  String get rhythm => every == 1
      ? const ['daily', 'weekly', 'monthly', 'yearly'][cycle.index]
      : cycleText;

  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'amount': amount, 'cycle': cycle.name, //
        'every': every, 'nextDue': iso(nextDue), 'anchorDay': anchorDay,
        'category': category, 'payWith': payWith, 'color': color,
        'status': status.name,
        'statusSince': statusSince == null ? null : iso(statusSince!),
        'trial': trial, 'remind': remind,
      };

  factory Sub.fromJson(Map<String, dynamic> j) => Sub(
        id: j['id'] as String,
        name: j['name'] as String,
        amount: (j['amount'] as num).toDouble(),
        cycle: Cycle.values.byName(j['cycle'] as String),
        every: math.max(1, j['every'] as int),
        nextDue: fromIso(j['nextDue'] as String),
        anchorDay: j['anchorDay'] as int?,
        category: j['category'] as String? ?? 'Other',
        payWith: j['payWith'] as String? ?? '',
        color: (j['color'] as int? ?? 0) % 8,
        status: SubStatus.values.byName(j['status'] as String? ?? 'active'),
        statusSince: j['statusSince'] == null ? null : fromIso(j['statusSince'] as String),
        trial: j['trial'] as bool? ?? false,
        remind: [...?(j['remind'] as List?)?.cast<int>()],
      );
}

/// A deduction whose date has passed. [saved] ones were skipped because the
/// subscription was paused or cancelled at the time.
class Entry {
  final String subId;
  final DateTime date;
  final double amount;
  final bool saved;
  Entry(this.subId, this.date, this.amount, this.saved);

  Map<String, dynamic> toJson() =>
      {'sub': subId, 'date': iso(date), 'amount': amount, 'saved': saved};
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(j['sub'] as String,
      fromIso(j['date'] as String), (j['amount'] as num).toDouble(), j['saved'] as bool? ?? false);
}

/// Moves every due date that has passed into the log. Returns true on change.
bool rollForward(List<Sub> subs, List<Entry> log, DateTime now) {
  var changed = false;
  for (final s in subs) {
    while (s.nextDue.isBefore(now)) {
      log.add(Entry(s.id, s.nextDue, s.amount, !s.active));
      s.nextDue = s.after(s.nextDue);
      if (s.active) s.trial = false;
      changed = true;
    }
  }
  return changed;
}

// ---------------------------------------------------------------- projection

class Layer {
  final Sub sub;

  /// Running total at the end of year 0, 1, ... n.
  final List<double> cum;
  Layer(this.sub, this.cum);
}

class Projection {
  final DateTime start;
  final int years;
  final List<Layer> layers; // biggest first
  final List<double> total;
  final List<double> invested;
  Projection(this.start, this.years, this.layers, this.total, this.invested);

  double at(double year) => lerpAt(total, year);

  /// Years until the running total reaches [price], or null if it never does.
  double? yearsToReach(double price) {
    for (var y = 1; y <= years; y++) {
      if (total[y] >= price) {
        final step = total[y] - total[y - 1];
        return step <= 0 ? y.toDouble() : y - 1 + (price - total[y - 1]) / step;
      }
    }
    return null;
  }
}

double lerpAt(List<double> v, double x) {
  final c = x.clamp(0, v.length - 1).toDouble();
  final i = c.floor();
  if (i >= v.length - 1) return v.last;
  return v[i] + (v[i + 1] - v[i]) * (c - i);
}

/// Adds up every real deduction date over the next [years] years.
/// [rise] is the yearly price increase (0.08 = 8%), applied from year 2.
/// [investRate] is the yearly return if the same payments were invested,
/// compounded monthly.
Projection project(Iterable<Sub> subs, DateTime start,
    {double rise = 0, double investRate = 0.12, int years = 20}) {
  final bounds = [for (var y = 0; y <= years; y++) addMonths(start, 12 * y, start.day)];
  final paidIn = List<double>.filled(years, 0);
  final growing = List<double>.filled(years, 0);
  final layers = <Layer>[];
  for (final s in subs) {
    final cum = List<double>.filled(years + 1, 0);
    var y = 0;
    for (final d in s.until(bounds[years])) {
      while (!d.isBefore(bounds[y + 1])) {
        y++;
      }
      final pay = s.amount * math.pow(1 + rise, y);
      cum[y + 1] += pay;
      paidIn[y] += pay;
      final months = bounds[y + 1].difference(d).inDays / 30.4375;
      growing[y] += pay * math.pow(1 + investRate / 12, months);
    }
    for (var i = 1; i <= years; i++) {
      cum[i] += cum[i - 1];
    }
    layers.add(Layer(s, cum));
  }
  layers.sort((a, b) => b.cum.last.compareTo(a.cum.last));
  final total = List<double>.filled(years + 1, 0);
  final invested = List<double>.filled(years + 1, 0);
  for (var i = 1; i <= years; i++) {
    total[i] = total[i - 1] + paidIn[i - 1];
    invested[i] = invested[i - 1] * math.pow(1 + investRate / 12, 12) + growing[i - 1];
  }
  return Projection(start, years, layers, total, invested);
}

String spanText(double years) {
  final m = math.max(1, (years * 12).ceil());
  if (m < 12) return m == 1 ? '1 month' : '$m months';
  final y = m ~/ 12, r = m % 12;
  final ys = y == 1 ? '1 year' : '$y years';
  return r == 0 ? ys : '$ys $r mo';
}

// ---------------------------------------------------------------- money

String groupDigits(int n, bool indian) {
  final s = n.toString();
  if (s.length <= 3) return s;
  final out = StringBuffer();
  var head = s.substring(0, s.length - 3);
  final step = indian ? 2 : 3;
  final parts = <String>[];
  while (head.length > step) {
    parts.insert(0, head.substring(head.length - step));
    head = head.substring(0, head.length - step);
  }
  parts.insert(0, head);
  out.write(parts.join(','));
  out.write(',${s.substring(s.length - 3)}');
  return out.toString();
}

/// Exact amount: ₹1,55,760 or ₹99.50.
String money(double v, String symbol) {
  final cents = (v * 100).round();
  final whole = cents ~/ 100, frac = cents % 100;
  final g = groupDigits(whole, symbol == '₹');
  return frac == 0 || whole >= 10000
      ? '$symbol$g'
      : '$symbol$g.${frac.toString().padLeft(2, '0')}';
}

String _trim(double v, int digits) {
  final s = v.toStringAsFixed(digits);
  return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
}

/// Big amounts in words: ₹1.56 lakh, $1.2 million.
String bigMoney(double v, String symbol) {
  if (symbol == '₹') {
    if (v >= 9999500) return '$symbol${_trim(v / 1e7, 2)} crore';
    if (v >= 99999.5) return '$symbol${_trim(v / 1e5, 2)} lakh';
  } else if (v >= 999500) {
    return '$symbol${_trim(v / 1e6, 2)} million';
  }
  return money(v.roundToDouble(), symbol);
}

/// Axis labels: 1.5L, 2Cr, 50K.
String shortMoney(double v, String symbol) {
  if (v == 0) return '0';
  if (symbol == '₹') {
    if (v >= 1e7) return '${_trim(v / 1e7, 2)}Cr';
    if (v >= 1e5) return '${_trim(v / 1e5, 2)}L';
  } else if (v >= 1e6) {
    return '${_trim(v / 1e6, 2)}M';
  }
  if (v >= 1e3) return '${_trim(v / 1e3, 1)}K';
  return _trim(v, 0);
}

/// A round gridline step giving about [lines] lines up to [max].
double niceStep(double max, [int lines = 4]) {
  if (max <= 0) return 1;
  final raw = max / lines;
  final p = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  for (final k in [1.0, 2.0, 2.5, 5.0, 10.0]) {
    if (raw <= p * k) return p * k;
  }
  return p * 10;
}
