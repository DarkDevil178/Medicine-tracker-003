import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'engine.dart';
import 'store.dart';
import 'theme.dart';

/// The stacked 20-year graph, made to sit on the gradient. Gaps between the
/// layers are cut out, so the sky shows through.
class StackPainter extends CustomPainter {
  final List<ChartLayer> layers;
  final String symbol;
  final int startYear;
  final double max; // fixed top of the scale, so hiding a layer is a visible drop
  final double? cursor;
  final List<double>? ghost, invested;
  final (String, double)? goal;
  final bool axes;
  const StackPainter({
    required this.layers,
    required this.symbol,
    required this.startYear,
    required this.max,
    this.cursor,
    this.ghost,
    this.invested,
    this.goal,
    this.axes = true,
  });

  static const pad = 24.0, foot = 30.0;

  TextPainter _t(String s, Color c, [FontWeight w = FontWeight.w500]) => TextPainter(
        text: TextSpan(
            text: s, style: TextStyle(fontFamily: 'Geist', fontSize: 12.5, color: c, fontWeight: w)),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (layers.isEmpty) return;
    final n = layers.first.cum.length - 1;
    final h = size.height - (axes ? foot : 0);
    double x(num v) => size.width * v / n;
    double y(double v) => h - (max <= 0 ? 0 : v / max * (h - 12));
    Path line(List<double> v) {
      final p = Path()..moveTo(x(0), y(v[0]));
      for (var i = 1; i <= n; i++) {
        p.lineTo(x(i), y(v[i]));
      }
      return p;
    }

    final step = niceStep(max, 4);
    final soft = Pal.white.withValues(alpha: 0.92);
    if (axes) {
      for (var v = step; v <= max; v += step) {
        canvas.drawLine(Offset(0, y(v)), Offset(size.width, y(v)),
            Paint()..color = Pal.white.withValues(alpha: 0.12));
        final t = _t('$symbol${shortMoney(v, symbol)}', soft);
        t.paint(canvas, Offset(pad, y(v) - t.height - 3));
      }
    }

    canvas.saveLayer(Rect.fromLTWH(0, -4, size.width, h + 4), Paint());
    var base = List<double>.filled(n + 1, 0);
    final cut = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final l in layers) {
      final top = [for (var i = 0; i <= n; i++) base[i] + l.cum[i]];
      if (l.cum.last > 0.01) {
        final path = line(top);
        for (var i = n; i >= 0; i--) {
          path.lineTo(x(i), y(base[i]));
        }
        path.close();
        canvas.drawPath(path, Paint()..color = Pal.sub(l.sub?.color));
        canvas.drawPath(line(top), cut);
      }
      base = top;
    }
    final cur = cursor;
    if (cur != null) {
      // Years after the marker fade back.
      canvas.drawRect(
          Rect.fromLTRB(x(cur), -4, size.width, h),
          Paint()
            ..blendMode = BlendMode.dstIn
            ..color = const Color(0x55000000));
    }
    canvas.restore();

    void dashed(Path path) {
      final paint = Paint()
        ..color = Pal.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (final m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 11) {
          canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
        }
      }
    }

    if (ghost != null && (ghost!.last - base.last).abs() > 1) dashed(line(ghost!));
    if (invested != null) {
      canvas.drawPath(
          line(invested!),
          Paint()
            ..color = Pal.white
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 3);
    }
    if (goal != null && goal!.$2 <= max) {
      final gy = y(goal!.$2);
      dashed(Path()..moveTo(0, gy)..lineTo(size.width, gy));
      final t = _t(goal!.$1, Pal.ink0, FontWeight.w600);
      final r = Rect.fromLTWH(pad + 44, math.max(0, gy - t.height - 18), t.width + 22, t.height + 10);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(99)), Paint()..color = Pal.white);
      t.paint(canvas, r.topLeft + const Offset(11, 5));
    }
    if (axes) {
      for (var i = 0; i <= n; i += 5) {
        final t = _t(i == 0 ? 'Now' : '${startYear + i}', soft);
        t.paint(canvas,
            Offset((x(i) - t.width / 2).clamp(pad, size.width - pad - t.width).toDouble(), h + 9));
      }
    }
    if (cur != null) {
      final cx = x(cur).clamp(12, size.width - 12).toDouble();
      canvas.drawLine(Offset(cx, 0), Offset(cx, h),
          Paint()
            ..color = Pal.white
            ..strokeWidth = 2);
      final c = Offset(cx, y(lerpAt(base, cur)));
      canvas.drawCircle(c, 11, Paint()..color = Pal.white);
      canvas.drawCircle(c, 6, Paint()..color = Pal.ink0);
    }
  }

  @override
  bool shouldRepaint(StackPainter old) => true;
}

/// Flowing bands for the welcome page: thin on the left, wide on the right,
/// like small payments building up. [grow] opens them, [t] lets them breathe.
class BandsPainter extends CustomPainter {
  final Mood m;
  final double grow, t;
  const BandsPainter(this.m, {this.grow = 1, this.t = 0});

  @override
  void paint(Canvas canvas, Size size) {
    const n = 6;
    final w = size.width, h = size.height;
    final a = t * math.pi * 2;
    double edge(double u, int i) {
      // Height of band edge i (0 is the floor) at horizontal position u.
      final spread = math.pow(u, 1.7) * grow;
      final wave = math.sin(u * 3.4 + a + i * 0.55) * 0.028 * (0.3 + u);
      return h * (0.97 - spread * (0.84 * i / n) - wave * i / 2 - 0.02 * i * (1 - u));
    }

    for (var i = n; i >= 1; i--) {
      final path = Path()..moveTo(0, edge(0, i));
      for (var q = 1; q <= 40; q++) {
        path.lineTo(w * q / 40, edge(q / 40, i));
      }
      path
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      final k = (i - 1) / (n - 1);
      final c = k < 0.5
          ? Color.lerp(m.glow, m.haze, k * 2)!
          : Color.lerp(m.haze, Color.lerp(m.mid, Pal.white, 0.1)!, k * 2 - 1)!;
      canvas.drawPath(
          path,
          Paint()
            ..shader = LinearGradient(colors: [
              Color.lerp(c, m.top, 0.55)!,
              c,
              Color.lerp(c, Pal.white, 0.22)!,
            ], stops: const [0, 0.65, 1]).createShader(Offset.zero & size));
      // A light edge gives each band some thickness.
      final rim = Path()..moveTo(0, edge(0, i));
      for (var q = 1; q <= 40; q++) {
        rim.lineTo(w * q / 40, edge(q / 40, i));
      }
      canvas.drawPath(
          rim,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Pal.white.withValues(alpha: 0.35));
    }
  }

  @override
  bool shouldRepaint(BandsPainter o) => o.t != t || o.grow != grow || o.m.id != m.id;
}

/// This month as a line of days, with a bubble for each payment. Bigger
/// payments get bigger bubbles; past ones are faded.
class MonthLine extends CustomPainter {
  final List<(int day, double amount, int color, bool done)> pays;
  final int days, now;
  const MonthLine(this.pays, this.days, this.now);

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 16.0;
    final y = size.height - 30;
    double x(int d) => pad + (size.width - pad * 2) * (d - 1) / (days - 1);
    for (var d = 1; d <= days; d++) {
      canvas.drawCircle(
          Offset(x(d), y), 1.4, Paint()..color = Pal.white.withValues(alpha: d < now ? 0.3 : 0.6));
    }
    if (now > 0) {
      canvas.drawLine(Offset(x(now), 6), Offset(x(now), y + 7),
          Paint()
            ..color = Pal.white
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round);
    }
    final biggest = pays.fold<double>(0, (a, p) => math.max(a, p.$2));
    final used = <int, double>{};
    for (final (d, amt, c, done) in pays) {
      final r = 6 + 10 * math.sqrt(biggest <= 0 ? 0 : amt / biggest);
      final up = used[d] ?? 0;
      final o = Offset(x(d), y - r - up + (up == 0 ? r : 0));
      used[d] = up + r * 2 - (up == 0 ? r : 0) + 3;
      canvas.drawCircle(o, r + 2, Paint()..color = const Color(0xFF14282E).withValues(alpha: 0.6));
      canvas.drawCircle(o, r, Paint()..color = Pal.sub(c).withValues(alpha: done ? 0.4 : 1));
    }
    void label(String s, double cx, [FontWeight w = FontWeight.w500]) {
      final t = TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontFamily: 'Geist', fontSize: 12, fontWeight: w, color: Pal.white.withValues(alpha: 0.85))),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas,
          Offset((cx - t.width / 2).clamp(4, size.width - t.width - 4).toDouble(), size.height - 13));
    }

    for (final d in [1, 10, 20, days]) {
      if (now == 0 || (x(d) - x(now)).abs() > 34) label('$d', x(d));
    }
    if (now > 0) label('Today', x(now), FontWeight.w600);
  }

  @override
  bool shouldRepaint(MonthLine o) => true;
}
