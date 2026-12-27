import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'engine.dart';
import 'store.dart';
import 'ui.dart';

/// A pile of cards. Swipe the front one down and it goes to the back; swipe
/// up and the last one comes to the front again.
class Deck extends StatefulWidget {
  final List<Sub> subs; // the first one starts in front
  final double cardHeight;
  final Widget Function(Sub) face;
  final ValueChanged<Sub> onOpen;

  /// Sits below the pile, and under any card on its way past.
  final Widget? footer;
  const Deck(
      {super.key,
      required this.subs,
      required this.cardHeight,
      required this.face,
      required this.onOpen,
      this.footer});
  @override
  State<Deck> createState() => _DeckState();
}

class _DeckState extends State<Deck> with SingleTickerProviderStateMixin {
  static const _maxPeek = 5;
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  late List<String> _order = [for (final s in widget.subs) s.id];
  double _drag = 0;
  double _start = 0; // where the finger let go
  bool _moving = false; // the front card is on its way to the back
  bool _springing = false; // or returning to its place

  @override
  void didUpdateWidget(Deck old) {
    super.didUpdateWidget(old);
    // Keep the pile as the user left it. New cards go in front.
    final now = {for (final s in widget.subs) s.id};
    _order = [
      for (final s in widget.subs)
        if (!_order.contains(s.id)) s.id,
      for (final id in _order)
        if (now.contains(id)) id,
    ];
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _busy => _moving || _springing;

  void _rotate() => _order = [..._order.skip(1), _order.first];

  Future<void> _sendBack() async {
    if (_busy || _order.length < 2) return;
    HapticFeedback.lightImpact();
    if (still(context)) {
      setState(() {
        _rotate();
        _drag = 0;
      });
      return;
    }
    _start = _drag;
    setState(() => _moving = true);
    await _c.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _moving = false;
      _drag = 0;
      if (_order.length > 1) _rotate();
    });
  }

  Future<void> _bringForward() async {
    if (_busy || _order.length < 2) return;
    HapticFeedback.lightImpact();
    setState(() {
      _order = [_order.last, ..._order.take(_order.length - 1)];
      _drag = 0;
      _start = 0;
      _moving = !still(context);
    });
    if (!_moving) return;
    await _c.reverse(from: 1);
    if (mounted) setState(() => _moving = false);
  }

  Future<void> _spring() async {
    if (_drag == 0) return;
    if (still(context)) {
      setState(() => _drag = 0);
      return;
    }
    _start = _drag;
    setState(() => _springing = true);
    await _c.animateTo(1, duration: const Duration(milliseconds: 260));
    if (!mounted) return;
    _c.value = 0;
    setState(() {
      _springing = false;
      _drag = 0;
    });
  }

  void _end(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (_drag > 90 || (_drag > 12 && v > 450)) {
      _sendBack();
    } else if (_drag < -24 || v < -450) {
      _bringForward();
    } else {
      _spring();
    }
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final s in widget.subs) s.id: s};
    final order = [
      for (final id in _order)
        if (byId[id] != null) byId[id]!,
    ];
    final n = order.length, h = widget.cardHeight;
    if (n == 0) return const SizedBox.shrink();
    final peek = math.min(n - 1, _maxPeek);
    final k = h / 196;
    final strip = peek == 0 ? 0.0 : math.min(68.0, 272.0 / peek) * k;

    // depth 0 is the front card, at the bottom of the pile.
    double topAt(double depth) => (peek - depth.clamp(0, peek)) * strip;
    double scaleAt(double depth) => 1 - 0.022 * depth.clamp(0, peek);

    return Semantics(
      customSemanticsActions: n < 2
          ? null
          : {
              CustomSemanticsAction(label: 'Send the front card to the back'): _sendBack,
              CustomSemanticsAction(label: 'Bring the last card to the front'): _bringForward,
            },
      child: Stack(clipBehavior: Clip.none, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: peek * strip + h),
          if (widget.footer != null) widget.footer!,
        ]),
        Positioned.fill(
          child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = _c.value;
            // How far the rest of the pile has stepped forward.
            double step = (_drag / 260).clamp(0, 0.6).toDouble();
            double frontTop = topAt(0) + (_drag > 0 ? _drag : _drag * 0.25), frontScale = 1;
            var behind = false;
            if (_springing) {
              final e = 1 - Curves.easeOutCubic.transform(v);
              step *= e;
              frontTop = topAt(0) + (_start > 0 ? _start : _start * 0.25) * e;
            } else if (_moving) {
              final from = (_start / 260).clamp(0, 0.6).toDouble();
              step = from + (1 - from) * Curves.easeInOutCubic.transform(v);
              final out = topAt(0) + math.max(_start, h * 0.86);
              const turn = 0.42;
              if (v < turn) {
                frontTop = topAt(0) +
                    math.max(0, _start) +
                    (out - topAt(0) - math.max(0, _start)) * Curves.easeOut.transform(v / turn);
              } else {
                // Now underneath, sliding up to the back of the pile.
                behind = true;
                final e = Curves.easeInOutCubic.transform((v - turn) / (1 - turn));
                final last = (n - 1).toDouble();
                frontTop = out + (topAt(last) - out) * e;
                frontScale = 1 + (scaleAt(last) - 1) * e;
              }
            }

            Widget place(int i) {
              final s = order[i];
              final depth = i == 0 ? 0.0 : i - step;
              final top = i == 0 ? frontTop : topAt(depth);
              final scale = i == 0 ? frontScale : scaleAt(depth);
              return Positioned(
                key: ValueKey(s.id),
                top: top,
                left: 0,
                right: 0,
                height: h,
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onVerticalDragUpdate: i > 0 || n < 2 || _busy
                        ? null
                        : (d) => setState(() => _drag += d.primaryDelta ?? 0),
                    onVerticalDragEnd: i > 0 || n < 2 || _busy ? null : _end,
                    onVerticalDragCancel: i > 0 || n < 2 || _busy ? null : _spring,
                    child: Press(
                      label: '${s.name}, ${store.fmt(s.amount)} ${s.cycleText}',
                      onTap: _busy ? null : () => widget.onOpen(s),
                      child: widget.face(s),
                    ),
                  ),
                ),
              );
            }

            return Stack(clipBehavior: Clip.none, children: [
              if (behind) place(0),
              for (var i = n - 1; i >= 1; i--) place(i),
              if (!behind) place(0),
            ]);
          },
        ),
        ),
      ]),
    );
  }
}
