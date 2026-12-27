import 'package:flutter/material.dart';

import '../engine.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'edit_screen.dart';

class DetailScreen extends StatelessWidget {
  final String id;
  const DetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) => Live((context) {
        final s = store.byId(id);
        if (s == null) return const Scaffold();
        final p = Pal.of(context);
        final mine = store.log.where((e) => e.subId == id).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
        double sum(bool saved) =>
            mine.where((e) => e.saved == saved).fold(0, (a, e) => a + e.amount);
        final future = store.projection(only: [s]).total.last;
        final reminders = ([...s.remind]..sort())
            .map((n) => n == 0 ? 'same day' : n == 1 ? '1 day' : '$n days')
            .join(', ');

        Widget fact(String k, String v) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Text(k, style: TextStyle(fontSize: 15, color: p.mute)),
                const SizedBox(width: 16),
                Expanded(
                    child: Text(v,
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
              ]),
            );

        return Scaffold(
          appBar: AppBar(actions: [
            IconButton(
                tooltip: 'Edit',
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute<void>(builder: (_) => EditScreen(sub: s))),
                icon: const Icon(Icons.edit_outlined)),
            IconButton(
                tooltip: 'Delete',
                onPressed: () async {
                  final ok = await confirm(
                      context,
                      'Delete ${s.name}?',
                      'Its payment history goes too, and this cannot be undone. '
                          'To keep the history, cancel it instead.',
                      'Delete');
                  if (!ok || !context.mounted) return;
                  Navigator.pop(context);
                  store.remove(s);
                },
                icon: const Icon(Icons.delete_outline_rounded)),
            const SizedBox(width: 4),
          ]),
          body: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Row(children: [
                Mono(s, size: 60),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text('${store.fmt(s.amount)} ${s.cycleText}',
                        style: TextStyle(fontSize: 16, color: p.mute)),
                  ]),
                ),
              ]),
            ),
            Rows([
              if (s.active)
                fact(s.trial ? 'Free trial ends' : 'Next deduction', whenText(s.nextDue))
              else
                fact(s.status == SubStatus.paused ? 'Paused since' : 'Cancelled on',
                    niceDate(s.statusSince ?? today)),
              fact(s.active ? 'In 20 years' : 'Would cost in 20 years', store.big(future)),
              if (sum(false) > 0) fact('Paid since you added it', store.fmt(sum(false))),
              if (!s.active || sum(true) > 0) fact('Saved by stopping', store.fmt(sum(true))),
              if (s.payWith.isNotEmpty) fact('Paid with', s.payWith),
              fact('Category', s.category),
              if (s.active) fact('Reminder', reminders.isEmpty ? 'Off' : '$reminders before'.replaceFirst('same day before', 'same day')),
            ], indent: 16),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: s.active
                  ? Row(children: [
                      Expanded(
                          child: OutlinedButton(
                              onPressed: () {
                                store.setStatus(s, SubStatus.paused);
                                toast(context, '${s.name} paused. Reminders are off');
                              },
                              child: const Text('Pause'))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: OutlinedButton(
                              onPressed: () async {
                                final ok = await confirm(
                                    context,
                                    'Mark ${s.name} as cancelled?',
                                    'This app only keeps track. Make sure you also cancel it with '
                                        '${s.name} itself, or you will still be charged.',
                                    'Mark cancelled');
                                if (ok) store.setStatus(s, SubStatus.cancelled);
                              },
                              child: const Text('I cancelled it'))),
                    ])
                  : FilledButton(
                      onPressed: () {
                        store.setStatus(s, SubStatus.active);
                        toast(context, '${s.name} is active. Next deduction ${niceDate(s.nextDue)}');
                      },
                      child: const Text('Start again')),
            ),
            if (mine.isNotEmpty) ...[
              const Heading('History'),
              Rows([
                for (final e in mine.take(60))
                  fact(niceDate(e.date), e.saved ? '${store.fmt(e.amount)} saved' : store.fmt(e.amount)),
              ], indent: 16),
            ],
          ]),
        );
      });
}
