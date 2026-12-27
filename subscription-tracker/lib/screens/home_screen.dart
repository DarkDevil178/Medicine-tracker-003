import 'package:flutter/material.dart';

import '../engine.dart';
import '../graph.dart';
import '../icons.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'detail_screen.dart';
import 'edit_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<int> openTab;
  const HomeScreen({super.key, required this.openTab});

  @override
  Widget build(BuildContext context) => Live((context) {
        final t = today;
        final from = day(t.year, t.month, 1), to0 = addMonths(from, 1);
        final paid = store.paidBetween(from, to0);
        final left = store.upcoming(t, to0);
        final paidSum = paid.fold<double>(0, (a, e) => a + e.amount);
        final leftSum = left.fold<double>(0, (a, e) => a + e.$1.amount);
        final empty = store.subs.isEmpty;
        void open(Sub s) => Navigator.push(context, to<void>(DetailScreen(id: s.id)));

        final header = Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(greeting(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, letterSpacing: -0.3)),
              ),
              RoundBtn(Ph.gearSix, 'Settings',
                  () => Navigator.push(context, to<void>(const SettingsScreen())),
                  onSky: true),
            ]),
            if (empty) ...[
              const SizedBox(height: 48),
              const Text('What do you pay for every month?',
                  style: TextStyle(
                      fontSize: 42, height: 1.06, fontWeight: FontWeight.w600, letterSpacing: -1.9)),
              const SizedBox(height: 14),
              Text('Add the first one. It takes about ten seconds.',
                  style:
                      TextStyle(fontSize: 17, height: 1.45, color: Pal.white.withValues(alpha: 0.86))),
              const SizedBox(height: 90),
            ] else ...[
              const SizedBox(height: 38),
              Text('Left to pay in ${monthNames[t.month - 1]}',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500, color: Pal.white.withValues(alpha: 0.86))),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Rolling(leftSum, store.fmt, size: 72, color: Pal.white),
              ),
              const SizedBox(height: 6),
              Text('${store.fmt(paidSum)} of ${store.fmt(paidSum + leftSum)} already deducted',
                  style: TextStyle(fontSize: 15, color: Pal.white.withValues(alpha: 0.86))),
              const SizedBox(height: 26),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Press(
                  label: 'This month day by day, ${left.length} payments to come. Opens the calendar',
                  onTap: () => openTab(1),
                  child: Container(
                    height: 122,
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06161D).withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(rCard),
                      border: Border.all(color: Pal.white.withValues(alpha: 0.12)),
                    ),
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: MonthLine([
                        for (final e in paid)
                          (e.date.day, e.amount, store.byId(e.subId)?.color ?? -1, true),
                        for (final (s, d) in left) (d.day, s.amount, s.color, false),
                      ], daysInMonth(t.year, t.month), t.day),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 26),
            ],
          ]),
        );

        return SkyPage(
          skyHeight: 470,
          header: header,
          sheet: empty ? _empty(context) : _content(context, open),
        );
      });

  List<Widget> _empty(BuildContext context) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
          child: Column(children: [
            Cta('Add a subscription',
                icon: Ph.plus, onTap: () => Navigator.push(context, to<void>(const EditScreen()))),
            const SizedBox(height: 12),
            Ghost('Look around with examples', onTap: store.loadExamples),
          ]),
        ),
      ];

  List<Widget> _content(BuildContext context, void Function(Sub) open) {
    final p = Pal.of(context);
    final t = today;
    final trials = store.active.where((s) => s.trial).toList()
      ..sort((a, b) => a.nextDue.compareTo(b.nextDue));
    final next = store
        .upcoming(t, t.add(const Duration(days: 400)))
        .where((e) => !(e.$1.trial && e.$2 == e.$1.nextDue))
        .take(4)
        .toList();
    final proj = store.projection();
    final cats = <String, double>{};
    for (final s in store.active) {
      cats[s.category] = (cats[s.category] ?? 0) + s.perMonth;
    }
    final catList = cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return [
      if (trials.isNotEmpty) ...[
        const Title2('Free trials ending'),
        Block([
          for (final s in trials)
            PayRow(s,
                detail: 'Charged ${_soon(s.nextDue)} unless you cancel',
                detailColor: p.warnInk,
                amount: store.fmt(s.amount),
                onTap: () => open(s)),
        ]),
      ],
      if (next.isNotEmpty) ...[
        Title2('Next up', action: 'Calendar', onAction: () => openTab(1)),
        Block([
          for (final (s, d) in next)
            PayRow(s,
                detail: s.payWith.isEmpty ? whenText(d) : '${whenText(d)}, ${s.payWith}',
                amount: store.fmt(s.amount),
                onTap: () => open(s)),
        ]),
      ],
      if (proj.total.last > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
          child: Press(
            onTap: () => openTab(2),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(rCard),
              child: CustomPaint(
                painter: SkyPainter(p.mood),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('By ${t.year + 20} you will have paid',
                          style: TextStyle(fontSize: 15, color: Pal.white.withValues(alpha: 0.86))),
                      const SizedBox(height: 4),
                      Figure(store.big(proj.total.last), size: 42, color: Pal.white),
                    ]),
                  ),
                  SizedBox(
                    height: 128,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: StackPainter(
                          layers: foldLayers(proj.layers), symbol: store.symbol, //
                          startYear: t.year, max: proj.total.last, axes: false),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      if (catList.length > 1) ...[
        const Title2('Where it goes each month'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LayoutBuilder(builder: (context, box) {
            final shown = catList.take(4).toList();
            final w = (box.maxWidth - 10) / 2;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final (i, e) in shown.indexed)
                Container(
                  // An odd last tile takes the full width, so no gap is left.
                  width: shown.length.isOdd && i == 0 ? box.maxWidth : w,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: i == 0 ? p.accentSoft : p.surface,
                      borderRadius: BorderRadius.circular(rCard)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(categoryIcons[e.key] ?? Ph.squaresFour,
                        size: 26, color: i == 0 ? p.accentInk : p.mute),
                    const SizedBox(height: 18),
                    Figure(store.big(e.value), size: 25),
                    const SizedBox(height: 3),
                    Text(e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: p.mute)),
                  ]),
                ),
            ]);
          }),
        ),
      ],
    ];
  }

  String _soon(DateTime d) {
    final w = whenText(d);
    return w == niceDate(d) ? 'on $w' : w.toLowerCase();
  }
}
