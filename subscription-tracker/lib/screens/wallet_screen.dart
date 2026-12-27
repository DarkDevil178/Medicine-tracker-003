import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine.dart';
import '../icons.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'detail_screen.dart';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// A subscription as a card in its own colour.
class CardFace extends StatelessWidget {
  final Sub sub;
  final String amount;
  final double height;

  /// Replaces the days left, for a card that has no date yet.
  final String? when;
  const CardFace(this.sub, {super.key, required this.amount, this.height = 196, this.when});

  @override
  Widget build(BuildContext context) {
    final c = sub.active ? Pal.sub(sub.color) : Pal.rest;
    final fg = onSeries(c);
    final n = sub.nextDue.difference(today).inDays;
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      decoration: BoxDecoration(
        gradient: cardGradient(c),
        borderRadius: BorderRadius.circular(rCard),
        border: Border.all(color: Pal.white.withValues(alpha: 0.28)),
        boxShadow: const [
          BoxShadow(color: Color(0x40061318), blurRadius: 18, offset: Offset(0, -4)),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: fg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(categoryIcons[sub.category] ?? Ph.squaresFour, size: 25, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Text(sub.name.isEmpty ? 'Name' : sub.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, letterSpacing: -0.5)),
            ),
            const SizedBox(width: 12),
            Text(amount,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.6, fontFeatures: figures)),
          ]),
          const Spacer(),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    !sub.active
                        ? (sub.status == SubStatus.paused ? 'Paused' : 'Cancelled')
                        : sub.trial
                            ? 'Free trial, then ${sub.rhythm}'
                            : _cap(sub.rhythm),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                if (sub.payWith.isNotEmpty)
                  Text(sub.payWith,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              ]),
            ),
            if (sub.active)
              Text(when ?? (n == 0 ? 'Today' : n == 1 ? 'Tomorrow' : '$n days'),
                  style: const TextStyle(
                      fontSize: 26, height: 1.1, fontWeight: FontWeight.w600, letterSpacing: -1)),
          ]),
        ]),
      ),
    );
  }
}

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  SubStatus _show = SubStatus.active;

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        final list = store.subs.where((s) => s.status == _show).toList()
          ..sort((a, b) => b.perMonth.compareTo(a.perMonth));
        final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
        final h = 196.0 * scale, strip = 70.0 * scale;

        return PlainPage(title: 'Wallet', children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
            child: Text(
                '${store.big(store.perMonth)} a month, ${store.big(store.perMonth * 12)} a year',
                style: TextStyle(fontSize: 17, height: 1.35, color: p.mute)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: Pick<SubStatus>(
              options: const [
                (SubStatus.active, 'Active'),
                (SubStatus.paused, 'Paused'),
                (SubStatus.cancelled, 'Cancelled'),
              ],
              selected: (s) => s == _show,
              onTap: (s) => setState(() => _show = s),
            ),
          ),
          if (list.isEmpty)
            EmptyNote(
                _show == SubStatus.active ? Ph.wallet : _show == SubStatus.paused ? Ph.pause : Ph.prohibit,
                switch (_show) {
                  SubStatus.active => 'Your cards show up here. Tap the plus button to add one.',
                  SubStatus.paused => 'Nothing is paused. Open a card to pause it.',
                  SubStatus.cancelled =>
                    'Nothing is cancelled. When you cancel one, it moves here and shows the money you save.',
                }),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(children: [
              for (final (i, s) in list.indexed)
                TweenAnimationBuilder<double>(
                  key: ValueKey('${_show.name}${s.id}'),
                  // Cards deal out from the top of the stack.
                  tween: Tween(begin: still(context) ? 1 : 0, end: 1),
                  duration: Duration(milliseconds: 420 + 45 * i.clamp(0, 8)),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, child) =>
                      Transform.translate(offset: Offset(0, -60 * i.clamp(0, 6) * (1 - v)), child: child),
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: i == list.length - 1 ? 1 : strip / h,
                    child: Press(
                      label: '${s.name}, ${store.fmt(s.amount)} ${s.cycleText}',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.push(context, to<void>(DetailScreen(id: s.id)));
                      },
                      child: Hero(
                        tag: 'card${s.id}',
                        child: Material(
                          type: MaterialType.transparency,
                          child: CardFace(s, amount: store.fmt(s.amount), height: h),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ]);
      });
}
