import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_themes.dart';

/// Darkens [c] until white text on it is comfortably readable.
Color deepen(Color c, [double maxLum = 0.2]) {
  var out = c;
  for (var i = 0; i < 12 && out.computeLuminance() > maxLum; i++) {
    out = Color.lerp(out, const Color(0xFF111216), 0.12)!;
  }
  return out;
}

// Design rules: neutral surfaces, one accent per theme, no gradients or glows.
// Radii: cards 20, tiles/inputs 14, buttons full pill. Motion = feedback only.

/// Accent tuned for text/icons on the page background.
Color inkAccent(AppPalette p) => p.isDark ? p.accent : deepen(p.accent, 0.16);

/// Scales a child slightly while pressed (tactile feedback).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  void _set(bool v) { if (_down != v) setState(() => _down = v); }
  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.of(context).disableAnimations) return widget.child;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.98 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Solid surface card with a hairline border. (Name kept from v1.)
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 20,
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
    return Pressable(
      enabled: onTap != null,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: br,
          color: gradient == null ? (color ?? p.surface) : null,
          gradient: gradient,
          border: Border.all(color: borderColor ?? p.line),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: br,
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Primary pill button with a solid fill. (Name kept from v1.)
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.height = 54,
    this.gradient,
    this.foreground,
    this.expand = true,
    this.fontSize = 16,
    this.background,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final Gradient? gradient;
  final Color? foreground;
  final bool expand;
  final double fontSize;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final g = gradient;
    final bg = background ?? (g is LinearGradient ? g.colors.first : p.accent);
    final fg = foreground ?? readableOn(bg);
    return Opacity(
      opacity: onPressed == null ? 0.45 : 1,
      child: Pressable(
        enabled: onPressed != null,
        child: SizedBox(
          height: height,
          width: expand ? double.infinity : null,
          child: Material(
            color: bg,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: fg, size: fontSize + 4),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: fontSize)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round header action with a hairline outline.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onTap, this.tooltip, this.size = 44});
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
      child: Material(
        color: p.surface,
        shape: CircleBorder(side: BorderSide(color: p.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Icon(icon, color: p.text, size: size * 0.46),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Rounded-square tile with a soft tint and a coloured glyph.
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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: p.isDark ? 0.18 : 0.13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: p.isDark ? c : deepen(c, 0.18), size: size * 0.5),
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
      padding: padding ?? const EdgeInsets.fromLTRB(22, 26, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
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
    final c = color ?? p.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: p.isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: p.isDark ? Color.lerp(c, Colors.white, 0.25) : deepen(c, 0.14))),
    );
  }
}

/// Animated circular progress with a gradient arc and rounded ends.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 120,
    this.stroke = 10,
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
        tween: Tween(begin: MediaQuery.of(context).disableAnimations ? value.clamp(0.0, 1.0) : 0, end: value.clamp(0, 1)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => CustomPaint(
          painter: _RingPainter(
            v,
            stroke,
            colors ?? [p.accent],
            trackColor ?? p.line,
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
      ..color = colors.first;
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
      ..color = p.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = h * i / 2;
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
      Paint()..color = p.accent.withValues(alpha: p.isDark ? 0.14 : 0.09),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = p.accent,
    );
    if (n <= 14) {
      for (var i = 0; i < n; i++) {
        if (values[i] == null) continue;
        canvas.drawCircle(pts[i], 5, Paint()..color = p.surface);
        canvas.drawCircle(pts[i], 3, Paint()..color = p.accent);
      }
    }
    // Labels.
    final step = labels.length <= 7 ? 1 : (labels.length / 6).ceil();
    for (var i = 0; i < labels.length && i < n; i += step) {
      final tp = TextPainter(
        text: TextSpan(
            text: labels[i],
            style: TextStyle(fontFamily: appFont, fontSize: 11, color: p.textSecondary)),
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

/// Bento tile: tinted background, icon, large value, label.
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
    final p = AppColors.of(context);
    final ink = p.isDark ? color : deepen(color, 0.16);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? 0.14 : 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: ink),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: p.text, letterSpacing: -1)),
          ),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.text)),
          if (sub != null)
            Text(sub!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: p.textSecondary)),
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
    final delay = (index.clamp(0, 6)) * 35;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + delay),
      curve: Interval(delay / (320 + delay), 1, curve: Curves.easeOutCubic),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 10), child: child),
      ),
      child: child,
    );
  }
}

/// Docked bottom navigation: hairline top border, tinted pill on the
/// selected item. (Name kept from v1.)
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
    final ink = inkAccent(p);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onChanged(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          width: i == index ? 56 : 40,
                          height: 30,
                          decoration: BoxDecoration(
                            color: i == index ? p.accentSoft : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Icon(i == index ? items[i].$2 : items[i].$1,
                              size: 22, color: i == index ? ink : p.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                            color: i == index ? p.text : p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
