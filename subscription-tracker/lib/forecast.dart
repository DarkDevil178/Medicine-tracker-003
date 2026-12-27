import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'engine.dart';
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
    final who = [
      for (final n in {
        for (final e in [...shown]..sort((a, b) => b.$1.amount.compareTo(a.$1.amount))) e.$1.name
      })
        n,
    ];
    final note = shown.isEmpty
        ? (i == 0 && paidSum > 0 ? '${store.fmt(paidSum)} already deducted' : 'Nothing to pay')
        : i == null
            ? (sums[0] > 0 ? '$count, ${store.fmt(sums[0])} of it this month' : count)
            : who.length <= 2
                ? who.join(' and ')
                : '${who[0]}, ${who[1]} and ${who.length - 2} more';

    // One block per subscription in each month, biggest at the bottom.
    final blocks = [for (var m = 0; m < _months; m++) <_Block>[]];
    void add(int m, Sub? s, double amount, bool done) {
      final at = blocks[m].indexWhere((b) => b.sub?.id == s?.id && b.done == done);
      if (at < 0) {
        blocks[m].add(_Block(s, amount, done));
      } else {
        blocks[m][at] = _Block(s, blocks[m][at].amount + amount, done);
      }
    }

    for (final e in paid) {
      add(0, store.byId(e.subId), e.amount, true);
    }
    for (final (s, d) in due) {
      add(slot(d), s, s.amount, false);
    }
    var tallest = 0.0;
    for (final b in blocks) {
      b.sort((x, y) => x.done != y.done ? (x.done ? -1 : 1) : y.amount.compareTo(x.amount));
      tallest = math.max(tallest, b.fold(0, (a, x) => a + x.amount));
    }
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
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          decoration: BoxDecoration(
            color: const Color(0xFF06161D).withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(rCard),
            border: Border.all(color: Pal.white.withValues(alpha: 0.1)),
          ),
          child: TweenAnimationBuilder<double>(
            // The bars grow once, when Home opens.
            tween: Tween(begin: still(context) ? 1 : 0, end: 1),
            duration: Duration(milliseconds: still(context) ? 0 : 800),
            curve: Curves.easeOutCubic,
            builder: (context, grow, _) =>
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var m = 0; m < _months; m++)
                Expanded(
                  child: Press(
                    label: '${monthNames[starts[m].month - 1]}, ${store.fmt(sums[m])} to pay',
                    selected: i == m,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _pick = i == m ? null : m);
                    },
                    child: AnimatedOpacity(
                      opacity: i == null || i == m ? 1 : 0.55,
                      duration: const Duration(milliseconds: 200),
                      child: _bar(starts[m], sums[m], blocks[m], tallest, grow, i == m),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _bar(DateTime month, double sum, List<_Block> blocks, double tallest, double grow, bool on) {
    const full = 128.0;
    final all = blocks.fold<double>(0, (a, b) => a + b.amount);
    final h = tallest <= 0 || all <= 0 ? 5.0 : math.max(12.0, full * all / tallest);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(store.fmt(sum),
              style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                  fontFeatures: figures,
                  color: Pal.white)),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: math.max(5, h * grow),
          width: double.infinity,
          child: CustomPaint(painter: _BarPainter(blocks)),
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: ShapeDecoration(
              color: on ? Pal.white : Pal.white.withValues(alpha: 0), shape: const StadiumBorder()),
          child: Text(monthShort(month.month),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14.5, fontWeight: FontWeight.w600, color: on ? Pal.ink0 : Pal.white)),
        ),
      ]),
    );
  }
}

class _Block {
  final Sub? sub;
  final double amount;
  final bool done;
  const _Block(this.sub, this.amount, this.done);
}

/// A month's payments stacked from the bottom, each block sized by its amount.
/// Blocks already deducted are faded.
class _BarPainter extends CustomPainter {
  final List<_Block> blocks;
  _BarPainter(this.blocks);

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    if (blocks.isEmpty) {
      canvas.drawRRect(RRect.fromRectAndRadius(all, const Radius.circular(3)),
          Paint()..color = Pal.white.withValues(alpha: 0.22));
      return;
    }
    const gap = 2.5;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(all, Radius.circular(math.min(14, size.height / 2))));
    final total = blocks.fold<double>(0, (a, b) => a + b.amount);
    final room = math.max(0.0, size.height - gap * (blocks.length - 1));
    var y = size.height;
    for (final b in blocks) {
      final h = room * b.amount / total;
      final r = Rect.fromLTWH(0, y - h, size.width, h);
      final c = Pal.sub(b.sub?.color);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(math.min(4, h / 2))),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(c, Pal.white, 0.18)!.withValues(alpha: b.done ? 0.35 : 1),
                c.withValues(alpha: b.done ? 0.35 : 1),
              ],
            ).createShader(r));
      final name = b.sub?.name.trim() ?? '';
      if (h >= 21 && name.isNotEmpty) {
        final t = TextPainter(
          text: TextSpan(
              text: name.characters.first.toUpperCase(),
              style: TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: b.done ? Pal.white : onSeries(c))),
          textDirection: TextDirection.ltr,
        )..layout();
        t.paint(canvas, r.center - Offset(t.width / 2, t.height / 2));
      }
      y -= h + gap;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarPainter o) => true;
}
