import 'package:flutter/material.dart';

import 'engine.dart';
import 'store.dart';
import 'theme.dart';

const figures = [FontFeature.tabularFigures()];

/// Rounded square with the subscription's initial, in its colour.
class Mono extends StatelessWidget {
  final Sub sub;
  final double size;
  const Mono(this.sub, {super.key, this.size = 40});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final c = p.sub(sub.color);
    final t = sub.name.trim();
    return Opacity(
      opacity: sub.active ? 1 : 0.45,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(size * 0.28)),
        child: ExcludeSemantics(
          child: Text(
            t.isEmpty ? '?' : t.characters.first.toUpperCase(),
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: c.computeLuminance() > 0.3 ? const Color(0xFF161D33) : Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: size * 0.45,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

/// A plain row: tile, name, one line of detail, amount.
class SubRow extends StatelessWidget {
  final Sub sub;
  final String detail;
  final String amount;
  final Color? detailColor;
  final VoidCallback? onTap;
  const SubRow(this.sub,
      {super.key, required this.detail, required this.amount, this.detailColor, this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Mono(sub),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sub.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, color: detailColor ?? p.mute)),
            ]),
          ),
          const SizedBox(width: 12),
          Text(amount,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, fontFeatures: figures)),
        ]),
      ),
    );
  }
}

/// White block holding rows, with hairlines between them.
class Rows extends StatelessWidget {
  final List<Widget> children;
  final double indent;
  const Rows(this.children, {super.key, this.indent = 70});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: indent),
            children[i],
          ],
        ]),
      ),
    );
  }
}

class Heading extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const Heading(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
        child: Row(children: [
          Expanded(
              child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Pick-one chips.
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
          child: Material(
            color: selected(v) ? p.ink : p.surface,
            shape: StadiumBorder(side: BorderSide(color: selected(v) ? p.ink : p.line)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onTap(v),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected(v) ? p.page : p.ink)),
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
            height: 30, width: double.infinity, child: CustomPaint(painter: _Bar(parts, Pal.of(context)))),
      );
}

class _Bar extends CustomPainter {
  final List<(int, double, bool)> parts;
  final Pal p;
  _Bar(this.parts, this.p);
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8));
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(Offset.zero & size, Paint()..color = p.line);
    final total = parts.fold<double>(0, (t, e) => t + e.$2);
    if (total > 0) {
      var x = 0.0;
      for (final (c, a, done) in parts) {
        final w = size.width * a / total;
        final gap = x > 0 ? 2.0 : 0.0;
        canvas.drawRect(Rect.fromLTWH(x, 0, gap, size.height), Paint()..color = p.page);
        canvas.drawRect(Rect.fromLTWH(x + gap, 0, (w - gap).clamp(0, size.width), size.height),
            Paint()..color = done ? Color.lerp(p.sub(c), p.page, 0.7)! : p.sub(c));
        x += w;
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Bar o) => true;
}

/// Uses the app-wide text style for a figure that leads a screen.
class BigFigure extends StatelessWidget {
  final String text;
  final double size;
  const BigFigure(this.text, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text,
            style: TextStyle(
                fontSize: size, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -size * 0.03)),
      );
}

void toast(BuildContext c, String text) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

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
