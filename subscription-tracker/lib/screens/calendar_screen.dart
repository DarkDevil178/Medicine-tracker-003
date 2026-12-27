import 'package:flutter/material.dart';

import '../engine.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'detail_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month = day(today.year, today.month, 1);
  DateTime? _picked;

  void _go(int by) => setState(() {
        _month = addMonths(_month, by);
        _picked = null;
      });

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        final end = addMonths(_month, 1);
        final items = <(Sub, DateTime, double, bool)>[
          for (final e in store.paidBetween(_month, end))
            if (store.byId(e.subId) case final Sub s) (s, e.date, e.amount, true),
          for (final (s, d) in store.upcoming(_month, end)) (s, d, s.amount, false),
        ];
        final byDay = <int, List<Sub>>{};
        for (final (s, d, _, _) in items) {
          (byDay[d.day] ??= []).add(s);
        }
        final shown = _picked == null ? items : items.where((e) => e.$2 == _picked).toList();
        final sum = shown.fold<double>(0, (a, e) => a + e.$3);
        final lead = _month.weekday - 1;
        final days = daysInMonth(_month.year, _month.month);
        final weeks = ((lead + days) / 7).ceil();

        Widget cell(int i) {
          final n = i - lead + 1;
          if (n < 1 || n > days) return const SizedBox(height: 54);
          final d = day(_month.year, _month.month, n);
          final subs = byDay[n] ?? const <Sub>[];
          final on = d == _picked, now = d == today;
          return Semantics(
            button: true,
            selected: on,
            label: '$n ${monthNames[_month.month - 1]}, '
                '${subs.isEmpty ? 'nothing due' : subs.map((s) => s.name).join(', ')}',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _picked = on ? null : d),
              child: Container(
                height: 54,
                margin: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  color: on ? p.ink : null,
                  borderRadius: BorderRadius.circular(12),
                  border: now && !on ? Border.all(color: p.ink, width: 1.5) : null,
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$n',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: subs.isEmpty ? FontWeight.w500 : FontWeight.w800,
                          color: on ? p.page : (subs.isEmpty ? p.mute : p.ink))),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: 8,
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (final s in subs.take(3))
                        Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            decoration: BoxDecoration(
                                color: p.sub(s.color), borderRadius: BorderRadius.circular(2.5))),
                    ]),
                  ),
                ]),
              ),
            ),
          );
        }

        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 8, 10),
              child: Row(children: [
                Expanded(
                  child: Text('${monthNames[_month.month - 1]} ${_month.year}',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ),
                IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => _go(-1),
                    icon: const Icon(Icons.chevron_left_rounded)),
                IconButton(
                    tooltip: 'Next month',
                    onPressed: () => _go(1),
                    icon: const Icon(Icons.chevron_right_rounded)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(children: [
                Row(children: [
                  for (final w in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
                    Expanded(
                        child: Center(
                            child: Text(w,
                                textScaler: TextScaler.noScaling,
                                style: TextStyle(fontSize: 12, color: p.mute)))),
                ]),
                const SizedBox(height: 6),
                for (var w = 0; w < weeks; w++)
                  Row(children: [for (var i = 0; i < 7; i++) Expanded(child: cell(w * 7 + i))]),
              ]),
            ),
            Heading(_picked == null ? 'Whole month' : niceDate(_picked!),
                trailing: Text(store.fmt(sum),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(_picked == null ? 'Nothing is deducted this month.' : 'Nothing is deducted on this day.',
                    style: TextStyle(fontSize: 15, color: p.mute)),
              )
            else
              Rows([
                for (final (s, d, a, done) in shown)
                  SubRow(s,
                      detail: done
                          ? 'Deducted ${niceDate(d)}'
                          : s.trial && d == s.nextDue
                              ? '${niceDate(d)}, free trial ends'
                              : whenText(d),
                      amount: store.fmt(a),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute<void>(builder: (_) => DetailScreen(id: s.id)))),
              ]),
          ]),
        );
      });
}
