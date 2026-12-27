import 'package:flutter/material.dart';

import '../engine.dart';
import '../store.dart';
import '../strata.dart';
import '../theme.dart';
import '../ui.dart';
import 'detail_screen.dart';
import 'edit_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback openFuture;
  const HomeScreen({super.key, required this.openFuture});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime? _picked; // null means today
  DateTime get _day => _picked ?? today;

  void _go(DateTime d) => setState(() => _picked = d == today ? null : d);

  void _open(Sub s) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DetailScreen(id: s.id)));

  void _add() => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EditScreen()));

  @override
  Widget build(BuildContext context) => Live((context) {
        if (store.subs.isEmpty) return _empty(context);
        final t = today;
        final trials = store.active.where((s) => s.trial).toList()
          ..sort((a, b) => a.nextDue.compareTo(b.nextDue));
        final next = store.upcoming(t, t.add(const Duration(days: 400)));
        final proj = store.projection();

        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 110), children: [
            _header(context),
            _weekStrip(context),
            if (_picked != null)
              ..._dayList(context)
            else ...[
              FadeSlideIn(child: _hero(context, next.isEmpty ? null : next.first)),
              if (trials.isNotEmpty) FadeSlideIn(index: 1, child: _trials(context, trials)),
              if (proj.total.last > 0) FadeSlideIn(index: 2, child: _future(context, proj)),
              if (next.length > 1) ...[
                const SectionHeader('Coming up'),
                for (final (i, (s, d)) in next.skip(1).take(5).indexed)
                  FadeSlideIn(
                    index: i + 3,
                    child: SubCard(s,
                        detail: s.payWith.isEmpty ? whenText(d) : '${whenText(d)}, ${s.payWith}',
                        amount: store.fmt(s.amount),
                        onTap: () => _open(s)),
                  ),
              ],
            ],
          ]),
        );
      });

  Widget _header(BuildContext context) {
    final p = Pal.of(context);
    final h = clock().hour;
    final n = store.active.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 6),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
          child: Icon(Icons.stacked_line_chart_rounded, color: p.a.onAccent, size: 25),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening',
                style: TextStyle(color: p.mute, fontWeight: FontWeight.w600, fontSize: 14)),
            BigFigure(n == 1 ? '1 subscription' : '$n subscriptions', size: 24),
          ]),
        ),
        const SizedBox(width: 10),
        GlassIconButton(
          icon: Icons.tune_rounded,
          tooltip: 'Settings',
          onTap: () => Navigator.push(
              context, MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
        ),
      ]),
    );
  }

  Widget _weekStrip(BuildContext context) {
    final p = Pal.of(context);
    final monday = _day.subtract(Duration(days: _day.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final label = monday.month == sunday.month
        ? '${monthNames[monday.month - 1]} ${monday.year}'
        : '${monthShort(monday.month)} to ${monthShort(sunday.month)} ${sunday.year}';
    final end = monday.add(const Duration(days: 7));
    final due = <DateTime, List<Sub>>{};
    for (final (s, d) in store.upcoming(monday, end)) {
      (due[d] ??= []).add(s);
    }
    for (final e in store.paidBetween(monday, end)) {
      final s = store.byId(e.subId);
      if (s != null) (due[e.date] ??= []).add(s);
    }
    Widget arrow(IconData i, String tip, int by) => IconButton(
        tooltip: tip,
        visualDensity: VisualDensity.compact,
        onPressed: () => _go(_day.add(Duration(days: by))),
        icon: Icon(i, size: 24));

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.only(left: 10),
          child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(children: [
            Expanded(
                child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
            if (_picked != null)
              TextButton(onPressed: () => setState(() => _picked = null), child: const Text('Today')),
            arrow(Icons.chevron_left_rounded, 'Previous week', -7),
            arrow(Icons.chevron_right_rounded, 'Next week', 7),
          ]),
          ),
        ),
        GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 200) _go(_day.add(Duration(days: v < 0 ? 7 : -7)));
          },
          child: Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(child: _dayCell(p, monday.add(Duration(days: i)), due)),
          ]),
        ),
      ]),
    );
  }

  Widget _dayCell(Pal p, DateTime d, Map<DateTime, List<Sub>> due) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final sel = d == _day, now = d == today;
    final subs = due[d] ?? const <Sub>[];
    final fg = sel ? p.a.onAccent : p.ink;
    return Semantics(
      button: true,
      selected: sel,
      label: '${names[d.weekday - 1]} ${d.day}, '
          '${subs.isEmpty ? 'nothing due' : subs.map((s) => s.name).join(', ')}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _go(d),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: sel ? p.accent : p.accent.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: now && !sel ? p.accent.withValues(alpha: 0.6) : Colors.transparent, width: 1.5),
          ),
          child: Column(children: [
            Text(names[d.weekday - 1],
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: sel ? fg.withValues(alpha: 0.85) : p.mute)),
            const SizedBox(height: 4),
            Text('${d.day}',
                textScaler: TextScaler.noScaling,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: fg)),
            const SizedBox(height: 5),
            SizedBox(height: 6, child: Dots(subs, plain: sel ? fg : null)),
          ]),
        ),
      ),
    );
  }

  List<Widget> _dayList(BuildContext context) {
    final p = Pal.of(context);
    final d = _day, end = d.add(const Duration(days: 1));
    final paid = store.paidBetween(d, end);
    final due = store.upcoming(d, end);
    return [
      SectionHeader(d.year == today.year
          ? '${d.day} ${monthNames[d.month - 1]}'
          : '${d.day} ${monthNames[d.month - 1]} ${d.year}'),
      if (paid.isEmpty && due.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GlassCard(
            child: Row(children: [
              IconBubble(icon: Icons.savings_outlined, color: p.good),
              const SizedBox(width: 14),
              const Expanded(
                  child: Text('Nothing is deducted on this day.',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      for (final e in paid)
        if (store.byId(e.subId) case final Sub s)
          SubCard(s, detail: 'Deducted', amount: store.fmt(e.amount), onTap: () => _open(s)),
      for (final (s, _) in due)
        SubCard(s,
            detail: s.payWith.isEmpty ? whenText(d) : '${whenText(d)}, ${s.payWith}',
            tag: s.trial && d == s.nextDue ? Tag('Free trial ends', color: p.warn) : null,
            amount: store.fmt(s.amount),
            onTap: () => _open(s)),
    ];
  }

  Widget _hero(BuildContext context, (Sub, DateTime)? next) {
    final p = Pal.of(context);
    final t = today;
    final from = day(t.year, t.month, 1), to = addMonths(from, 1);
    final paid = store.paidBetween(from, to);
    final left = store.upcoming(t, to);
    final paidSum = paid.fold<double>(0, (a, e) => a + e.amount);
    final leftSum = left.fold<double>(0, (a, e) => a + e.$1.amount);
    final all = paidSum + leftSum;
    final done = all <= 0 ? 0.0 : paidSum / all;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Left to pay in ${monthNames[t.month - 1]}',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.mute)),
                const SizedBox(height: 6),
                BigFigure(store.fmt(leftSum), size: 42),
                const SizedBox(height: 4),
                Text('${store.fmt(paidSum)} of ${store.fmt(all)} deducted',
                    style: TextStyle(fontSize: 13.5, color: p.mute)),
              ]),
            ),
            const SizedBox(width: 14),
            ProgressRing(
              value: done,
              size: 84,
              stroke: 9,
              child: Text('${(done * 100).round()}%',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 18),
          MonthBar([
            for (final e in paid) (store.byId(e.subId)?.color ?? -1, e.amount, true),
            for (final (s, _) in left) (s.color, s.amount, false),
          ]),
          if (next != null) ...[
            const SizedBox(height: 18),
            Pressable(
              child: Material(
                color: Color.alphaBlend(p.accentSoft, p.surface),
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _open(next.$1),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(Icons.schedule_rounded, size: 18, color: inkAccent(p.a)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text('Next payment',
                              style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700, color: inkAccent(p.a))),
                        ),
                        Text(whenText(next.$2),
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Mono(next.$1, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(next.$1.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            if (next.$1.payWith.isNotEmpty)
                              Text(next.$1.payWith, style: TextStyle(fontSize: 13.5, color: p.mute)),
                          ]),
                        ),
                        const SizedBox(width: 8),
                        Text(store.fmt(next.$1.amount),
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _trials(BuildContext context, List<Sub> trials) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: GlassCard(
        borderColor: p.warn.withValues(alpha: 0.5),
        onTap: () => _open(trials.first),
        child: Row(children: [
          IconBubble(icon: Icons.hourglass_bottom_rounded, color: p.warn),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(trials.length == 1 ? 'Free trial ending' : 'Free trials ending',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              for (final s in trials)
                Text('${s.name}: ${whenText(s.nextDue).toLowerCase()}, then ${store.fmt(s.amount)}',
                    style: TextStyle(fontSize: 13.5, height: 1.45, color: p.mute)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: p.mute),
        ]),
      ),
    );
  }

  Widget _future(BuildContext context, Projection proj) {
    final p = Pal.of(context);
    final goal = store.bestGoal(proj.total.last);
    final goalText = store.goalText(proj.total.last);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: GlassCard(
        padding: EdgeInsets.zero,
        onTap: widget.openFuture,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 14, 0),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('In 20 years',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.mute)),
                    const SizedBox(height: 2),
                    BigFigure(store.big(proj.total.last), size: 32),
                    if (goal != null) ...[
                      const SizedBox(height: 8),
                      Tag('Enough for a $goalText', color: p.accent, icon: goalIcons[goal.$1.icon]),
                    ],
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: p.mute),
              ]),
            ),
            SizedBox(
              height: 104,
              width: double.infinity,
              child: CustomPaint(
                painter: StrataPainter(
                    p: p, layers: foldLayers(proj.layers), symbol: store.symbol, //
                    startYear: today.year, max: proj.total.last, axes: false),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final p = Pal.of(context);
    return SafeArea(
      child: Column(children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 0),
            child: GlassIconButton(
              icon: Icons.tune_rounded,
              tooltip: 'Settings',
              onTap: () => Navigator.push(
                  context, MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration:
                      BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(24)),
                  child: Icon(Icons.stacked_line_chart_rounded, size: 38, color: inkAccent(p.a)),
                ),
                const SizedBox(height: 24),
                const Text('What do you pay for every month?',
                    style: TextStyle(
                        fontSize: 32, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -1)),
                const SizedBox(height: 12),
                Text(
                    'Add each subscription with its amount and date. You get a reminder before '
                    'every deduction, and a graph of what it adds up to in 20 years.',
                    style: TextStyle(fontSize: 16, height: 1.5, color: p.mute)),
                const SizedBox(height: 28),
                GradientButton(
                    label: 'Add your first subscription', icon: Icons.add_rounded, onPressed: _add),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 54,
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
}

/// Up to three dots in the subscriptions' colours.
class Dots extends StatelessWidget {
  final List<Sub> subs;
  final Color? plain;
  const Dots(this.subs, {super.key, this.plain});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (final s in subs.take(3))
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(color: plain ?? p.sub(s.color), shape: BoxShape.circle),
        ),
    ]);
  }
}
