import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'engine.dart';
import 'store.dart';
import 'theme.dart';

/// The stacked 20-year graph. Layers are stacked biggest at the bottom.
class StrataPainter extends CustomPainter {
  final Pal p;
  final List<ChartLayer> layers;
  final String symbol;
  final int startYear;

  /// Fixed top of the scale, so hiding a layer makes the graph visibly drop.
  final double max;
  final double? cursor; // in years; null hides the cursor
  final List<double>? ghost; // total before anything was hidden
  final List<double>? invested;
  final (String, double)? goal;
  final bool axes;
  final double inset;

  StrataPainter({
    required this.p,
    required this.layers,
    required this.symbol,
    required this.startYear,
    required this.max,
    this.cursor,
    this.ghost,
    this.invested,
    this.goal,
    this.axes = true,
    this.inset = 16,
  });

  static const axisHeight = 26.0;

  TextPainter _text(String s, double size, Color c, [FontWeight w = FontWeight.w500]) => TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(fontFamily: 'Jakarta', fontSize: size, color: c, fontWeight: w)),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    if (layers.isEmpty) return;
    final n = layers.first.cum.length - 1;
    final h = size.height - (axes ? axisHeight : 0);
    double x(num year) => size.width * year / n;
    double y(double v) => h - (max <= 0 ? 0 : v / max * (h - 8));

    // The graph runs edge to edge; gridlines sit behind it.
    final step = niceStep(max);
    if (axes) {
      final grid = Paint()
        ..color = p.line
        ..strokeWidth = 1;
      for (var v = step; v <= max; v += step) {
        canvas.drawLine(Offset(0, y(v)), Offset(size.width, y(v)), grid);
      }
    }

    Path linePath(List<double> v) {
      final path = Path()..moveTo(x(0), y(v[0]));
      for (var i = 1; i <= n; i++) {
        path.lineTo(x(i), y(v[i]));
      }
      return path;
    }

    // Layers, with a thin gap between them in the page colour.
    var base = List<double>.filled(n + 1, 0);
    final gap = Paint()
      ..color = p.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final l in layers) {
      final top = [for (var i = 0; i <= n; i++) base[i] + l.cum[i]];
      if (l.cum.last > 0.01) {
        final path = linePath(top);
        for (var i = n; i >= 0; i--) {
          path.lineTo(x(i), y(base[i]));
        }
        path.close();
        canvas.drawPath(path, Paint()..color = p.sub(l.sub?.color));
        canvas.drawPath(linePath(top), gap);
      }
      base = top;
    }

    void dashed(Path path, Color c) {
      final paint = Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (final m in path.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 10) {
          canvas.drawPath(m.extractPath(d, math.min(d + 6, m.length)), paint);
        }
      }
    }

    // Years after the cursor fade back.
    final cur = cursor;
    if (cur != null) {
      canvas.drawRect(Rect.fromLTRB(x(cur), 0, size.width, h),
          Paint()..color = p.surface.withValues(alpha: 0.66));
    }
    if (ghost != null && (ghost!.last - base.last).abs() > 1) dashed(linePath(ghost!), p.mute);
    if (invested != null) {
      canvas.drawPath(
          linePath(invested!),
          Paint()
            ..color = p.ink
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 2.5);
    }

    void chip(TextPainter t, Offset at) {
      final r = Rect.fromLTWH(at.dx, at.dy, t.width + 20, t.height + 8);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(99)), Paint()..color = p.ink);
      t.paint(canvas, at + const Offset(10, 4));
    }

    if (axes) {
      for (var v = step; v <= max; v += step) {
        final t = _text('$symbol${shortMoney(v, symbol)}', 12, p.mute);
        t.paint(canvas, Offset(inset, y(v) - t.height - 2));
      }
      canvas.drawLine(Offset(0, h), Offset(size.width, h),
          Paint()
            ..color = p.mute
            ..strokeWidth = 1);
      for (var i = 0; i <= n; i += 5) {
        final t = _text(i == 0 ? 'Now' : '${startYear + i}', 12, p.mute);
        final cx = (x(i) - t.width / 2).clamp(inset, size.width - inset - t.width).toDouble();
        t.paint(canvas, Offset(cx, h + 7));
      }
    }

    if (goal != null && goal!.$2 <= max) {
      final gy = y(goal!.$2);
      dashed(Path()..moveTo(0, gy)..lineTo(size.width, gy), p.ink);
      final t = _text(goal!.$1, 12, p.surface, FontWeight.w700);
      chip(t, Offset(inset + 40, math.max(0, gy - t.height - 14)));
    }
    if (cur != null) {
      final cx = x(cur).clamp(9, size.width - 9).toDouble();
      canvas.drawLine(Offset(cx, 0), Offset(cx, h),
          Paint()
            ..color = p.ink
            ..strokeWidth = 2);
      final c = Offset(cx, y(lerpAt(base, cur)));
      canvas.drawCircle(c, 9, Paint()..color = p.surface);
      canvas.drawCircle(c, 6.5, Paint()..color = p.ink);
    }
  }

  @override
  bool shouldRepaint(StrataPainter old) => true;
}
