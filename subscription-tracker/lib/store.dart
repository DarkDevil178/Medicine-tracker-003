import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'engine.dart';
import 'icons.dart';
import 'native.dart';

class Goal {
  String name;
  double price;
  String icon;
  Goal(this.name, this.price, this.icon);
  Map<String, dynamic> toJson() => {'name': name, 'price': price, 'icon': icon};
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
      j['name'] as String, (j['price'] as num).toDouble(), j['icon'] as String? ?? 'star');
}

const goalIcons = <String, IconData>{
  'movie': Ph.filmSlate,
  'phone': Ph.deviceMobile,
  'trip': Ph.suitcaseRolling,
  'beach': Ph.island,
  'laptop': Ph.laptop,
  'scooter': Ph.moped,
  'bike': Ph.motorcycle,
  'car': Ph.carProfile,
  'home': Ph.house,
  'star': Ph.star,
};

const categoryIcons = <String, IconData>{
  'Entertainment': Ph.filmSlate,
  'Music': Ph.musicNotes,
  'Phone and internet': Ph.wifiHigh,
  'Software': Ph.cloud,
  'Fitness': Ph.barbell,
  'News and learning': Ph.bookOpen,
  'Shopping': Ph.shoppingBag,
  'Home': Ph.house,
  'Insurance': Ph.shieldCheck,
  'Other': Ph.squaresFour,
};

/// Rough starting prices. The user can change every one of them.
List<Goal> defaultGoals(String symbol) => symbol == '₹'
    ? [
        Goal('Weekend trip', 15000, 'trip'),
        Goal('Smartphone', 25000, 'phone'),
        Goal('Beach holiday', 40000, 'beach'),
        Goal('Laptop', 60000, 'laptop'),
        Goal('Scooter', 110000, 'scooter'),
        Goal('Motorbike', 200000, 'bike'),
        Goal('Small car', 700000, 'car'),
        Goal('Home down payment', 2000000, 'home'),
      ]
    : [
        Goal('Weekend trip', 400, 'trip'),
        Goal('Smartphone', 800, 'phone'),
        Goal('Laptop', 1300, 'laptop'),
        Goal('Beach holiday', 2500, 'beach'),
        Goal('Motorbike', 8000, 'bike'),
        Goal('Small car', 24000, 'car'),
        Goal('Home down payment', 60000, 'home'),
      ];

const categories = [
  'Entertainment', 'Music', 'Phone and internet', 'Software', 'Fitness', //
  'News and learning', 'Shopping', 'Home', 'Insurance', 'Other',
];

late Store store;

class Store extends ChangeNotifier {
  final File? file;
  List<Sub> subs = [];
  List<Entry> log = [];
  List<Goal> goals = defaultGoals('₹');
  String symbol = '₹';
  ThemeMode theme = ThemeMode.system;
  String look = 'dusk';
  String name = '';
  bool welcomed = false;
  int remindAt = 9 * 60;
  bool riseOn = false;
  double rise = 8;
  bool investOn = false;
  double invest = 12;

  Store(this.file);

  static Future<Store> open() async {
    final dir = await getApplicationDocumentsDirectory();
    final s = Store(File('${dir.path}/subscriptions.json'));
    await s._load();
    return s;
  }

  Future<void> _load() async {
    final f = file!;
    if (!await f.exists()) return;
    try {
      _read(jsonDecode(await f.readAsString()) as Map<String, dynamic>);
    } catch (_) {
      // Keep the unreadable file rather than overwrite it on the next save.
      await f.copy('${f.path}.broken');
    }
  }

  void _read(Map<String, dynamic> j) {
    // Parse everything first, so a bad file changes nothing.
    List<T> list<T>(String k, T Function(Map<String, dynamic>) f) =>
        [for (final e in (j[k] as List? ?? [])) f(e as Map<String, dynamic>)];
    final newSubs = list('subs', Sub.fromJson);
    final newLog = list('log', Entry.fromJson);
    final newGoals = list('goals', Goal.fromJson);
    final set = j['settings'] as Map<String, dynamic>? ?? {};
    final newTheme = ThemeMode.values.byName(set['theme'] as String? ?? 'system');
    symbol = set['symbol'] as String? ?? '₹';
    theme = newTheme;
    look = set['look'] as String? ?? 'dusk';
    name = set['name'] as String? ?? '';
    welcomed = set['welcomed'] as bool? ?? false;
    remindAt = set['remindAt'] as int? ?? 540;
    riseOn = set['riseOn'] as bool? ?? false;
    rise = (set['rise'] as num? ?? 8).toDouble();
    investOn = set['investOn'] as bool? ?? false;
    invest = (set['invest'] as num? ?? 12).toDouble();
    subs = newSubs;
    log = newLog;
    goals = newGoals.isEmpty ? defaultGoals(symbol) : newGoals;
  }

  String toJsonText() => jsonEncode({
        'app': 'subscription-tracker',
        'version': 1,
        'subs': subs,
        'log': log,
        'goals': goals,
        'settings': {
          'symbol': symbol, 'theme': theme.name, 'look': look, 'name': name, 'welcomed': welcomed, 'remindAt': remindAt, //
          'riseOn': riseOn, 'rise': rise, 'investOn': investOn, 'invest': invest,
        },
      });

  /// Replaces everything with a backup. Throws FormatException if it isn't one.
  Future<void> restore(String text) async {
    final j = jsonDecode(text);
    if (j is! Map<String, dynamic> || j['app'] != 'subscription-tracker') {
      throw const FormatException('Not a Subscription Tracker backup');
    }
    try {
      _read(j);
    } catch (_) {
      throw const FormatException('The backup file is damaged');
    }
    await changed();
  }

  Future<void> _saving = Future.value();

  /// Call after any change: catches up dates, redraws, saves, updates phone.
  Future<void> changed() {
    rollForward(subs, log, today);
    notifyListeners();
    final text = toJsonText();
    return _saving = _saving.then((_) async {
      final f = file;
      if (f != null) {
        try {
          final tmp = File('${f.path}.tmp');
          await tmp.writeAsString(text, flush: true);
          await tmp.rename(f.path);
        } catch (e) {
          debugPrint('Save failed: $e');
        }
      }
      await Native.syncReminders(jsonEncode(plannedReminders(clock())));
      await Native.updateWidgets(jsonEncode(widgetData()));
    });
  }

  // ---- lookups

  Iterable<Sub> get active => subs.where((s) => s.active);
  Sub? byId(String id) {
    for (final s in subs) {
      if (s.id == id) return s;
    }
    return null;
  }

  String fmt(double v) => money(v, symbol);
  String big(double v) => bigMoney(v, symbol);
  double get perMonth => active.fold(0, (t, s) => t + s.perMonth);

  Projection projection({Iterable<Sub>? only}) => project(only ?? active, today,
      rise: riseOn ? rise / 100 : 0, investRate: invest / 100);

  /// Deductions still to come between [from] and [to] (not including [to]).
  List<(Sub, DateTime)> upcoming(DateTime from, DateTime to) {
    final out = <(Sub, DateTime)>[];
    for (final s in active) {
      for (final d in s.until(to)) {
        if (!d.isBefore(from)) out.add((s, d));
      }
    }
    out.sort((a, b) {
      final c = a.$2.compareTo(b.$2);
      return c != 0 ? c : b.$1.amount.compareTo(a.$1.amount);
    });
    return out;
  }

  List<Entry> paidBetween(DateTime from, DateTime to) => log
      .where((e) => !e.saved && !e.date.isBefore(from) && e.date.isBefore(to))
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  /// The colour used by the fewest subscriptions so far.
  int freeColor() {
    final use = List<int>.filled(8, 0);
    for (final s in subs) {
      use[s.color]++;
    }
    var best = 0;
    for (var i = 1; i < 8; i++) {
      if (use[i] < use[best]) best = i;
    }
    return best;
  }

  /// Biggest goal the amount covers, with how many times over.
  (Goal, int)? bestGoal(double total) {
    Goal? best;
    for (final g in goals) {
      if (g.price > 0 && g.price <= total && (best == null || g.price > best.price)) best = g;
    }
    return best == null ? null : (best, total ~/ best.price);
  }

  String? goalText(double total) {
    final g = bestGoal(total);
    if (g == null) return null;
    return g.$2 == 1 ? g.$1.name.toLowerCase() : '${g.$1.name.toLowerCase()}, ${g.$2} times over';
  }

  // ---- actions

  void put(Sub s) {
    final i = subs.indexWhere((x) => x.id == s.id);
    if (i < 0) {
      subs.add(s);
    } else {
      subs[i] = s;
    }
    changed();
  }

  void setStatus(Sub s, SubStatus st) {
    s.status = st;
    s.statusSince = st == SubStatus.active ? null : today;
    changed();
  }

  void remove(Sub s) {
    subs.removeWhere((x) => x.id == s.id);
    log.removeWhere((e) => e.subId == s.id);
    changed();
  }

  void eraseAll() {
    subs = [];
    log = [];
    changed();
  }

  void setSymbol(String v) {
    if (v == symbol) return;
    // Swap the starting prices too, unless the user has edited them.
    final untouched = jsonEncode(goals) == jsonEncode(defaultGoals(symbol));
    symbol = v;
    if (untouched) goals = defaultGoals(v);
    changed();
  }

  // ---- phone side

  /// The next 60 reminders, soonest first.
  List<Map<String, dynamic>> plannedReminders(DateTime now) {
    final start = dayOf(now);
    final all = <(DateTime, Map<String, dynamic>)>[];
    for (final s in active) {
      var first = true;
      for (final d in s.until(start.add(const Duration(days: 400)))) {
        final trialEnd = s.trial && first;
        first = false;
        for (final before in s.remind) {
          final on = d.subtract(Duration(days: before));
          final at = DateTime(on.year, on.month, on.day, remindAt ~/ 60, remindAt % 60);
          if (!at.isAfter(now)) continue;
          final when = before == 0
              ? 'today'
              : before == 1
                  ? 'tomorrow'
                  : 'in $before days';
          all.add((
            at,
            {
              'id': '${s.id}|${iso(d)}|$before'.hashCode & 0x7fffffff,
              'at': at.millisecondsSinceEpoch,
              'trial': trialEnd,
              'title': trialEnd ? '${s.name} trial ends $when' : '${s.name}: ${fmt(s.amount)} $when',
              'body': trialEnd
                  ? 'Cancel before ${niceDate(d)} or ${fmt(s.amount)} will be deducted.'
                  : 'Deducted on ${niceDate(d)}${s.payWith.isEmpty ? '' : ' from ${s.payWith}'}.',
            }
          ));
        }
      }
    }
    all.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final r in all.take(60)) r.$2];
  }

  Map<String, dynamic> widgetData() {
    final p = projection();
    final goal = goalText(p.total.last);
    return {
      'symbol': symbol,
      'mood': look,
      'pays': [
        for (final (s, d) in upcoming(today, today.add(const Duration(days: 100))).take(150))
          {
            'name': s.name, 'day': iso(d), 'amount': s.amount, //
            'text': fmt(s.amount), 'color': s.color, 'trial': s.trial && d == s.nextDue,
          }
      ],
      'total': big(p.total.last),
      'goal': goal == null ? '' : 'Enough for a $goal',
      'year': today.year + 20,
      'layers': [
        for (final l in foldLayers(p.layers))
          {'color': l.sub?.color ?? -1, 'cum': l.cum},
      ],
    };
  }

  // ---- examples

  void loadExamples() {
    final t = today;
    DateTime inDays(int n) => t.add(Duration(days: n));
    var n = 0;
    Sub ex(String name, double amt, int due, String cat, String pay,
            {Cycle c = Cycle.month, int every = 1, bool trial = false}) =>
        Sub(
          id: 'ex${n}_${clock().microsecondsSinceEpoch}', name: name, amount: amt, //
          nextDue: inDays(due), category: cat, payWith: pay, cycle: c, every: every,
          trial: trial, color: n++, remind: trial ? [1, 3] : [1],
        );
    subs = [
      ex('Video streaming', 649, 2, 'Entertainment', 'Credit card'),
      ex('Home broadband', 999, 6, 'Phone and internet', 'UPI'),
      ex('Music family plan', 179, 1, 'Music', 'UPI'),
      ex('Gym', 4500, 12, 'Fitness', 'Debit card', every: 3),
      ex('Cloud storage', 130, 18, 'Software', 'Credit card'),
      ex('Shopping membership', 1499, 75, 'Shopping', 'Credit card', c: Cycle.year),
      ex('Photo editor', 399, 4, 'Software', 'Credit card', trial: true),
    ];
    log = [
      for (final s in subs)
        if (!s.trial && s.cycle == Cycle.month && s.every == 1)
          for (var k = 1; k <= 3; k++) Entry(s.id, addMonths(s.nextDue, -k, s.anchorDay), s.amount, false),
    ];
    changed();
  }
}

/// A chart layer; [sub] is null for the grey "Everything else" layer.
class ChartLayer {
  final Sub? sub;
  final List<double> cum;
  ChartLayer(this.sub, this.cum);
}

/// Keeps the seven biggest layers and adds the rest together.
List<ChartLayer> foldLayers(List<Layer> layers) {
  if (layers.length <= 8) return [for (final l in layers) ChartLayer(l.sub, l.cum)];
  final rest = List<double>.filled(layers.first.cum.length, 0);
  for (final l in layers.skip(7)) {
    for (var i = 0; i < rest.length; i++) {
      rest[i] += l.cum[i];
    }
  }
  return [for (final l in layers.take(7)) ChartLayer(l.sub, l.cum), ChartLayer(null, rest)];
}
