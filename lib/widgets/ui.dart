import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_themes.dart';

/// Darkens [c] until white text on it is comfortably readable.
Color deepen(Color c, [double maxLum = 0.2]) {
  var out = c;
  for (var i = 0; i < 12 && out.computeLuminance() > maxLum; i++) {
    out = Color.lerp(out, const Color(0xFF14122B), 0.12)!;
  }
  return out;
}

/// Frosted, translucent card with a hairline border and a soft top sheen.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.color,
    this.gradient,
    this.onTap,
    this.onLongPress,
    this.blur = false,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool blur;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final br = BorderRadius.circular(radius);
    Widget body = Container(
      decoration: BoxDecoration(
        borderRadius: br,
        color: gradient == null ? (color ?? p.glass) : null,
        gradient: gradient,
        border: Border.all(color: borderColor ?? p.glassBorder, width: 1),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF6A6FA8).withValues(alpha: 0.10),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: br,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Stack(
            children: [
              // Soft highlight across the top edge.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 40,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: p.isDark ? 0.05 : 0.35),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
    if (blur) {
      body = ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: body,
        ),
      );
    }
    return body;
  }
}

/// Pill-shaped button filled with the theme gradient.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.height = 56,
    this.gradient,
    this.foreground,
    this.expand = true,
    this.fontSize = 16,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final Gradient? gradient;
  final Color? foreground;
  final bool expand;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final g = gradient ?? p.accentGradient;
    final fg = foreground ?? p.onAccent;
    final disabled = onPressed == null;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: Container(
        height: height,
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          gradient: g,
          borderRadius: BorderRadius.circular(height),
          boxShadow: [
            BoxShadow(
              color: p.accent.withValues(alpha: p.isDark ? 0.45 : 0.30),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(height),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: fg, size: fontSize + 6),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w800,
                        fontSize: fontSize,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round glass icon button (header actions).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onTap, this.tooltip, this.size = 46});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final btn = SizedBox(
      width: size,
      height: size,
      child: GlassCard(
        padding: EdgeInsets.zero,
        radius: size / 2.4,
        onTap: onTap,
        child: Center(child: Icon(icon, color: p.text, size: size * 0.48)),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Rounded-square icon bubble filled with a gradient.
class IconBubble extends StatelessWidget {
  const IconBubble({super.key, required this.icon, this.color, this.size = 46, this.gradient});
  final IconData icon;
  final Color? color;
  final double size;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final c = color ?? p.accent;
    final g = gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c, Color.lerp(c, p.isDark ? Colors.black : Colors.white, 0.25)!],
        );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: g,
        borderRadius: BorderRadius.circular(size * 0.34),
        boxShadow: [
          BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6)),
        ],
      ),
      child: Icon(icon, color: readableOn(c), size: size * 0.52),
    );
  }
}

/// Section title with an optional trailing widget.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.padding});
  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(22, 22, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Small rounded counter badge.
class CountBadge extends StatelessWidget {
  const CountBadge(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final c = color ?? p.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: p.isDark ? Color.lerp(c, Colors.white, 0.35) : Color.lerp(c, Colors.black, 0.25))),
    );
  }
}

/// Animated circular progress with a gradient arc and rounded ends.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 120,
    this.stroke = 12,
    this.colors,
    this.trackColor,
    this.child,
  });

  final double value;
  final double size;
  final double stroke;
  final List<Color>? colors;
  final Color? trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => CustomPaint(
          painter: _RingPainter(
            v,
            stroke,
            colors ?? [p.accent, p.accent2],
            trackColor ?? p.textSecondary.withValues(alpha: 0.16),
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.stroke, this.colors, this.track);
  final double v;
  final double stroke;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(
        r, 0, math.pi * 2, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = track);
    if (v <= 0) return;
    final sweep = math.pi * 2 * v;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [colors.first, colors.last, colors.first],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(r, -math.pi / 2, sweep, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.colors != colors;
}

/// Smooth area chart with gradient fill (values 0..1).
class AreaChart extends StatelessWidget {
  const AreaChart({super.key, required this.values, this.labels = const [], this.height = 160});
  final List<double?> values;
  final List<String> labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    return SizedBox(
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => CustomPaint(
          size: Size.infinite,
          painter: _AreaPainter(values, labels, t, p),
        ),
      ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter(this.values, this.labels, this.t, this.p);
  final List<double?> values;
  final List<String> labels;
  final double t;
  final AppPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const labelH = 18.0;
    final h = size.height - labelH;
    final w = size.width;
    final grid = Paint()
      ..color = p.textSecondary.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = h * i / 4;
      canvas.drawLine(Offset(0, y), Offset(w, y), grid);
    }
    final n = values.length;
    final pts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final x = n == 1 ? w / 2 : w * i / (n - 1);
      final v = (values[i] ?? 0) * t;
      pts.add(Offset(x, h - v * (h - 8) - 4));
    }
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final area = Path.from(line)
      ..lineTo(pts.last.dx, h)
      ..lineTo(pts.first.dx, h)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.accent2.withValues(alpha: 0.45), p.accent2.withValues(alpha: 0.02)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(colors: [p.accent2, p.accent]).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    if (n <= 14) {
      for (var i = 0; i < n; i++) {
        if (values[i] == null) continue;
        canvas.drawCircle(pts[i], 5, Paint()..color = p.isDark ? p.background : Colors.white);
        canvas.drawCircle(pts[i], 3.5, Paint()..color = p.accent);
      }
    }
    // Labels.
    final step = labels.length <= 7 ? 1 : (labels.length / 6).ceil();
    for (var i = 0; i < labels.length && i < n; i += step) {
      final tp = TextPainter(
        text: TextSpan(
            text: labels[i],
            style: TextStyle(fontFamily: appFont, fontSize: 10.5, color: p.textSecondary)),
        textDirection: TextDirection.ltr,
      )..layout();
      var x = pts[i].dx - tp.width / 2;
      x = x.clamp(0, w - tp.width);
      tp.paint(canvas, Offset(x, h + 4));
    }
  }

  @override
  bool shouldRepaint(_AreaPainter o) => o.t != t || o.values != values;
}

/// Coloured bento tile: icon, big value, label.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.color,
    required this.icon,
    required this.value,
    required this.label,
    this.sub,
  });

  final Color color;
  final IconData icon;
  final String value;
  final String label;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final ink = readableOn(color);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.white, 0.18)!],
        ),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.30), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: ink.withValues(alpha: 0.75))),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: ink),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(
                    fontSize: 32, fontWeight: FontWeight.w800, color: ink, letterSpacing: -1)),
          ),
          if (sub != null)
            Text(sub!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: ink.withValues(alpha: 0.75), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Fades and slides a child in, staggered by [index].
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    final delay = (index.clamp(0, 10)) * 45;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + delay),
      curve: Interval(delay / (420 + delay), 1, curve: Curves.easeOutCubic),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: child),
      ),
      child: child,
    );
  }
}

/// Floating, frosted bottom navigation with a sliding gradient pill.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.index,
    required this.onChanged,
    required this.items,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<(IconData, IconData, String)> items;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              height: 72,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: p.isDark
                    ? p.surface.withValues(alpha: 0.72)
                    : Colors.white.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: p.glassBorder),
              ),
              child: LayoutBuilder(builder: (context, c) {
                final w = c.maxWidth / items.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutBack,
                      left: w * index,
                      top: 0,
                      bottom: 0,
                      width: w,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: p.accentGradient,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                  color: p.accent.withValues(alpha: 0.45),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: () => onChanged(i),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(i == index ? items[i].$2 : items[i].$1,
                                      size: 24,
                                      color: i == index ? p.onAccent : p.textSecondary),
                                  const SizedBox(height: 2),
                                  Text(
                                    items[i].$3,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: i == index ? FontWeight.w800 : FontWeight.w600,
                                      color: i == index ? p.onAccent : p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
