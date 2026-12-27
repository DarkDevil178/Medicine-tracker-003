import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/engine.dart';
import 'package:subscription_tracker/store.dart';

Sub sub(double a, DateTime d, {Cycle c = Cycle.month, int every = 1, String id = 'a', bool trial = false}) =>
    Sub(id: id, name: id, amount: a, nextDue: d, cycle: c, every: every, trial: trial);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t = day(2026, 12, 27);
  setUp(() => clock = () => DateTime(2026, 12, 27, 8));

  test('month ends come back to the 31st', () {
    final s = sub(1, day(2027, 1, 31));
    expect(s.until(day(2027, 6, 1)).map(iso).toList(),
        ['2027-01-31', '2027-02-28', '2027-03-31', '2027-04-30', '2027-05-31']);
    final leap = sub(1, day(2028, 2, 29), c: Cycle.year);
    expect(leap.until(day(2033, 1, 1)).map(iso).toList().last, '2032-02-29');
  });

  test('649 a month for 20 years', () {
    final s = sub(649, day(2027, 1, 5));
    final flat = project([s], t);
    expect(flat.total.last, closeTo(155760, 0.01));
    expect(flat.total[1], closeTo(7788, 0.01));
    final risen = project([s], t, rise: 0.08);
    expect(risen.total.last, closeTo(356394, 1));
    expect(flat.invested.last, inInclusiveRange(630000, 660000));
    expect(flat.yearsToReach(77880)!, closeTo(10, 0.01));
    expect(flat.yearsToReach(1e9), isNull);
  });

  test('due today counts, and other cycles are right', () {
    expect(project([sub(100, t)], t).total.last, closeTo(24000, 0.01));
    expect(project([sub(1000, t, c: Cycle.year)], t).total.last, closeTo(20000, 0.01));
    expect(project([sub(300, t, every: 3)], t).total.last, closeTo(24000, 0.01));
    expect(project([sub(10, t, c: Cycle.week)], t).total.last, closeTo(10440, 10));
    expect(project([sub(1000, day(2027, 6, 1), c: Cycle.year)], t).total[1], 1000);
  });

  test('layers add up to the total, biggest first', () {
    final p = project([sub(100, t), sub(500, t, id: 'b'), sub(50, t, id: 'c')], t, rise: 0.05);
    expect(p.layers.map((l) => l.sub.id), ['b', 'a', 'c']);
    for (var y = 0; y <= 20; y++) {
      expect(p.layers.fold<double>(0, (a, l) => a + l.cum[y]), closeTo(p.total[y], 0.01));
    }
    final many = project([for (var i = 0; i < 12; i++) sub(100.0 + i, t, id: '$i')], t);
    final f = foldLayers(many.layers);
    expect(f.length, 8);
    expect(f.fold<double>(0, (a, l) => a + l.cum.last), closeTo(many.total.last, 0.01));
  });

  test('passed dates go to history, paused ones count as saved', () {
    final a = sub(100, day(2026, 10, 5), trial: true);
    final b = sub(200, day(2026, 11, 27), id: 'b')..status = SubStatus.paused;
    final log = <Entry>[];
    expect(rollForward([a, b], log, t), isTrue);
    expect(log.where((e) => !e.saved).length, 3);
    expect(log.where((e) => e.saved).length, 1); // due today is not past
    expect(iso(a.nextDue), '2027-01-05');
    expect(a.trial, isFalse);
    expect(iso(b.nextDue), '2026-12-27');
    expect(rollForward([a, b], log, t), isFalse);
  });

  test('money in Indian and western style', () {
    expect(money(155760, '₹'), '₹1,55,760');
    expect(money(12345678, '₹'), '₹1,23,45,678');
    expect(money(1234567, r'$'), r'$1,234,567');
    expect(money(99.5, '₹'), '₹99.50');
    expect(money(649, '₹'), '₹649');
    expect(bigMoney(155760, '₹'), '₹1.56 lakh');
    expect(bigMoney(200000, '₹'), '₹2 lakh');
    expect(bigMoney(10000000, '₹'), '₹1 crore');
    expect(bigMoney(99999.9, '₹'), '₹1 lakh');
    expect(bigMoney(1500000, r'$'), r'$1.5 million');
    expect(shortMoney(250000, '₹'), '2.5L');
    expect(shortMoney(100, '₹'), '100');
  });

  test('reminders, widgets and backup', () async {
    final s = Store(null)..subs = [sub(649, day(2026, 12, 29), trial: true)..remind = [0, 1, 7]];
    final r = s.plannedReminders(DateTime(2026, 12, 27, 8));
    expect(r.first['title'], 'a trial ends tomorrow');
    expect(r.length, lessThanOrEqualTo(60));
    expect(r.where((e) => e['trial'] == true).length, 2); // 7 days before has passed
    expect((s.widgetData()['pays'] as List).length, 4);
    final text = s.toJsonText();
    final c = Store(null);
    await c.restore(text);
    expect(c.toJsonText(), text);
    expect(() => c.restore('{"app":"x"}'), throwsFormatException);
    expect(() => c.restore('hello'), throwsFormatException);
    expect(c.subs.length, 1);
  });

  test('comparison picks the biggest thing it covers', () {
    final s = Store(null);
    expect(s.goalText(450000), 'motorbike, 2 times over');
    expect(s.goalText(100), isNull);
  });
}
