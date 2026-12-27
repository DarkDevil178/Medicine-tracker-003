import 'package:flutter/material.dart';

import '../engine.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'detail_screen.dart';

class SubsScreen extends StatelessWidget {
  const SubsScreen({super.key});

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        final groups = <String, List<Sub>>{};
        for (final s in store.active) {
          (groups[s.category] ??= []).add(s);
        }
        double sum(List<Sub> l) => l.fold(0, (a, s) => a + s.perMonth);
        final names = groups.keys.toList()
          ..sort((a, b) => sum(groups[b]!).compareTo(sum(groups[a]!)));
        for (final g in groups.values) {
          g.sort((a, b) => b.perMonth.compareTo(a.perMonth));
        }
        final stopped = store.subs.where((s) => !s.active).toList();
        void open(Sub s) => Navigator.push(
            context, MaterialPageRoute<void>(builder: (_) => DetailScreen(id: s.id)));

        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 100), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                BigFigure('${store.big(store.perMonth)} a month', size: 32),
                const SizedBox(height: 4),
                Text('${store.big(store.perMonth * 12)} a year, '
                    '${groups.values.fold(0, (a, l) => a + l.length)} active',
                    style: TextStyle(fontSize: 15, color: p.mute)),
              ]),
            ),
            if (store.subs.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Nothing here yet. Tap Add to enter your first subscription.',
                    style: TextStyle(fontSize: 15, color: p.mute)),
              ),
            for (final c in names) ...[
              Heading(c,
                  trailing: Text('${store.big(sum(groups[c]!))} a month',
                      style: TextStyle(fontSize: 14, color: p.mute))),
              Rows([
                for (final s in groups[c]!)
                  SubRow(s,
                      detail: s.trial
                          ? 'Free trial, first charge ${niceDate(s.nextDue)}'
                          : 'Next ${niceDate(s.nextDue)}, ${s.cycleText}',
                      amount: store.fmt(s.amount),
                      onTap: () => open(s)),
              ]),
            ],
            if (stopped.isNotEmpty) ...[
              const Heading('Paused and cancelled'),
              Rows([
                for (final s in stopped)
                  SubRow(s,
                      detail: s.status == SubStatus.paused
                          ? 'Paused since ${niceDate(s.statusSince ?? today)}'
                          : 'Cancelled ${niceDate(s.statusSince ?? today)}',
                      amount: store.fmt(s.amount),
                      onTap: () => open(s)),
              ]),
            ],
          ]),
        );
      });
}
