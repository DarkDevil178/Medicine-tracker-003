import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine.dart';
import '../icons.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'detail_screen.dart';

typedef _Item = ({Sub sub, DateTime date, double amount, bool done});

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = day(today.year, today.month, 1);
  DateTime? _picked;

  void _go(int by) {
    HapticFeedback.selectionClick();
    setState(() {
      _month = addMonths(_month, by);
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        final end = addMonths(_month, 1);
        final items = <_Item>[
          for (final e in store.paidBetween(_month, end))
            if (store.byId(e.subId) case final Sub s)
              (sub: s, date: e.date, amount: e.amount, done: true),
          for (final (s, d) in store.upcoming(_month, end))
            (sub: s, date: d, amount: s.amount, done: false),
        ];
        final byDay = <int, List<_Item>>{};
        for (final i in items) {
          (byDay[i.date.day] ??= []).add(i);
        }
        final shown = _picked == null ? items : byDay[_picked!.day] ?? const <_Item>[];
        final groups = <DateTime, List<_Item>>{};
        for (final i in shown) {
          (groups[i.date] ??= []).add(i);
        }
        final sum = shown.fold<double>(0, (a, e) => a + e.amount);
        final lead = _month.weekday - 1;
        final count = daysInMonth(_month.year, _month.month);
        final weeks = ((lead + count) / 7).ceil();
        final thisMonth = _month == day(today.year, today.month, 1);

        return PlainPage(
          title: '${monthNames[_month.month - 1]}${_month.year == today.year ? '' : ' ${_month.year}'}',
          trailing: Row(children: [
            if (!thisMonth) TextButton(
                onPressed: () => setState(() {
                      _month = day(today.year, today.month, 1);
                      _picked = null;
                    }),
                child: const Text('Today')),
            RoundBtn(Ph.caretLeft, 'Previous month', () => _go(-1)),
            const SizedBox(width: 8),
            RoundBtn(Ph.caretRight, 'Next month', () => _go(1)),
          ]),
          children: [
            GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v.abs() > 200) _go(v < 0 ? 1 : -1);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(children: [
                  Row(children: [
                    for (final w in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
                      Expanded(
                        child: Center(
                          child: Text(w,
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(fontSize: 13, color: p.mute)),
                        ),
                      ),
                  ]),
                  const SizedBox(height: 8),
                  for (var w = 0; w < weeks; w++)
                    Row(children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(child: _cell(p, w * 7 + i - lead + 1, count, byDay)),
                    ]),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: Text(_picked == null ? 'Total this month' : niceDate(_picked!),
                      style: TextStyle(fontSize: 16, color: p.mute)),
                ),
                const SizedBox(width: 12),
                Flexible(child: Figure(store.fmt(sum), size: 32)),
              ]),
            ),
            if (shown.isEmpty)
              EmptyNote(Ph.piggyBank,
                  _picked == null ? 'Nothing is deducted this month.' : 'Nothing is deducted on this day.'),
            for (final g in groups.entries)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 54,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(children: [
                        Text('${g.key.day}',
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                                fontSize: 25,
                                height: 1.05,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -1,
                                fontFeatures: figures,
                                color: g.key == today ? p.accentInk : p.ink)),
                        Text(const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][g.key.weekday - 1],
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(fontSize: 13, color: p.mute)),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Block([
                      for (final i in g.value)
                        PayRow(i.sub,
                            detail: i.done
                                ? 'Deducted'
                                : i.sub.trial && i.date == i.sub.nextDue
                                    ? 'Free trial ends'
                                    : i.sub.payWith.isEmpty
                                        ? i.sub.category
                                        : i.sub.payWith,
                            detailColor: !i.done && i.sub.trial && i.date == i.sub.nextDue ? p.warnInk : null,
                            amount: store.fmt(i.amount),
                            onTap: () => Navigator.push(context, to<void>(DetailScreen(id: i.sub.id)))),
                    ], margin: EdgeInsets.zero),
                  ),
                ]),
              ),
          ],
        );
      });

  Widget _cell(Pal p, int n, int count, Map<int, List<_Item>> byDay) {
    if (n < 1 || n > count) return const SizedBox(height: 56);
    final d = day(_month.year, _month.month, n);
    final items = byDay[n] ?? const <_Item>[];
    final on = d == _picked, now = d == today;
    return Press(
      label: '$n ${monthNames[_month.month - 1]}, '
          '${items.isEmpty ? 'nothing due' : items.map((i) => i.sub.name).join(', ')}',
      selected: on,
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _picked = on ? null : d);
      },
      child: SizedBox(
        height: 56,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: on ? p.ink : (now ? p.accentSoft : p.ink.withValues(alpha: 0))),
            child: CustomPaint(
              painter: _Ring([for (final i in items) (i.sub.color, i.amount, i.done)]),
              child: Center(
                child: Text('$n',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: items.isEmpty && !now ? FontWeight.w400 : FontWeight.w600,
                        fontFeatures: figures,
                        color: on
                            ? p.page
                            : now
                                ? p.accentInk
                                : (items.isEmpty ? p.mute : p.ink))),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A day's payments as a ring, one arc each, sized by amount.
class _Ring extends CustomPainter {
  final List<(int, double, bool)> parts;
  _Ring(this.parts);
  @override
  void paint(Canvas canvas, Size size) {
    if (parts.isEmpty) return;
    final total = parts.fold<double>(0, (a, e) => a + e.$2);
    final r = (Offset.zero & size).deflate(2);
    final gap = parts.length == 1 ? 0.0 : 0.22;
    var a = -math.pi / 2;
    for (final (c, amt, done) in parts) {
      final sweep = math.max(0.35, math.pi * 2 * amt / total) - gap;
      canvas.drawArc(
          r,
          a + gap / 2,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeCap = parts.length == 1 ? StrokeCap.butt : StrokeCap.round
            ..color = Pal.sub(c).withValues(alpha: done ? 0.4 : 1));
      a += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(_Ring o) => true;
}
