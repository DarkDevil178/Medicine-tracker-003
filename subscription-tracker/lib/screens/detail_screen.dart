import 'package:flutter/material.dart';

import '../engine.dart';
import '../icons.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'edit_screen.dart';
import 'wallet_screen.dart' show CardFace;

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
        final before = ([...s.remind]..sort())
            .map((n) => n == 0 ? 'On the day' : n == 1 ? '1 day before' : '$n days before')
            .join(', ');
        final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
        final when = whenText(s.nextDue);

        Widget stat(String label, String value, {bool lead = false}) => Expanded(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: lead ? p.accentSoft : p.surface, borderRadius: BorderRadius.circular(rCard)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: TextStyle(fontSize: 14, color: p.mute)),
                  const SizedBox(height: 6),
                  SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(31), child: Figure(value, size: 27)),
                ]),
              ),
            );
        Widget fact(IconData i, String k, String v) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              child: Row(children: [
                Icon(i, size: 22, color: p.mute),
                const SizedBox(width: 14),
                Text(k, style: TextStyle(fontSize: 15.5, color: p.mute)),
                const SizedBox(width: 14),
                Expanded(
                    child: Text(v,
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600))),
              ]),
            );

        return Scaffold(
          body: PlainPage(
            title: '',
            bottom: 32,
            leading: const BackBtn(),
            trailing: Row(children: [
              RoundBtn(Ph.pencilSimple, 'Edit', () => Navigator.push(context, to<void>(EditScreen(sub: s)))),
              const SizedBox(width: 8),
              RoundBtn(Ph.trash, 'Delete', () async {
                final ok = await confirm(
                    context,
                    'Delete ${s.name}?',
                    'Its payment history goes too, and this cannot be undone. '
                        'To keep the history, mark it as cancelled instead.',
                    'Delete');
                if (!ok || !context.mounted) return;
                Navigator.pop(context);
                store.remove(s);
              }),
            ]),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Hero(
                  tag: 'card$id',
                  child: Material(
                    type: MaterialType.transparency,
                    child: CardFace(s, amount: store.fmt(s.amount), height: 196 * scale),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(children: [
                  stat(s.active ? 'In 20 years' : 'Avoided in 20 years', store.big(future), lead: true),
                  const SizedBox(width: 10),
                  s.active
                      ? stat('Paid so far', store.fmt(sum(false)))
                      : stat('Saved so far', store.fmt(sum(true))),
                ]),
              ),
              Block([
                if (s.active)
                  fact(s.trial ? Ph.hourglassMedium : Ph.calendarBlank,
                      s.trial ? 'Free trial ends' : 'Next deduction',
                      when == niceDate(s.nextDue) ? when : '$when, ${niceDate(s.nextDue)}')
                else
                  fact(s.status == SubStatus.paused ? Ph.pause : Ph.prohibit,
                      s.status == SubStatus.paused ? 'Paused since' : 'Cancelled on',
                      niceDate(s.statusSince ?? today)),
                if (s.active) fact(Ph.bell, 'Reminder', before.isEmpty ? 'Off' : before),
                if (s.payWith.isNotEmpty) fact(Ph.creditCard, 'Paid with', s.payWith),
                fact(categoryIcons[s.category] ?? Ph.squaresFour, 'Category', s.category),
                if (!s.active && sum(false) > 0) fact(Ph.receipt, 'Paid before that', store.fmt(sum(false))),
                if (s.active && sum(true) > 0)
                  fact(Ph.piggyBank, 'Saved while paused', store.fmt(sum(true))),
              ]),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: s.active
                    ? Row(children: [
                        Expanded(
                          child: Ghost('Pause', icon: Ph.pause, onTap: () {
                            store.setStatus(s, SubStatus.paused);
                            toast(context, '${s.name} paused. Reminders are off');
                          }),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Ghost('I cancelled it', onTap: () async {
                            final ok = await confirm(
                                context,
                                'Mark ${s.name} as cancelled?',
                                'This app only keeps track. Cancel it with ${s.name} too, '
                                    'or you will still be charged.',
                                'Mark cancelled');
                            if (ok) store.setStatus(s, SubStatus.cancelled);
                          }),
                        ),
                      ])
                    : Cta('Start again', icon: Ph.play, onTap: () {
                        store.setStatus(s, SubStatus.active);
                        toast(context, '${s.name} is active. Next deduction ${niceDate(s.nextDue)}');
                      }),
              ),
              if (mine.isNotEmpty) ...[
                const Title2('History'),
                Block([
                  for (final e in mine.take(60))
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                      child: Row(children: [
                        Expanded(
                            child: Text(niceDate(e.date), style: TextStyle(fontSize: 15.5, color: p.mute))),
                        Text(e.saved ? '${store.fmt(e.amount)} saved' : store.fmt(e.amount),
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                fontFeatures: figures,
                                color: e.saved ? p.goodInk : p.ink)),
                      ]),
                    ),
                ]),
              ],
            ],
          ),
        );
      });
}
