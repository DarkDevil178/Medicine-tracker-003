import 'package:flutter/material.dart';

import '../engine.dart';
import '../store.dart';
import '../strata.dart';
import '../theme.dart';
import '../ui.dart';
import 'share_screen.dart';

class FutureScreen extends StatefulWidget {
  const FutureScreen({super.key});
  @override
  State<FutureScreen> createState() => _FutureScreenState();
}

class _FutureScreenState extends State<FutureScreen> with SingleTickerProviderStateMixin {
  double _year = 20;
  final Set<String> _off = {};
  Goal? _goal;
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 480), value: 1);
  Map<String, double> _from = {};
  bool _grown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_grown) return;
    _grown = true;
    // The graph grows in once, when the page opens.
    if (!MediaQuery.of(context).disableAnimations) {
      _from = {for (final s in store.subs) s.id: 0};
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _factor(String id) {
    final to = _off.contains(id) ? 0.0 : 1.0;
    final from = _from[id] ?? to;
    return from + (to - from) * Curves.easeOutCubic.transform(_c.value);
  }

  void _toggle(String id) {
    final now = {for (final s in store.subs) s.id: _factor(s.id)};
    setState(() {
      _off.contains(id) ? _off.remove(id) : _off.add(id);
      _from = now;
    });
    if (MediaQuery.of(context).disableAnimations) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  void _drag(Offset at, double width) =>
      setState(() => _year = (at.dx / width * 20).round().clamp(1, 20).toDouble());

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        if (store.active.isEmpty) {
          return const SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Text(
                  'Add a subscription and this page shows what it costs you over the next 20 years.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, height: 1.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          );
        }
        _off.removeWhere((id) => store.byId(id)?.active != true);
        if (!store.goals.contains(_goal)) _goal = null;
        final all = store.projection();
        final kept = store.projection(only: store.active.where((s) => !_off.contains(s.id)));
        final y = _year.round();
        final total = kept.total[y];
        final saved = all.total[y] - total;
        final top = store.investOn ? (kept.invested.last > all.total.last ? kept.invested.last : all.total.last) : all.total.last;

        final best = store.bestGoal(total);
        final top1 = kept.layers.isEmpty ? null : kept.layers.first;

        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
            PageTitle('20 years', actions: [
              GlassIconButton(
                icon: Icons.ios_share_rounded,
                tooltip: 'Share as a picture',
                onTap: () => Navigator.push(context,
                    MaterialPageRoute<void>(builder: (_) => ShareScreen(projection: kept, year: y))),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GlassCard(
                padding: EdgeInsets.zero,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                          child: Text('By ${all.start.year + y} you will have paid',
                              style: TextStyle(
                                  fontSize: 14.5, color: p.mute, fontWeight: FontWeight.w600)),
                        ),
                        CountBadge(y == 1 ? '1 year' : '$y years', color: p.accent),
                      ]),
                      const SizedBox(height: 4),
                      BigFigure(store.big(total), size: 44),
                      if (saved > 0.5) ...[
                        const SizedBox(height: 8),
                        Tag('You keep ${store.big(saved)}', color: p.good, icon: Icons.savings_outlined),
                      ],
                    ]),
                  ),
                  LayoutBuilder(builder: (context, box) {
                    return Semantics(
                      label: 'Stacked graph of what you will have paid, now to ${all.start.year + 20}. '
                          'By ${all.start.year + y}: ${store.big(total)}. The list below has each amount.',
                      child: GestureDetector(
                        onTapDown: (d) => _drag(d.localPosition, box.maxWidth),
                        onHorizontalDragUpdate: (d) => _drag(d.localPosition, box.maxWidth),
                        child: AnimatedBuilder(
                          animation: _c,
                          builder: (context, _) => CustomPaint(
                            size: Size(box.maxWidth, 270),
                            painter: StrataPainter(
                              p: p,
                              symbol: store.symbol,
                              startYear: all.start.year,
                              layers: foldLayers([
                                for (final l in all.layers)
                                  Layer(l.sub, [for (final v in l.cum) v * _factor(l.sub.id)])
                              ]),
                              max: top,
                              cursor: _year,
                              ghost: _off.isEmpty ? null : all.total,
                              invested: store.investOn ? kept.invested : null,
                              goal: _goal == null ? null : (_goal!.name, _goal!.price),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  Slider(
                    value: _year,
                    min: 1,
                    max: 20,
                    divisions: 19,
                    label: y == 1 ? '1 year' : '$y years',
                    onChanged: (v) => setState(() => _year = v),
                  ),
                  if (store.investOn)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                            width: 18,
                            height: 3,
                            margin: const EdgeInsets.only(top: 9, right: 10),
                            decoration: BoxDecoration(
                                color: p.ink, borderRadius: BorderRadius.circular(2))),
                        Expanded(
                          child: Text(
                            'Invested instead at ${_pct(store.invest)} a year: ${store.big(kept.invested[y])}. '
                            'An example, not a promise. Real returns go up and down.',
                            style: TextStyle(fontSize: 13.5, height: 1.4, color: p.mute),
                          ),
                        ),
                      ]),
                    )
                  else
                    const SizedBox(height: 6),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: StatTile(
                      color: p.accent,
                      icon: best == null ? Icons.redeem_rounded : goalIcons[best.$1.icon] ?? Icons.star_outline_rounded,
                      value: best == null
                          ? 'Nothing yet'
                          : best.$2 == 1
                              ? best.$1.name
                              : '${best.$2} × ${best.$1.name}',
                      label: 'Could have bought',
                      sub: best == null ? null : best.$2 == 1
                          ? 'at ${store.big(best.$1.price)}'
                          : 'at ${store.big(best.$1.price)} each',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      color: p.sub(top1?.sub.color),
                      icon: Icons.trending_up_rounded,
                      value: top1 == null || total <= 0 ? '0%' : '${(top1.cum[y] / total * 100).round()}%',
                      label: 'Biggest share',
                      sub: top1?.sub.name,
                    ),
                  ),
                ]),
              ),
            ),
            const SectionHeader('What adds up the most'),
            Rows([for (final l in all.layers) _layerRow(p, l, y, all.total[y])], indent: 78),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
              child: Text('Switch one off to see the graph drop. This does not change your list.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: p.mute)),
            ),
            SectionHeader('What it could have bought',
                trailing: GlassIconButton(
                    icon: Icons.add_rounded,
                    size: 40,
                    tooltip: 'Add your own',
                    onTap: () => _editGoal(null))),
            Rows([for (final g in store.goals) _goalRow(p, g, kept)], indent: 74),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
              child: Text('Tap one to draw its line on the graph. Prices are rough, so fix them with the pencil.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: p.mute)),
            ),
            const SectionHeader('Assumptions'),
            Rows([
              _assume(p, 'Prices go up every year', store.riseOn, store.rise, 1, 20, (on, v) {
                store.riseOn = on;
                store.rise = v;
                store.changed();
              }),
              _assume(p, 'Compare with investing it', store.investOn, store.invest, 1, 20, (on, v) {
                store.investOn = on;
                store.invest = v;
                store.changed();
              }),
            ]),
          ]),
        );
      });

  String _pct(double v) => '${v.round()}%';

  Widget _layerRow(Pal p, Layer l, int y, double total) {
    final on = !_off.contains(l.sub.id);
    final share = total <= 0 ? 0.0 : l.cum[y] / total;
    return InkWell(
      onTap: () => _toggle(l.sub.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        child: Row(children: [
          Expanded(
            child: AnimatedOpacity(
              opacity: on ? 1 : 0.45,
              duration: const Duration(milliseconds: 200),
              child: Row(children: [
                Mono(l.sub),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.sub.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Meter(share, p.sub(l.sub.color)),
                    const SizedBox(height: 6),
                    Row(children: [
                      Expanded(
                        child: Text(store.big(l.cum[y]),
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700, fontFeatures: figures)),
                      ),
                      Text(share < 0.01 ? 'under 1%' : '${(share * 100).round()}% of the total',
                          style: TextStyle(fontSize: 13, color: p.mute, fontFeatures: figures)),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 6),
          Switch(value: on, onChanged: (_) => _toggle(l.sub.id)),
        ]),
      ),
    );
  }

  Widget _goalRow(Pal p, Goal g, Projection kept) {
    final t = kept.yearsToReach(g.price);
    final picked = _goal == g;
    return Material(
      color: picked ? p.accentSoft : Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _goal = picked ? null : g),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 9, 4, 9),
          child: Row(children: [
            IconBubble(
                icon: goalIcons[g.icon] ?? Icons.star_outline_rounded,
                color: t == null ? p.mute : p.accent,
                size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(g.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text(store.big(g.price), style: TextStyle(fontSize: 13.5, color: p.mute)),
              ]),
            ),
            CountBadge(t == null ? 'Not in 20 years' : 'In ${spanText(t)}', color: t == null ? null : p.good),
            IconButton(
                tooltip: 'Edit ${g.name}',
                onPressed: () => _editGoal(g),
                icon: Icon(Icons.edit_outlined, size: 20, color: p.mute)),
          ]),
        ),
      ),
    );
  }

  Widget _assume(Pal p, String title, bool on, double v, double min, double max,
      void Function(bool, double) set) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
      child: Column(children: [
        Row(children: [
          Expanded(
              child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          if (on)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(_pct(v), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          Switch(value: on, onChanged: (x) => set(x, v)),
        ]),
        if (on)
          Slider(
              value: v.clamp(min, max).toDouble(),
              min: min,
              max: max,
              divisions: (max - min).round(),
              label: _pct(v),
              onChanged: (x) => set(true, x)),
      ]),
    );
  }

  Future<void> _editGoal(Goal? g) async {
    final name = TextEditingController(text: g?.name ?? '');
    final price = TextEditingController(text: g == null ? '' : g.price.round().toString());
    final act = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(g == null ? 'Something you want' : 'Edit ${g.name}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 12),
          TextField(
              controller: price,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Price', prefixText: '${store.symbol} ')),
        ]),
        actions: [
          if (g != null)
            TextButton(onPressed: () => Navigator.pop(c, 'delete'), child: const Text('Remove')),
          FilledButton(onPressed: () => Navigator.pop(c, 'save'), child: const Text('Save')),
        ],
      ),
    );
    if (!mounted || act == null) return;
    if (act == 'delete') {
      if (store.goals.length == 1) {
        toast(context, 'Keep at least one thing to compare with');
        return;
      }
      store.goals.remove(g);
    } else {
      final v = double.tryParse(price.text.replaceAll(',', '').trim());
      if (name.text.trim().isEmpty || v == null || v <= 0) {
        toast(context, 'Not saved. It needs a name and a price above 0');
        return;
      }
      if (g == null) {
        store.goals.add(Goal(name.text.trim(), v, 'star'));
      } else {
        g.name = name.text.trim();
        g.price = v;
      }
      store.goals.sort((a, b) => a.price.compareTo(b.price));
    }
    store.changed();
  }
}
