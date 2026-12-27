import 'package:flutter/material.dart';

import 'engine.dart';
import 'kit.dart';
import 'store.dart';
import 'theme.dart';

export 'kit.dart';

const figures = [FontFeature.tabularFigures()];

/// Soft tinted tile with the subscription's initial in its colour.
class Mono extends StatelessWidget {
  final Sub sub;
  final double size;
  const Mono(this.sub, {super.key, this.size = 50});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final c = sub.active ? p.sub(sub.color) : p.rest;
    final t = sub.name.trim();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.withValues(alpha: p.dark ? 0.2 : 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: ExcludeSemantics(
        child: Text(
          t.isEmpty ? '?' : t.characters.first.toUpperCase(),
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: p.dark ? Color.lerp(c, Colors.white, 0.18) : deepen(c, 0.18),
            fontWeight: FontWeight.w800,
            fontSize: size * 0.44,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Small pill tag.
class Tag extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Tag(this.text, {super.key, required this.color, this.icon});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final fg = p.dark ? Color.lerp(color, Colors.white, 0.3)! : deepen(color, 0.13);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.dark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 5)],
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg)),
        ),
      ]),
    );
  }
}

/// Rounded progress line.
class Meter extends StatelessWidget {
  final double value;
  final Color color;
  const Meter(this.value, this.color, {super.key});
  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    final v = value.clamp(0.015, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: Container(
        height: 7,
        color: Pal.of(context).line,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: still ? v : 0, end: v),
          duration: Duration(milliseconds: still ? 0 : 600),
          curve: Curves.easeOutCubic,
          builder: (_, x, __) => FractionallySizedBox(
            widthFactor: x,
            child: Container(
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99))),
          ),
        ),
      ),
    );
  }
}

/// How far through the current billing cycle a subscription is, 0 to 1.
double cycleProgress(Sub s) {
  final len = s.after(s.nextDue).difference(s.nextDue).inDays;
  final left = s.nextDue.difference(today).inDays;
  return len <= 0 ? 1 : (1 - left / len).clamp(0, 1).toDouble();
}

/// A subscription as a card. With [full] it also shows tags and the time
/// left until the next deduction.
class SubCard extends StatelessWidget {
  final Sub sub;
  final String detail;
  final String amount;
  final bool full;
  final Widget? tag;
  final VoidCallback? onTap;
  const SubCard(this.sub,
      {super.key, required this.detail, required this.amount, this.full = false, this.tag, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final c = p.sub(sub.color);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            Mono(sub),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(sub.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                const SizedBox(height: 4),
                if (full)
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    if (tag != null) tag!,
                    Tag(_cap(sub.rhythm), color: c),
                    if (sub.payWith.isNotEmpty) Tag(sub.payWith, color: p.mute),
                  ])
                else ...[
                  Text(detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13.5, color: p.mute)),
                  if (tag != null) ...[const SizedBox(height: 6), tag!],
                ],
              ]),
            ),
            const SizedBox(width: 10),
            Text(amount,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.3, fontFeatures: figures)),
          ]),
          if (full) ...[
            const SizedBox(height: 14),
            Row(children: [
              Icon(Icons.event_rounded, size: 16, color: p.mute),
              const SizedBox(width: 6),
              Expanded(
                child: Text(detail,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
              Text(niceDate(sub.nextDue), style: TextStyle(fontSize: 13, color: p.mute)),
            ]),
            const SizedBox(height: 8),
            Meter(cycleProgress(sub), c),
          ],
        ]),
      ),
    );
  }
}

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

/// One card holding several rows, with hairlines between them.
class Rows extends StatelessWidget {
  final List<Widget> children;
  final double indent;
  const Rows(this.children, {super.key, this.indent = 18});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: GlassCard(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Column(children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 1, indent: indent, color: Pal.of(context).line),
                children[i],
              ],
            ]),
          ),
        ),
      );
}

/// Screen title in the same place on every tab.
class PageTitle extends StatelessWidget {
  final String text;
  final List<Widget> actions;
  const PageTitle(this.text, {super.key, this.actions = const []});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 16, 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(children: [
            Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
            ),
            for (final a in actions) ...[const SizedBox(width: 10), a],
          ]),
        ),
      );
}

/// Choice pills: the chosen one takes the accent tint.
class Pick<T> extends StatelessWidget {
  final List<(T, String)> options;
  final bool Function(T) selected;
  final ValueChanged<T> onTap;
  const Pick({super.key, required this.options, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final (v, label) in options)
        Semantics(
          button: true,
          selected: selected(v),
          child: Pressable(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: ShapeDecoration(
                color: selected(v) ? Color.alphaBlend(p.accentSoft, p.surface) : p.surface,
                shape: StadiumBorder(
                    side: BorderSide(
                        color: selected(v) ? p.accent.withValues(alpha: 0.55) : p.line)),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => onTap(v),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: selected(v) ? FontWeight.w700 : FontWeight.w600,
                            color: selected(v) ? inkAccent(p.a) : p.ink)),
                  ),
                ),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// This month as one bar: every deduction is a slice in its own colour.
/// Slices already deducted are faded.
class MonthBar extends StatelessWidget {
  final List<(int color, double amount, bool done)> parts;
  const MonthBar(this.parts, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'This month, deducted and still to come',
        child: SizedBox(
            height: 14, width: double.infinity, child: CustomPaint(painter: _Bar(parts, Pal.of(context)))),
      );
}

class _Bar extends CustomPainter {
  final List<(int, double, bool)> parts;
  final Pal p;
  _Bar(this.parts, this.p);
  @override
  void paint(Canvas canvas, Size size) {
    final total = parts.fold<double>(0, (t, e) => t + e.$2);
    if (total <= 0) {
      canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(5)),
          Paint()..color = p.line);
      return;
    }
    const gap = 3.0;
    final room = size.width - gap * (parts.length - 1);
    var x = 0.0;
    for (final (c, a, done) in parts) {
      final w = (room * a / total).clamp(3.0, size.width).toDouble();
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, 0, w, size.height), const Radius.circular(5)),
          Paint()..color = done ? p.sub(c).withValues(alpha: 0.28) : p.sub(c));
      x += w + gap;
    }
  }

  @override
  bool shouldRepaint(_Bar o) => true;
}

/// A figure that leads a card or screen; shrinks rather than wraps.
class BigFigure extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  const BigFigure(this.text, {super.key, this.size = 40, this.color});
  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text,
            style: TextStyle(
                fontSize: size,
                height: 1.15,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: -size * 0.03)),
      );
}

void toast(BuildContext c, String text) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(text)));

Future<bool> confirm(BuildContext c, String title, String body, String action) async =>
    await showDialog<bool>(
      context: c,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Go back')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// Rebuilds when anything in the store changes.
class Live extends StatelessWidget {
  final WidgetBuilder builder;
  const Live(this.builder, {super.key});
  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: store, builder: (c, _) => builder(c));
}
