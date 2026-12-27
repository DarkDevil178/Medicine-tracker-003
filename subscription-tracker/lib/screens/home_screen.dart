import 'package:flutter/material.dart';

import '../engine.dart';
import '../store.dart';
import '../strata.dart';
import '../theme.dart';
import '../ui.dart';
import 'detail_screen.dart';
import 'edit_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback openFuture;
  const HomeScreen({super.key, required this.openFuture});

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        final t = today;
        final from = day(t.year, t.month, 1), to = addMonths(from, 1);
        final paid = store.paidBetween(from, to);
        final left = store.upcoming(t, to);
        final paidSum = paid.fold<double>(0, (a, e) => a + e.amount);
        final leftSum = left.fold<double>(0, (a, e) => a + e.$1.amount);
        final trials = store.active.where((s) => s.trial).toList()
          ..sort((a, b) => a.nextDue.compareTo(b.nextDue));
        final next = store
            .upcoming(t, t.add(const Duration(days: 400)))
            .where((e) => !(e.$1.trial && e.$2 == e.$1.nextDue))
            .take(5)
            .toList();
        void open(Sub s) => Navigator.push(
            context, MaterialPageRoute<void>(builder: (_) => DetailScreen(id: s.id)));

        final header = Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
          child: Row(children: [
            Expanded(
              child: Text(monthNames[t.month - 1],
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
              icon: const Icon(Icons.settings_outlined),
            ),
          ]),
        );

        if (store.subs.isEmpty) {
          return SafeArea(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              header,
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 80),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('What do you pay for every month?',
                          style: TextStyle(
                              fontSize: 32, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
                      const SizedBox(height: 14),
                      Text(
                          'Add each subscription with its amount and date. You get a reminder before '
                          'every deduction, and a graph of what it adds up to in 20 years.',
                          style: TextStyle(fontSize: 16, height: 1.5, color: p.mute)),
                      const SizedBox(height: 26),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: () => Navigator.push(context,
                                MaterialPageRoute<void>(builder: (_) => const EditScreen())),
                            child: const Text('Add your first subscription')),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                            onPressed: store.loadExamples, child: const Text('Try it with examples')),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          );
        }

        final proj = store.projection();
        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 100), children: [
            header,
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                BigFigure(store.fmt(leftSum), size: 48),
                const SizedBox(height: 2),
                Text(leftSum > 0 ? 'still to be deducted this month' : 'left to pay this month',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 18),
                MonthBar([
                  for (final e in paid) (store.byId(e.subId)?.color ?? -1, e.amount, true),
                  for (final (s, _) in left) (s.color, s.amount, false),
                ]),
                const SizedBox(height: 10),
                Text('${store.fmt(paidSum)} of ${store.fmt(paidSum + leftSum)} already deducted',
                    style: TextStyle(fontSize: 14, color: p.mute)),
              ]),
            ),
            if (trials.isNotEmpty) ...[
              const Heading('Free trials ending'),
              Rows([
                for (final s in trials)
                  SubRow(s,
                      detail: '${whenText(s.nextDue)}. Cancel before then or it is charged.',
                      detailColor: p.warn,
                      amount: store.fmt(s.amount),
                      onTap: () => open(s)),
              ]),
            ],
            if (next.isNotEmpty) ...[
              const Heading('Coming up'),
              Rows([
                for (final (s, d) in next)
                  SubRow(s,
                      detail: s.payWith.isEmpty ? whenText(d) : '${whenText(d)}, ${s.payWith}',
                      amount: store.fmt(s.amount),
                      onTap: () => open(s)),
              ]),
            ],
            if (proj.total.last > 0) ...[
              const SizedBox(height: 28),
              Semantics(
                button: true,
                child: InkWell(
                  onTap: openFuture,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('In 20 years', style: TextStyle(fontSize: 15, color: p.mute)),
                            BigFigure(store.big(proj.total.last), size: 30),
                          ]),
                        ),
                        Icon(Icons.chevron_right_rounded, color: p.mute),
                      ]),
                    ),
                    SizedBox(
                      height: 110,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: StrataPainter(
                            p: p, layers: foldLayers(proj.layers), symbol: store.symbol, //
                            startYear: t.year, max: proj.total.last, axes: false),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ]),
        );
      });
}
