import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'engine.dart';
import 'graph.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';

/// Home's headline: what is still to pay this month and over the next three.
/// Tap a month to look at it alone; tap it again for all of them.
class Forecast extends StatefulWidget {
  const Forecast({super.key});
  @override
  State<Forecast> createState() => _ForecastState();
}

class _ForecastState extends State<Forecast> {
  static const _months = 4; // this month and the next three
  int? _pick;

  @override
  Widget build(BuildContext context) {
    final t = today;
    final first = day(t.year, t.month, 1);
    final starts = [for (var i = 0; i <= _months; i++) addMonths(first, i)];
    final due = store.upcoming(t, starts.last);
    final paid = store.paidBetween(first, starts[1]);
    int slot(DateTime d) => (d.year - t.year) * 12 + d.month - t.month;
    final sums = List<double>.filled(_months, 0);
    for (final (s, d) in due) {
      sums[slot(d)] += s.amount;
    }
    final paidSum = paid.fold<double>(0, (a, e) => a + e.amount);
    final i = _pick;
    final shown = i == null ? due : due.where((e) => slot(e.$2) == i).toList();
    final total = i == null ? sums.fold<double>(0, (a, b) => a + b) : sums[i];
    final month = i == null ? '' : monthNames[starts[i].month - 1];
    final end = starts.last.subtract(const Duration(days: 1));
    final heading = i == null
        ? 'To pay by ${end.day} ${monthNames[end.month - 1]}'
        : i == 0
            ? 'Left to pay in $month'
            : 'To pay in $month';
    final count = shown.length == 1 ? '1 payment' : '${shown.length} payments';
    final note = i == 0 && paidSum > 0
        ? '${store.fmt(paidSum)} of ${store.fmt(paidSum + sums[0])} already deducted'
        : i == null && sums[0] > 0
            ? '$count, ${store.fmt(sums[0])} of it this month'
            : shown.isEmpty
                ? 'Nothing to pay'
                : count;
    final soft = Pal.white.withValues(alpha: 0.88);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(heading, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: soft)),
      const SizedBox(height: 4),
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Rolling(total, store.fmt, size: 72, color: Pal.white),
      ),
      const SizedBox(height: 6),
      Text(note, style: TextStyle(fontSize: 15, color: soft)),
      const SizedBox(height: 24),
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
          decoration: BoxDecoration(
            color: const Color(0xFF06161D).withValues(alpha: 0.46),
            borderRadius: BorderRadius.circular(rCard),
            border: Border.all(color: Pal.white.withValues(alpha: 0.12)),
          ),
          child: Column(children: [
            ExcludeSemantics(
              child: AnimatedSwitcher(
                duration: Duration(milliseconds: still(context) ? 0 : 260),
                child: SizedBox(
                  key: ValueKey(i),
                  height: 88,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: i == null
                        ? _FourMonths(
                            [
                              for (final e in paid)
                                (0, e.date.day, e.amount, store.byId(e.subId)?.color ?? -1, true),
                              for (final (s, d) in due) (slot(d), d.day, s.amount, s.color, false),
                            ],
                            [for (var m = 0; m < _months; m++) daysInMonth(starts[m].year, starts[m].month)],
                            t.day,
                          )
                        : MonthLine([
                            if (i == 0)
                              for (final e in paid)
                                (e.date.day, e.amount, store.byId(e.subId)?.color ?? -1, true),
                            for (final (s, d) in shown) (d.day, s.amount, s.color, false),
                          ], daysInMonth(starts[i].year, starts[i].month), i == 0 ? t.day : 0),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(children: [
              for (var m = 0; m < _months; m++)
                Expanded(
                  child: Press(
                    label: '${monthNames[starts[m].month - 1]}, ${store.fmt(sums[m])} to pay',
                    selected: i == m,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _pick = i == m ? null : m);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      decoration: BoxDecoration(
                          color: i == m ? Pal.white : Pal.white.withValues(alpha: 0),
                          borderRadius: BorderRadius.circular(18)),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(monthShort(starts[m].month),
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: i == m ? Pal.ink0 : soft)),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(store.fmt(sums[m]),
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.4,
                                  fontFeatures: figures,
                                  color: i == m ? Pal.ink0 : Pal.white)),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    ]);
  }
}

/// Four months side by side, one bubble per payment, each month sitting above
/// its own total.
class _FourMonths extends CustomPainter {
  final List<(int slot, int day, double amount, int color, bool done)> pays;
  final List<int> days;
  final int now;
  _FourMonths(this.pays, this.days, this.now);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / days.length;
    const pad = 11.0;
    final y = size.height - 22;
    double x(int m, int d) => w * m + pad + (w - pad * 2) * (d - 1) / (days[m] - 1);
    final today = x(0, now);
    for (var m = 0; m < days.length; m++) {
      Paint line(double a) => Paint()
        ..color = Pal.white.withValues(alpha: a)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      if (m == 0) {
        canvas.drawLine(Offset(x(0, 1), y), Offset(today, y), line(0.16));
        canvas.drawLine(Offset(today, y), Offset(x(0, days[0]), y), line(0.42));
      } else {
        canvas.drawLine(Offset(x(m, 1), y), Offset(x(m, days[m]), y), line(0.42));
      }
    }
    canvas.drawLine(Offset(today, 8), Offset(today, y + 8),
        Paint()
          ..color = Pal.white
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
    final biggest = pays.fold<double>(0, (a, p) => math.max(a, p.$3));
    // Neighbours may overlap a little; one that would be mostly hidden sits above.
    final placed = <(Offset, double)>[];
    for (final (m, d, amt, c, done) in pays) {
      final r = 5 + 7 * math.sqrt(biggest <= 0 ? 0 : amt / biggest);
      var o = Offset(x(m, d), y);
      for (var tries = 0; tries < 6; tries++) {
        final hit = placed.where((q) => (q.$1 - o).distance < (q.$2 + r) * 0.62).toList();
        if (hit.isEmpty || o.dy - r < 8) break;
        final q = hit.first;
        final dx = q.$1.dx - o.dx, reach = (q.$2 + r) * 0.95;
        o = Offset(o.dx, q.$1.dy - math.sqrt(math.max(0, reach * reach - dx * dx)));
      }
      placed.add((o, r));
      canvas.drawCircle(o, r + 1.5, Paint()..color = const Color(0xFF14282E).withValues(alpha: 0.6));
      canvas.drawCircle(o, r, Paint()..color = Pal.sub(c).withValues(alpha: done ? 0.4 : 1));
    }
  }

  @override
  bool shouldRepaint(_FourMonths o) => true;
}
