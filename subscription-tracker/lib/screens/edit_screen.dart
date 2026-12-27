import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine.dart';
import '../native.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';

const _common = <(String, String)>[
  ('Netflix', 'Entertainment'),
  ('Prime Video', 'Entertainment'),
  ('JioHotstar', 'Entertainment'),
  ('YouTube Premium', 'Entertainment'),
  ('Spotify', 'Music'),
  ('Mobile recharge', 'Phone and internet'),
  ('Broadband', 'Phone and internet'),
  ('Google One', 'Software'),
  ('Gym', 'Fitness'),
];

class EditScreen extends StatefulWidget {
  final Sub? sub;
  const EditScreen({super.key, this.sub});
  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final Sub? old = widget.sub;
  late final _name = TextEditingController(text: old?.name ?? '');
  late final _amount = TextEditingController(text: old == null ? '' : _plain(old!.amount));
  late final _pay = TextEditingController(text: old?.payWith ?? '');
  late final _every = TextEditingController(text: '${old?.every ?? 2}');
  late Cycle _cycle = old?.cycle ?? Cycle.month;
  late bool _custom = old != null && !_isPreset(old!.cycle, old!.every);
  late int _step = _custom ? 1 : (old?.every ?? 1);
  late DateTime _due = old?.nextDue ?? today;
  late bool _dateSet = old != null;
  late bool _trial = old?.trial ?? false;
  late String _category = old?.category ?? 'Entertainment';
  late int _color = old?.color ?? store.freeColor();
  late final Set<int> _remind = {...(old?.remind ?? [1])};
  bool _tried = false;

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2);
  static bool _isPreset(Cycle c, int n) =>
      (c == Cycle.week && n == 1) ||
      (c == Cycle.month && (n == 1 || n == 3 || n == 6)) ||
      (c == Cycle.year && n == 1);

  @override
  void dispose() {
    for (final c in [_name, _amount, _pay, _every]) {
      c.dispose();
    }
    super.dispose();
  }

  double? get _value {
    final v = double.tryParse(_amount.text.replaceAll(',', '').trim());
    return v != null && v > 0 && v < 1e9 ? v : null;
  }

  int? get _times {
    if (!_custom) return _step;
    final n = int.tryParse(_every.text.trim());
    return n != null && n >= 1 && n <= 999 ? n : null;
  }

  Sub? _draft() {
    final v = _value, n = _times;
    if (v == null || n == null) return null;
    return Sub(
      id: old?.id ?? 's${clock().microsecondsSinceEpoch}',
      name: _name.text.trim(),
      amount: v,
      cycle: _cycle,
      every: n,
      nextDue: _due,
      // Keep "the 31st" if the date itself was not changed.
      anchorDay: old != null && _due == old!.nextDue ? old!.anchorDay : _due.day,
      category: _category,
      payWith: _pay.text.trim(),
      color: _color,
      status: old?.status ?? SubStatus.active,
      statusSince: old?.statusSince,
      trial: _trial,
      remind: _remind.toList()..sort(),
    );
  }

  Future<void> _save() async {
    final d = _draft();
    if (d == null || d.name.isEmpty || !_dateSet) {
      setState(() => _tried = true);
      toast(
          context,
          d == null && _value == null
              ? 'Enter the amount'
              : _name.text.trim().isEmpty
                  ? 'Enter a name'
                  : !_dateSet
                      ? 'Pick the next deduction date'
                      : 'Enter how often it repeats');
      return;
    }
    final nav = Navigator.of(context);
    store.put(d);
    nav.pop();
    if (d.remind.isNotEmpty && !await Native.notificationsOn()) {
      await Native.requestNotifications();
    }
  }

  Future<void> _pickDate() async {
    final t = today;
    final init = _due.isBefore(t) ? t : _due;
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime(init.year, init.month, init.day),
      firstDate: DateTime(t.year, t.month, t.day),
      lastDate: DateTime(t.year + 5, t.month, t.day),
      helpText: _trial ? 'When does the trial end?' : 'Next deduction',
    );
    if (d != null) {
      setState(() {
        _due = dayOf(d);
        _dateSet = true;
      });
    }
  }

  InputDecoration _bare(String hint, String? error) => InputDecoration(
        hintText: hint,
        errorText: error,
        filled: false,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 10),
        child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
      );

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final draft = _draft();
    final future = draft == null
        ? null
        : project([draft], today, rise: store.riseOn ? store.rise / 100 : 0).total.last;
    final usedPay = {
      for (final s in store.subs)
        if (s.payWith.isNotEmpty) s.payWith,
      'UPI', 'Credit card', 'Debit card',
    }.take(6).toList();
    final presets = <((Cycle, int)?, String)>[
      ((Cycle.week, 1), 'Weekly'),
      ((Cycle.month, 1), 'Monthly'),
      ((Cycle.month, 3), 'Every 3 months'),
      ((Cycle.month, 6), 'Every 6 months'),
      ((Cycle.year, 1), 'Yearly'),
      (null, 'Custom'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(old == null ? 'Add subscription' : 'Edit ${old!.name}')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
        GlassCard(
          padding: const EdgeInsets.all(18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Mono(
                Sub(id: '', name: _name.text.trim().isEmpty ? '+' : _name.text, amount: 0, nextDue: _due, color: _color),
                size: 60),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.2),
                  decoration: _bare('Name of the subscription',
                      _tried && _name.text.trim().isEmpty ? 'Enter a name' : null),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1),
                  decoration: _bare('0', _tried && _value == null ? 'Enter an amount above 0' : null)
                      .copyWith(
                          prefixIcon: Text('${store.symbol} ',
                              style: TextStyle(
                                  fontSize: 30, fontWeight: FontWeight.w700, color: p.mute)),
                          prefixIconConstraints: const BoxConstraints()),
                  onChanged: (_) => setState(() {}),
                ),
              ]),
            ),
          ]),
        ),
        if (old == null && _name.text.isEmpty) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                for (final c in _common)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Pick<(String, String)>(
                      options: [(c, c.$1)],
                      selected: (_) => false,
                      onTap: (c) => setState(() {
                        _name.text = c.$1;
                        _category = c.$2;
                      }),
                    ),
                  ),
              ],
            ),
          ),
        ],
        _label('How often'),
        Pick<(Cycle, int)?>(
          options: presets,
          selected: (v) => v == null ? _custom : !_custom && v.$1 == _cycle && v.$2 == _step,
          onTap: (v) => setState(() {
            _custom = v == null;
            if (v != null) {
              _cycle = v.$1;
              _step = v.$2;
            }
          }),
        ),
        if (_custom) ...[
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 96,
              child: TextField(
                controller: _every,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                    labelText: 'Every', errorText: _times == null ? '1 to 999' : null),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Pick<Cycle>(
                options: const [
                  (Cycle.day, 'days'),
                  (Cycle.week, 'weeks'),
                  (Cycle.month, 'months'),
                  (Cycle.year, 'years'),
                ],
                selected: (c) => c == _cycle,
                onTap: (c) => setState(() => _cycle = c),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 26),
        Material(
          color: p.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: _tried && !_dateSet ? Theme.of(context).colorScheme.error : p.line)),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            ListTile(
              onTap: _pickDate,
              leading: IconBubble(icon: Icons.event_rounded, size: 42),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: Text(_trial ? 'Trial ends, first charge' : 'Next deduction',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: Text(_dateSet ? niceDate(_due) : 'Pick a date',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: _dateSet ? p.ink : p.mute)),
            ),
            Divider(height: 1, indent: 18, color: p.line),
            SwitchListTile(
              secondary: IconBubble(icon: Icons.hourglass_bottom_rounded, size: 42, color: p.warn),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              title: const Text('Free trial right now', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('Louder reminder before the first charge',
                  style: TextStyle(color: p.mute, fontSize: 13.5)),
              value: _trial,
              onChanged: (v) => setState(() {
                _trial = v;
                if (v) _remind.addAll([1, 3]);
              }),
            ),
          ]),
        ),
        _label('Remind me'),
        Pick<int>(
          options: const [(7, '7 days before'), (3, '3 days before'), (1, '1 day before'), (0, 'Same day')],
          selected: _remind.contains,
          onTap: (n) => setState(() => _remind.contains(n) ? _remind.remove(n) : _remind.add(n)),
        ),
        _label('Category'),
        Pick<String>(
          options: [for (final c in categories) (c, c)],
          selected: (c) => c == _category,
          onTap: (c) => setState(() => _category = c),
        ),
        _label('Paid with'),
        TextField(
          controller: _pay,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Which card, UPI or account'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Pick<String>(
          options: [for (final c in usedPay) (c, c)],
          selected: (c) => c == _pay.text,
          onTap: (c) => setState(() => _pay.text = c),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Just a label. Never enter a card number or PIN.',
              style: TextStyle(fontSize: 13, color: p.mute)),
        ),
        _label('Colour in the graph'),
        Wrap(spacing: 4, runSpacing: 4, children: [
          for (var i = 0; i < 8; i++)
            Semantics(
              button: true,
              selected: _color == i,
              label: colorNames[i],
              child: InkResponse(
                onTap: () => setState(() => _color = i),
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.series[i],
                      borderRadius: BorderRadius.circular(10),
                      border: _color == i
                          ? Border.all(color: p.ink, width: 3, strokeAlign: BorderSide.strokeAlignOutside)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ]),
      bottomNavigationBar: Material(
        color: p.surface,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('In 20 years',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.mute)),
                      BigFigure(future == null ? '${store.symbol}0' : store.big(future), size: 24),
                    ]),
              ),
              const SizedBox(width: 16),
              GradientButton(
                  expand: false,
                  icon: Icons.check_rounded,
                  label: old == null ? 'Add' : 'Save',
                  onPressed: _save),
            ]),
          ),
        ),
      ),
    );
  }
}
