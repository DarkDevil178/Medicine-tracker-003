import 'package:flutter/material.dart';

import '../engine.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'detail_screen.dart';

const categoryIcons = <String, IconData>{
  'Entertainment': Icons.movie_outlined,
  'Music': Icons.music_note_rounded,
  'Phone and internet': Icons.wifi_rounded,
  'Software': Icons.cloud_outlined,
  'Fitness': Icons.fitness_center_rounded,
  'News and learning': Icons.menu_book_rounded,
  'Shopping': Icons.shopping_bag_outlined,
  'Home': Icons.home_outlined,
  'Insurance': Icons.shield_outlined,
  'Other': Icons.category_outlined,
};

class SubsScreen extends StatefulWidget {
  const SubsScreen({super.key});
  @override
  State<SubsScreen> createState() => _SubsScreenState();
}

class _SubsScreenState extends State<SubsScreen> {
  SubStatus _show = SubStatus.active;

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        final list = store.subs.where((s) => s.status == _show).toList()
          ..sort((a, b) => b.perMonth.compareTo(a.perMonth));
        double sum(Iterable<Sub> l) => l.fold(0, (a, s) => a + s.perMonth);
        final groups = <String, List<Sub>>{};
        for (final s in list) {
          (groups[s.category] ??= []).add(s);
        }
        final names = groups.keys.toList()
          ..sort((a, b) => sum(groups[b]!).compareTo(sum(groups[a]!)));
        var i = 0;

        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 110), children: [
            const PageTitle('Subscriptions'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<SubStatus>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: SubStatus.active, label: _Seg('Active')),
                  ButtonSegment(value: SubStatus.paused, label: _Seg('Paused')),
                  ButtonSegment(value: SubStatus.cancelled, label: _Seg('Cancelled')),
                ],
                selected: {_show},
                onSelectionChanged: (s) => setState(() => _show = s.first),
              ),
            ),
            if (_show == SubStatus.active && list.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(
                      child: StatTile(
                          color: p.accent,
                          icon: Icons.calendar_month_rounded,
                          value: store.big(store.perMonth),
                          label: 'A month',
                          sub: 'on average'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatTile(
                          color: p.sub(0),
                          icon: Icons.event_repeat_rounded,
                          value: store.big(store.perMonth * 12),
                          label: 'A year',
                          sub: '${list.length} active'),
                    ),
                  ]),
                ),
              ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: GlassCard(
                  child: Row(children: [
                    IconBubble(
                        icon: _show == SubStatus.active
                            ? Icons.add_card_rounded
                            : Icons.pause_circle_outline_rounded),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                          switch (_show) {
                            SubStatus.active => 'Tap + to enter your first subscription.',
                            SubStatus.paused => 'Nothing paused. Open a subscription to pause it.',
                            SubStatus.cancelled =>
                              'Nothing cancelled yet. What you cancel shows here with the money saved.',
                          },
                          style: const TextStyle(
                              fontSize: 15, height: 1.4, fontWeight: FontWeight.w600)),
                    ),
                  ]),
                ),
              ),
            for (final c in names) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(children: [
                  Icon(categoryIcons[c] ?? Icons.category_outlined, size: 20, color: p.mute),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(c,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                  ),
                  if (_show == SubStatus.active) CountBadge('${store.big(sum(groups[c]!))} a month'),
                ]),
              ),
              for (final s in groups[c]!)
                FadeSlideIn(
                  index: i++,
                  child: SubCard(s,
                      full: s.active,
                      tag: s.trial
                          ? Tag('Free trial', color: p.warn, icon: Icons.hourglass_bottom_rounded)
                          : null,
                      detail: s.active
                          ? (s.trial ? 'First charge ' : 'Next ') + _when(s.nextDue)
                          : '${s.status == SubStatus.paused ? 'Paused since' : 'Cancelled'} '
                              '${niceDate(s.statusSince ?? today)}, saved ${store.fmt(_saved(s))}',
                      amount: store.fmt(s.amount),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute<void>(builder: (_) => DetailScreen(id: s.id)))),
                ),
            ],
          ]),
        );
      });

  double _saved(Sub s) =>
      store.log.where((e) => e.subId == s.id && e.saved).fold(0, (a, e) => a + e.amount);

  String _when(DateTime d) {
    final n = d.difference(today).inDays;
    return n == 0 ? 'today' : n == 1 ? 'tomorrow' : 'in $n days';
  }
}

class _Seg extends StatelessWidget {
  final String t;
  const _Seg(this.t);
  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, child: Text(t));
}
