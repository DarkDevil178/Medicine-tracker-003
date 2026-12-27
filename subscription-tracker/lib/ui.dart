import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'engine.dart';
import 'icons.dart';
import 'store.dart';
import 'theme.dart';

const figures = [FontFeature.tabularFigures()];

bool still(BuildContext c) => MediaQuery.of(c).disableAnimations;

/// Rebuilds when anything in the store changes.
class Live extends StatelessWidget {
  final WidgetBuilder builder;
  const Live(this.builder, {super.key});
  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: store, builder: (c, _) => builder(c));
}

/// Gives way a little under the finger.
class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final bool? selected;
  const Press({super.key, required this.child, required this.onTap, this.label, this.selected});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.label,
        selected: widget.selected,
        excludeSemantics: widget.label != null,
        onTap: widget.label == null ? null : widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: widget.onTap == null ? null : (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          child: AnimatedScale(
            scale: _down && !still(context) ? 0.97 : 1,
            duration: const Duration(milliseconds: 130),
            curve: Curves.easeOut,
            child: widget.child,
          ),
        ),
      );
}

/// Main action: a filled pill in the accent.
class Cta extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool wide, onSky;
  const Cta(this.label,
      {super.key, this.icon, required this.onTap, this.wide = true, this.onSky = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Press(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          width: wide ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 26),
          decoration: ShapeDecoration(
              color: onSky ? Pal.white : p.accent, shape: const StadiumBorder()),
          child: Row(
              mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[Icon(icon, size: 21, color: p.onAccent), const SizedBox(width: 10)],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: p.onAccent)),
                  ),
                ),
              ]),
        ),
      ),
    );
  }
}

/// Second action. [onSky] is for use over the gradient.
class Ghost extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool onSky;
  const Ghost(this.label, {super.key, this.icon, required this.onTap, this.onSky = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final fg = onSky ? Pal.white : p.ink;
    return Press(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: ShapeDecoration(
          color: onSky ? Pal.ink0.withValues(alpha: 0.5) : p.raised,
          shape: StadiumBorder(
              side: onSky ? BorderSide(color: Pal.white.withValues(alpha: 0.2)) : BorderSide.none),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[Icon(icon, size: 19, color: fg), const SizedBox(width: 9)],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Round icon button, 48 px.
class RoundBtn extends StatelessWidget {
  final IconData icon;
  final String tip;
  final VoidCallback onTap;
  final bool onSky;
  const RoundBtn(this.icon, this.tip, this.onTap, {super.key, this.onSky = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Tooltip(
      message: tip,
      excludeFromSemantics: true,
      child: Press(
        label: tip,
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: onSky ? Pal.white.withValues(alpha: 0.12) : p.raised,
          ),
          child: Icon(icon, size: 22, color: onSky ? Pal.white : p.ink),
        ),
      ),
    );
  }
}

/// Ink that reads on a subscription colour.
Color onSeries(Color c) => c.computeLuminance() > 0.22 ? Pal.ink0 : Pal.white;

LinearGradient cardGradient(Color c) => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color.lerp(c, Pal.white, 0.2)!, c, Color.lerp(c, Pal.ink0, 0.1)!],
      stops: const [0, 0.5, 1],
    );

/// Rounded tile with the subscription's initial on its own colour.
class Tile extends StatelessWidget {
  final Sub sub;
  final double size;
  const Tile(this.sub, {super.key, this.size = 46});
  @override
  Widget build(BuildContext context) {
    final c = sub.active ? Pal.sub(sub.color) : Pal.rest;
    final t = sub.name.trim();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            gradient: cardGradient(c), borderRadius: BorderRadius.circular(size * 0.33)),
        child: Text(t.isEmpty ? '+' : t.characters.first.toUpperCase(),
            textScaler: TextScaler.noScaling,
            style: TextStyle(
                fontSize: size * 0.44, height: 1, fontWeight: FontWeight.w700, color: onSeries(c))),
      ),
    );
  }
}

/// A figure that counts to its new value when it changes.
class Rolling extends StatelessWidget {
  final double value;
  final String Function(double) format;
  final double size;
  final Color? color;
  const Rolling(this.value, this.format, {super.key, required this.size, this.color});
  @override
  Widget build(BuildContext context) => Semantics(
        label: format(value),
        excludeSemantics: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: still(context) ? value : value * 0.6, end: value),
          duration: Duration(milliseconds: still(context) ? 0 : 700),
          curve: Curves.easeOutExpo,
          builder: (_, v, __) => Figure(format(v == value ? value : v.roundToDouble()), size: size, color: color),
        ),
      );
}

/// Large figure: shrinks to fit, never wraps.
class Figure extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  const Figure(this.text, {super.key, required this.size, this.color});
  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(text,
            maxLines: 1,
            style: TextStyle(
                fontSize: size,
                height: 1.08,
                fontWeight: FontWeight.w600,
                letterSpacing: -size * 0.045,
                fontFeatures: figures,
                color: color ?? Pal.of(context).ink)),
      );
}

/// Section title on a page.
class Title2 extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const Title2(this.text, {super.key, this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 12, 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Row(children: [
            Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600, letterSpacing: -0.6)),
            ),
            if (action != null)
              TextButton(
                  style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      tapTargetSize: MaterialTapTargetSize.padded),
                  onPressed: onAction,
                  child: Text(action!)),
          ]),
        ),
      );
}

/// A soft block that groups rows without lines between them.
class Block extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets margin;
  const Block(this.children, {super.key, this.margin = const EdgeInsets.symmetric(horizontal: 16)});
  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        child: Material(
          color: Pal.of(context).surface,
          borderRadius: BorderRadius.circular(rCard),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: children),
          ),
        ),
      );
}

/// Subscription row used in lists.
class PayRow extends StatelessWidget {
  final Sub sub;
  final String detail;
  final String amount;
  final Color? detailColor;
  final VoidCallback? onTap;
  const PayRow(this.sub,
      {super.key, required this.detail, required this.amount, this.detailColor, this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(children: [
          Tile(sub),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sub.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -0.2)),
              const SizedBox(height: 3),
              Text(detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: detailColor ?? p.mute)),
            ]),
          ),
          const SizedBox(width: 12),
          Text(amount,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.4, fontFeatures: figures)),
        ]),
      ),
    );
  }
}

/// Choice pills.
class Pick<T> extends StatelessWidget {
  final List<(T, String)> options;
  final bool Function(T) selected;
  final ValueChanged<T> onTap;
  final bool onSky;
  const Pick(
      {super.key,
      required this.options,
      required this.selected,
      required this.onTap,
      this.onSky = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final (v, label) in options)
        Press(
          selected: selected(v),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap(v);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: ShapeDecoration(
              color: selected(v)
                  ? (onSky ? Pal.white : p.ink)
                  : (onSky ? Pal.ink0.withValues(alpha: 0.28) : p.surface),
              shape: const StadiumBorder(),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: selected(v) ? (onSky ? Pal.ink0 : p.page) : (onSky ? Pal.white : p.ink))),
          ),
        ),
    ]);
  }
}

/// Page whose header sits on the sky while the content slides over it.
class SkyPage extends StatefulWidget {
  final Widget header;
  final List<Widget> sheet;
  final double skyHeight;

  /// Darkens the glow, for headers with small text low on the page.
  final bool shade;
  final ScrollController? controller;
  const SkyPage({super.key, required this.header, required this.sheet, this.skyHeight = 560, this.shade = false, this.controller});
  @override
  State<SkyPage> createState() => _SkyPageState();
}

class _SkyPageState extends State<SkyPage> {
  final _own = ScrollController();
  final _head = GlobalKey();
  final _covered = ValueNotifier(0.0);
  double? _headH;

  /// The sky always reaches a little below the header, whatever its height.
  void _measure(_) {
    final h = (_head.currentContext?.findRenderObject() as RenderBox?)?.size.height;
    if (mounted && h != null && (h - (_headH ?? 0)).abs() > 1) setState(() => _headH = h);
  }
  ScrollController get _c => widget.controller ?? _own;

  @override
  void initState() {
    super.initState();
    _c.addListener(_watch);
  }

  void _watch() {
    final h = (_head.currentContext?.findRenderObject() as RenderBox?)?.size.height ?? 400;
    final top = MediaQuery.paddingOf(context).top;
    _covered.value = ((_c.offset - (h - top - 24)) / 24).clamp(0, 1).toDouble();
  }

  @override
  void dispose() {
    _c.removeListener(_watch);
    _own.dispose();
    _covered.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final top = MediaQuery.paddingOf(context).top;
    WidgetsBinding.instance.addPostFrameCallback(_measure);
    return ValueListenableBuilder<double>(
      valueListenable: _covered,
      builder: (context, v, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: v > 0.5 && !p.dark ? darkBars : lightBars,
        child: child!,
      ),
      child: LayoutBuilder(
        builder: (context, box) => Stack(children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _headH == null ? widget.skyHeight + top : _headH! + rSheet,
            child: RepaintBoundary(child: CustomPaint(
              painter: SkyPainter(p.mood),
              foregroundPainter: widget.shade ? _Shade(p.mood.top) : null,
            )),
          ),
          SingleChildScrollView(
            controller: _c,
            physics: const ClampingScrollPhysics(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              DefaultTextStyle.merge(
                key: _head,
                style: const TextStyle(color: Pal.white),
                child: Padding(padding: EdgeInsets.only(top: top), child: widget.header),
              ),
              Container(
                constraints: BoxConstraints(minHeight: box.maxHeight * 0.55),
                decoration: BoxDecoration(
                    color: p.page,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(rSheet))),
                padding: EdgeInsets.only(bottom: 120 + MediaQuery.paddingOf(context).bottom),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.sheet),
              ),
            ]),
          ),
          // Keeps the clock and battery readable once the sheet reaches the top.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: top,
            child: IgnorePointer(
              child: ValueListenableBuilder<double>(
                valueListenable: _covered,
                builder: (_, v, __) => ColoredBox(color: p.page.withValues(alpha: v)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Shade extends CustomPainter {
  final Color c;
  const _Shade(this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [c.withValues(alpha: 0), c.withValues(alpha: 0.5)],
            stops: const [0.45, 0.85],
          ).createShader(r));
  }

  @override
  bool shouldRepaint(_Shade o) => o.c != c;
}

/// Plain page with a large title and room for the status bar.
class PlainPage extends StatelessWidget {
  final String title;
  final Widget? leading, trailing;
  final List<Widget> children;
  final double bottom;
  const PlainPage(
      {super.key, required this.title, this.leading, this.trailing, required this.children, this.bottom = 120});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.dark ? lightBars : darkBars,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(leading == null ? 24 : 12, 12, 16, 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(children: [
                if (leading != null) ...[leading!, const SizedBox(width: 14)],
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(title,
                        style: TextStyle(
                            fontSize: leading == null ? 32 : 22,
                            fontWeight: FontWeight.w600,
                            letterSpacing: leading == null ? -1.3 : -0.6)),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 12), trailing!],
              ]),
            ),
          ),
          Expanded(
            child: ListView(
                padding: EdgeInsets.only(bottom: bottom + MediaQuery.paddingOf(context).bottom),
                children: children),
          ),
        ]),
      ),
    );
  }
}

class BackBtn extends StatelessWidget {
  final bool onSky;
  const BackBtn({super.key, this.onSky = false});
  @override
  Widget build(BuildContext context) =>
      RoundBtn(Ph.arrowLeft, 'Back', () => Navigator.maybePop(context), onSky: onSky);
}

/// Card for an empty list: what it is for, and what to do.
class EmptyNote extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyNote(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 36, color: p.accentInk),
        const SizedBox(height: 14),
        Text(text, style: TextStyle(fontSize: 17, height: 1.45, color: p.mute)),
      ]),
    );
  }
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
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Go back')),
          Cta(action, wide: false, onTap: () => Navigator.pop(c, true)),
        ],
      ),
    ) ??
    false;

Route<T> to<T>(Widget w) => MaterialPageRoute<T>(builder: (_) => w);

String greeting() {
  final h = clock().hour;
  final g = h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening';
  return store.name.isEmpty ? g : '$g, ${store.name}';
}
