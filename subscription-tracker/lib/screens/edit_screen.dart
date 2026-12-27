import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine.dart';
import '../icons.dart';
import '../native.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'wallet_screen.dart' show CardFace;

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

/// Add or edit. The card at the top updates as you type.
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

  Sub _build(double amount, int every) => Sub(
        id: old?.id ?? 's${clock().microsecondsSinceEpoch}',
        name: _name.text.trim(),
        amount: amount,
        cycle: _cycle,
        every: every,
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

  Future<void> _save() async {
    final v = _value, n = _times;
    final problem = _name.text.trim().isEmpty
        ? 'Enter a name'
        : v == null
            ? 'Enter the amount'
            : n == null
                ? 'Enter how often it repeats'
                : !_dateSet
                    ? 'Pick the next deduction date'
                    : null;
    if (problem != null) {
      setState(() => _tried = true);
      toast(context, problem);
      return;
    }
    final d = _build(v!, n!);
    HapticFeedback.mediumImpact();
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

  Widget _label(String t, {double top = 28}) => Padding(
        padding: EdgeInsets.only(top: top, bottom: 10),
        child: Text(t,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.3)),
      );

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final v = _value, n = _times;
    final future = v == null || n == null
        ? null
        : project([_build(v, n)], today, rise: store.riseOn ? store.rise / 100 : 0).total.last;
    final usedPay = {
      for (final s in store.subs)
        if (s.payWith.isNotEmpty) s.payWith,
      'UPI', 'Credit card', 'Debit card',
    }.take(6).toList();
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      body: PlainPage(
        title: old == null ? 'Add a subscription' : 'Edit',
        leading: const BackBtn(),
        bottom: 24,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ExcludeSemantics(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  // Folds down while the keyboard is up, so the fields stay in view.
                  child: CardFace(_build(v ?? 0, n ?? 1),
                      amount: store.fmt(v ?? 0),
                      when: _dateSet ? null : 'No date yet',
                      height: (typing ? 118 : 178) * scale),
                ),
              ),
              _label('Name', top: 22),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                    hintText: 'Netflix, gym, broadband',
                    errorText: _tried && _name.text.trim().isEmpty ? 'Enter a name' : null),
                onChanged: (_) => setState(() {}),
              ),
              if (old == null && _name.text.isEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(48).clamp(48, 76).toDouble(),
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
              _label('Amount each time', top: 22),
              TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600, letterSpacing: -1),
                decoration: InputDecoration(
                  hintText: '0',
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 18, right: 6),
                    child: Text(store.symbol,
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w500, color: p.mute)),
                  ),
                  prefixIconConstraints: const BoxConstraints(),
                  errorText: _tried && v == null ? 'Enter an amount above 0' : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
              _label('How often'),
              Pick<(Cycle, int)?>(
                options: const [
                  ((Cycle.month, 1), 'Monthly'),
                  ((Cycle.year, 1), 'Yearly'),
                  ((Cycle.month, 3), 'Every 3 months'),
                  ((Cycle.month, 6), 'Every 6 months'),
                  ((Cycle.week, 1), 'Weekly'),
                  (null, 'Custom'),
                ],
                selected: (x) => x == null ? _custom : !_custom && x.$1 == _cycle && x.$2 == _step,
                onTap: (x) => setState(() {
                  _custom = x == null;
                  if (x != null) {
                    _cycle = x.$1;
                    _step = x.$2;
                  }
                }),
              ),
              if (_custom) ...[
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 100,
                    child: TextField(
                      controller: _every,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                          labelText: 'Every', errorText: n == null ? '1 to 999' : null),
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
              Block([
                InkWell(
                  onTap: _pickDate,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 15, 18, 15),
                    child: Row(children: [
                      Icon(Ph.calendarBlank, size: 24, color: _tried && !_dateSet ? p.badInk : p.mute),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(_trial ? 'Trial ends' : 'Next deduction',
                            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500)),
                      ),
                      Text(_dateSet ? niceDate(_due) : 'Pick a date',
                          style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                              color: _tried && !_dateSet ? p.badInk : p.accentInk)),
                    ]),
                  ),
                ),
                InkWell(
                  onTap: () => _setTrial(!_trial),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 12, 8),
                    child: Row(children: [
                      Icon(Ph.hourglassMedium, size: 24, color: p.mute),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Free trial right now',
                              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w500)),
                          Text('Adds a louder reminder', style: TextStyle(fontSize: 14, color: p.mute)),
                        ]),
                      ),
                      Switch(value: _trial, onChanged: _setTrial),
                    ]),
                  ),
                ),
              ], margin: EdgeInsets.zero),
              _label('Remind me'),
              Pick<int>(
                options: const [
                  (0, 'On the day'),
                  (1, '1 day before'),
                  (3, '3 days before'),
                  (7, '7 days before'),
                ],
                selected: _remind.contains,
                onTap: (n) => setState(() => _remind.contains(n) ? _remind.remove(n) : _remind.add(n)),
              ),
              _label('Paid with'),
              TextField(
                controller: _pay,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                    hintText: 'Which card, UPI or account',
                    helperText: 'Just a label. Never enter a card number or PIN.'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Pick<String>(
                options: [for (final c in usedPay) (c, c)],
                selected: (c) => c == _pay.text,
                onTap: (c) => setState(() => _pay.text = c),
              ),
              _label('Category'),
              Pick<String>(
                options: [for (final c in categories) (c, c)],
                selected: (c) => c == _category,
                onTap: (c) => setState(() => _category = c),
              ),
              _label('Card colour'),
              Row(children: [
                for (var i = 0; i < 8; i++)
                  Expanded(
                    child: Press(
                      label: colorNames[i],
                      selected: _color == i,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _color = i);
                      },
                      child: SizedBox(
                        height: 48,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: _color == i ? 38 : 32,
                            height: _color == i ? 38 : 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: cardGradient(Pal.series[i]),
                              border: _color == i
                                  ? Border.all(
                                      color: p.ink, width: 3, strokeAlign: BorderSide.strokeAlignOutside)
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]),
            ]),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: p.surface,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              24,
              12,
              16,
              12 +
                  (typing
                      ? MediaQuery.viewInsetsOf(context).bottom
                      : MediaQuery.viewPaddingOf(context).bottom)),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('In 20 years', style: TextStyle(fontSize: 14, color: p.mute)),
                    Figure(future == null ? '${store.symbol}0' : store.big(future), size: 26),
                  ]),
            ),
            const SizedBox(width: 16),
            Cta(old == null ? 'Add' : 'Save', icon: Ph.check, wide: false, onTap: _save),
          ]),
        ),
      ),
    );
  }

  void _setTrial(bool v) => setState(() {
        _trial = v;
        if (v) _remind.addAll([1, 3]);
      });
}
