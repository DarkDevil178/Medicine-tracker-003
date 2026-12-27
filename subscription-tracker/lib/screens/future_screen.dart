import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine.dart';
import '../graph.dart';
import '../icons.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'share_screen.dart';

class FutureScreen extends StatefulWidget {
  const FutureScreen({super.key});
  @override
  State<FutureScreen> createState() => _FutureScreenState();
}

class _FutureScreenState extends State<FutureScreen> with SingleTickerProviderStateMixin {
  int _year = 20;
  final Set<String> _off = {};
  Goal? _goal;
  final _scroll = ScrollController();
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700), value: 1);
  Map<String, double> _from = {};
  bool _grown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_grown) return;
    _grown = true;
    if (!still(context)) {
      _from = {for (final s in store.subs) s.id: 0};
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  double _factor(String id) {
    final to = _off.contains(id) ? 0.0 : 1.0;
    final from = _from[id] ?? to;
    return from + (to - from) * Curves.easeOutCubic.transform(_c.value);
  }

  void _toggle(String id) {
    HapticFeedback.selectionClick();
    final now = {for (final s in store.subs) s.id: _factor(s.id)};
    setState(() {
      _off.contains(id) ? _off.remove(id) : _off.add(id);
      _from = now;
    });
    still(context) ? _c.value = 1 : _c.forward(from: 0);
  }

  void _setYear(int y) {
    final v = y.clamp(1, 20);
    if (v == _year) return;
    HapticFeedback.selectionClick();
    setState(() => _year = v);
  }

  @override
  Widget build(BuildContext context) => Live((context) {
        final p = Pal.of(context);
        if (store.active.isEmpty) {
          return SkyPage(
            header: const Padding(
              padding: EdgeInsets.fromLTRB(24, 60, 24, 90),
              child: Text('Twenty years, one graph',
                  style: TextStyle(
                      fontSize: 42, height: 1.06, fontWeight: FontWeight.w600, letterSpacing: -1.9)),
            ),
            skyHeight: 420,
            sheet: const [
              SizedBox(height: 20),
              EmptyNote(Ph.chartLineUp,
                  'Add a subscription with the plus button. This page then shows what it costs you over the next 20 years.'),
            ],
          );
        }
        _off.removeWhere((id) => store.byId(id)?.active != true);
        if (!store.goals.contains(_goal)) _goal = null;
        final all = store.projection();
        final kept = store.projection(only: store.active.where((s) => !_off.contains(s.id)));
        final total = kept.total[_year], saved = all.total[_year] - total;
        final top = store.investOn && kept.invested.last > all.total.last
            ? kept.invested.last
            : all.total.last;
        final goalText = store.goalText(total);
        final soft = Pal.white.withValues(alpha: 0.86);

        final header = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 16, 0),
            child: Row(children: [
              Expanded(
                child: Text(
                    _year == 1 ? 'In one year you will have paid' : 'By ${all.start.year + _year} you will have paid',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: soft)),
              ),
              const SizedBox(width: 10),
              RoundBtn(Ph.export, 'Share as a picture',
                  () => Navigator.push(context, to<void>(ShareScreen(projection: kept, year: _year))),
                  onSky: true),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
            child: Rolling(total, store.big, size: 68, color: Pal.white),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
            child: Text(
                saved > 0.5
                    ? 'You keep ${store.big(saved)}'
                    : goalText == null
                        ? 'Across ${store.active.length} active subscriptions'
                        : 'Enough for a $goalText',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -0.3)),
          ),
          LayoutBuilder(builder: (context, box) {
            void at(Offset o) => _setYear((o.dx / box.maxWidth * 20).round());
            return Semantics(
              slider: true,
              label: 'Year. Stacked graph of what you will have paid',
              value: '${all.start.year + _year}: ${store.big(total)}',
              increasedValue: '${all.start.year + (_year + 1).clamp(1, 20)}',
              decreasedValue: '${all.start.year + (_year - 1).clamp(1, 20)}',
              onIncrease: () => _setYear(_year + 1),
              onDecrease: () => _setYear(_year - 1),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => at(d.localPosition),
                onHorizontalDragStart: (d) => at(d.localPosition),
                onHorizontalDragUpdate: (d) => at(d.localPosition),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => CustomPaint(
                    size: Size(box.maxWidth, 310),
                    painter: StackPainter(
                      symbol: store.symbol,
                      startYear: all.start.year,
                      layers: foldLayers([
                        for (final l in all.layers)
                          Layer(l.sub, [for (final v in l.cum) v * _factor(l.sub.id)])
                      ]),
                      max: top,
                      cursor: _year.toDouble(),
                      ghost: _off.isEmpty ? null : all.total,
                      invested: store.investOn ? kept.invested : null,
                      goal: _goal == null ? null : (_goal!.name, _goal!.price),
                    ),
                  ),
                ),
              ),
            );
          }),
          if (store.investOn)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Text(
                  'White line: the same money invested at ${store.invest.round()}% a year becomes '
                  '${store.big(kept.invested[_year])}. An example, not a promise.',
                  style: const TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500)),
            ),
          const SizedBox(height: 24),
        ]);

        return SkyPage(
          controller: _scroll,
          skyHeight: store.investOn ? 640 : 560,
          header: header,
          sheet: [
            const Title2('What adds up the most'),
            Block([for (final l in all.layers) _layer(p, l, all.total[_year])]),
            _hint(p, 'Switch one off and watch the graph drop. Your list stays the same.'),
            Title2('What it could have bought', action: 'Add your own', onAction: () => _editGoal(null)),
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(188).clamp(188, 290).toDouble(),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: store.goals.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _goalCard(p, store.goals[i], kept),
              ),
            ),
            _hint(p, 'Tap one to draw its line on the graph. Prices are rough, so edit them to match yours.'),
            const Title2('What if'),
            Block([
              _assume(p, Ph.trendUp, 'Prices go up every year', store.riseOn, store.rise, (on, v) {
                store.riseOn = on;
                store.rise = v;
                store.changed();
              }),
              _assume(p, Ph.piggyBank, 'You invested it instead', store.investOn, store.invest, (on, v) {
                store.investOn = on;
                store.invest = v;
                store.changed();
              }),
            ]),
          ],
        );
      });

  Widget _hint(Pal p, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
        child: Text(t, style: TextStyle(fontSize: 14, height: 1.4, color: p.mute)),
      );

  Widget _layer(Pal p, Layer l, double total) {
    final on = !_off.contains(l.sub.id);
    final share = total <= 0 ? 0.0 : l.cum[_year] / total;
    return InkWell(
      onTap: () => _toggle(l.sub.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        child: Row(children: [
          Expanded(
            child: AnimatedOpacity(
              opacity: on ? 1 : 0.45,
              duration: const Duration(milliseconds: 200),
              child: Row(children: [
                Tile(l.sub),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.sub.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16.5, fontWeight: FontWeight.w600, letterSpacing: -0.2)),
                    const SizedBox(height: 3),
                    Text('${store.big(l.cum[_year])}, ${share < 0.01 ? 'under 1' : (share * 100).round()}%',
                        style: TextStyle(fontSize: 14, color: p.mute, fontFeatures: figures)),
                  ]),
                ),
              ]),
            ),
          ),
          Switch(value: on, onChanged: (_) => _toggle(l.sub.id)),
        ]),
      ),
    );
  }

  Widget _goalCard(Pal p, Goal g, Projection kept) {
    final t = kept.yearsToReach(g.price);
    final on = _goal == g;
    final when = t == null ? null : addMonths(kept.start, (t * 12).ceil());
    return Press(
      selected: on,
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _goal = on ? null : g);
        if (!on) {
          _scroll.animateTo(0,
              duration: Duration(milliseconds: still(context) ? 1 : 500), curve: Curves.easeInOutCubic);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 168,
        padding: const EdgeInsets.fromLTRB(18, 8, 8, 18),
        decoration: BoxDecoration(
            color: on ? p.accent : p.surface, borderRadius: BorderRadius.circular(rCard)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(goalIcons[g.icon] ?? Ph.star, size: 32, color: on ? p.onAccent : p.accentInk),
            const Spacer(),
            IconButton(
                tooltip: 'Edit ${g.name}',
                onPressed: () => _editGoal(g),
                icon: Icon(Ph.pencilSimple, size: 19, color: on ? p.onAccent : p.mute)),
          ]),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(g.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 16.5,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                      color: on ? p.onAccent : p.ink)),
              const SizedBox(height: 4),
              Text(store.big(g.price),
                  style: TextStyle(fontSize: 14, color: on ? p.onAccent : p.mute)),
              const SizedBox(height: 8),
              Text(when == null ? 'Not in 20 years' : 'By ${monthShort(when.month)} ${when.year}',
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: on ? p.onAccent : (when == null ? p.mute : p.accentInk))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _assume(Pal p, IconData icon, String title, bool on, double v, void Function(bool, double) set) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 12, 8),
        child: Column(children: [
          Row(children: [
            Icon(icon, size: 24, color: p.mute),
            const SizedBox(width: 14),
            Expanded(
                child: Text(title,
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500, letterSpacing: -0.2))),
            if (on)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text('${v.round()}%',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600, fontFeatures: figures)),
              ),
            Switch(value: on, onChanged: (x) => set(x, v)),
          ]),
          if (on)
            Slider(
                value: v.clamp(1, 20).toDouble(),
                min: 1,
                max: 20,
                divisions: 19,
                semanticFormatterCallback: (x) => '${x.round()}% a year',
                onChanged: (x) => set(true, x)),
        ]),
      );

  Future<void> _editGoal(Goal? g) async {
    final name = TextEditingController(text: g?.name ?? '');
    final price = TextEditingController(text: g == null ? '' : g.price.round().toString());
    final act = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(g == null ? 'Something you want' : 'Edit ${g.name.toLowerCase()}'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 8),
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
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          if (g != null)
            TextButton(onPressed: () => Navigator.pop(c, 'delete'), child: const Text('Remove')),
          Cta('Save', wide: false, onTap: () => Navigator.pop(c, 'save')),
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
