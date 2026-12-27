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
      AnimationController(vsync: this, duration: const Duration(milliseconds: 380), value: 1);
  Map<String, double> _from = {};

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
        final goalText = store.goalText(total);

        return SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 10),
                    Text(y == 1 ? 'One year from now you will have paid' : 'By ${all.start.year + y} you will have paid',
                        style: TextStyle(fontSize: 15, color: p.mute, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    BigFigure(store.big(total)),
                    const SizedBox(height: 6),
                    Text(
                      saved > 0.5
                          ? 'You keep ${store.big(saved)} without the ones you switched off'
                          : goalText != null
                              ? 'Enough for a $goalText'
                              : 'Across ${store.active.length} active subscriptions',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
                    ),
                  ]),
                ),
                IconButton(
                  tooltip: 'Share as a picture',
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute<void>(builder: (_) => ShareScreen(projection: kept, year: y))),
                  icon: const Icon(Icons.ios_share_rounded),
                ),
              ]),
            ),
            const SizedBox(height: 20),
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
                      size: Size(box.maxWidth, 300),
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Slider(
                value: _year,
                min: 1,
                max: 20,
                divisions: 19,
                label: y == 1 ? '1 year' : '$y years',
                onChanged: (v) => setState(() => _year = v),
              ),
            ),
            Center(
              child: Text(y == 1 ? '1 year' : '$y years',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
            if (store.investOn) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(width: 18, height: 3, margin: const EdgeInsets.only(top: 9, right: 10), color: p.ink),
                  Expanded(
                    child: Text(
                      'Invested instead at ${_pct(store.invest)} a year: ${store.big(kept.invested[y])}. '
                      'An example, not a promise. Real returns go up and down.',
                      style: TextStyle(fontSize: 14, height: 1.4, color: p.mute),
                    ),
                  ),
                ]),
              ),
            ],
            const Heading('What adds up the most'),
            Rows([
              for (final l in all.layers) _layerRow(p, l, y, all.total[y]),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Text('Switch one off to see the graph drop. This does not change your list.',
                  style: TextStyle(fontSize: 13.5, height: 1.4, color: p.mute)),
            ),
            const Heading('What it could have bought'),
            Rows([for (final g in store.goals) _goalRow(p, g, kept)], indent: 56),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: Row(children: [
                TextButton.icon(
                    onPressed: () => _editGoal(null),
                    icon: const Icon(Icons.add),
                    label: const Text('Add your own')),
                Expanded(
                  child: Text('Rough prices. Tap the pencil to correct one.',
                      textAlign: TextAlign.end, style: TextStyle(fontSize: 13, color: p.mute)),
                ),
              ]),
            ),
            const Heading('Assumptions'),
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
            ], indent: 16),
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
                    Row(children: [
                      Expanded(
                        child: Text(l.sub.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 8),
                      Text(store.big(l.cum[y]),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700, fontFeatures: figures)),
                    ]),
                    const SizedBox(height: 7),
                    Row(children: [
                      Expanded(
                        child: Stack(children: [
                          Container(height: 6, decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(3))),
                          FractionallySizedBox(
                            widthFactor: share.clamp(0.01, 1).toDouble(),
                            child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                    color: p.sub(l.sub.color), borderRadius: BorderRadius.circular(3))),
                          ),
                        ]),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(share < 0.01 ? '<1%' : '${(share * 100).round()}%',
                            textAlign: TextAlign.end,
                            style: TextStyle(fontSize: 13, color: p.mute, fontFeatures: figures)),
                      ),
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
      color: picked ? p.line : Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _goal = picked ? null : g),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
          child: Row(children: [
            Icon(goalIcons[g.icon] ?? Icons.star_outline_rounded, color: t == null ? p.mute : p.ink),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(g.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text(store.big(g.price), style: TextStyle(fontSize: 13.5, color: p.mute)),
              ]),
            ),
            Text(t == null ? 'Over 20 years' : 'In ${spanText(t)}',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: t == null ? FontWeight.w500 : FontWeight.w700,
                    color: t == null ? p.mute : p.ink)),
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
