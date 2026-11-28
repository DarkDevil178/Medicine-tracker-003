import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../widgets/common.dart';

const purposes = [
  'BP', 'Cholesterol', 'Sugar', 'Thyroid', 'Heart', 'Pain',
  'Vitamin', 'Acidity', 'Allergy', 'Antibiotic', 'Sleep',
];

const strengthUnits = ['mg', 'mcg', 'g', 'ml', 'IU', '%', 'units'];

const pillColors = <int>[
  0xFFFFFFFF, 0xFFF5F0E1, 0xFFFDD27A, 0xFFFFA15C, 0xFFF49AB0,
  0xFFE5484D, 0xFFC39FF7, 0xFF8EBBFF, 0xFF9FE1CB, 0xFF8BC187,
  0xFFB08968, 0xFF5E5E6B,
];

const pillShapes = ['Round', 'Oval', 'Capsule', 'Square', 'Triangle', 'Diamond'];

/// Seven-step wizard for adding or editing a medicine.
class MedicineWizard extends StatefulWidget {
  const MedicineWizard({super.key, this.medicine, this.profileId});
  final Medicine? medicine;
  final int? profileId;

  @override
  State<MedicineWizard> createState() => _MedicineWizardState();
}

class _MedicineWizardState extends State<MedicineWizard> {
  static const stepTitles = [
    'Who is it for?',
    'Name and purpose',
    'Form and dose',
    'Schedule',
    'Food timing',
    'Dates and stock',
    'Optional details',
    'Check and save',
  ];

  final _page = PageController();
  int _step = 0;
  late Medicine _m;
  late final TextEditingController _name;
  late final TextEditingController _purpose;
  late final TextEditingController _strength;
  late final TextEditingController _stock;
  late final TextEditingController _instructions;
  late final TextEditingController _doctor;
  String _endMode = 'none'; // none | date | days
  int _forDays = 7;

  bool get _editing => widget.medicine != null;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _m = widget.medicine?.copy() ??
        Medicine(
          profileId: widget.profileId ??
              (state.profiles.isNotEmpty ? state.profiles.first.id! : 0),
          refillDays: state.defaultRefillDays,
        );
    _name = TextEditingController(text: _m.name);
    _purpose = TextEditingController(
        text: purposes.contains(_m.purpose) ? '' : _m.purpose);
    _strength = TextEditingController(text: _m.strengthValue);
    _stock = TextEditingController(
        text: _m.stock == null ? '' : formatAmount(_m.stock!).replaceAll('½', '.5'));
    _instructions = TextEditingController(text: _m.instructions);
    _doctor = TextEditingController(text: _m.doctor);
    if (_m.endDate != null) _endMode = 'date';
  }

  @override
  void dispose() {
    _page.dispose();
    _name.dispose();
    _purpose.dispose();
    _strength.dispose();
    _stock.dispose();
    _instructions.dispose();
    _doctor.dispose();
    super.dispose();
  }

  Profile? get _profile => context.read<AppState>().profileById(_m.profileId);

  void _snack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  bool _validate(int step) {
    switch (step) {
      case 0:
        if (_profile == null) {
          _snack('Pick a profile');
          return false;
        }
        return true;
      case 1:
        if (_name.text.trim().isEmpty) {
          _snack('Enter the medicine name');
          return false;
        }
        return true;
      case 3:
        final s = _m.schedule;
        if (s.frequency != Frequency.asNeeded && s.times.isEmpty) {
          _snack('Add at least one time');
          return false;
        }
        if (s.frequency == Frequency.specificDays && s.weekdays.isEmpty) {
          _snack('Pick at least one day');
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  void _syncText() {
    _m.name = _name.text.trim();
    if (_purpose.text.trim().isNotEmpty) _m.purpose = _purpose.text.trim();
    _m.strengthValue = _strength.text.trim();
    final st = double.tryParse(_stock.text.trim());
    _m.stock = _stock.text.trim().isEmpty ? null : st;
    _m.instructions = _instructions.text.trim();
    _m.doctor = _doctor.text.trim();
    if (_endMode == 'none') {
      _m.endDate = null;
    } else if (_endMode == 'days') {
      _m.endDate = dateOnly(_m.startDate).add(Duration(days: _forDays - 1));
    }
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    _syncText();
    setState(() => _step = step);
    _page.animateToPage(step,
        duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
  }

  void _next() {
    if (!_validate(_step)) return;
    if (_step < stepTitles.length - 1) _go(_step + 1);
  }

  void _back() {
    if (_step == 0) {
      Navigator.pop(context);
    } else {
      _go(_step - 1);
    }
  }

  Future<void> _save() async {
    _syncText();
    for (var i = 0; i < stepTitles.length - 1; i++) {
      if (!_validate(i)) {
        _go(i);
        return;
      }
    }
    final saved = await context.read<AppState>().saveMedicine(_m);
    if (mounted) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    final last = _step == stepTitles.length - 1;
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _back),
          title: Text(_editing ? 'Edit medicine' : 'Add medicine'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (_step + 1) / stepTitles.length),
              duration: const Duration(milliseconds: 280),
              builder: (context, v, _) => LinearProgressIndicator(value: v),
            ),
          ),
        ),
        body: PageView(
          controller: _page,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _stepProfile(),
            _stepName(),
            _stepForm(),
            _stepSchedule(),
            _stepFood(),
            _stepDates(),
            _stepOptional(),
            _stepSummary(),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                if (_step == 6)
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56)),
                      onPressed: _next,
                      child: const Text('Skip'),
                    ),
                  ),
                if (_step == 6) const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56)),
                    onPressed: last ? _save : _next,
                    child: Text(last ? 'Save medicine' : 'Next',
                        style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Shared layout -------------------------------------------------------------

  Widget _stepShell(int index, List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        Text('Step ${index + 1} of ${stepTitles.length}',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Text(stepTitles[index],
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 20),
        ...children,
      ],
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(t, style: Theme.of(context).textTheme.titleMedium),
      );

  // Step 1: profile -----------------------------------------------------------

  Widget _stepProfile() {
    final state = context.watch<AppState>();
    return _stepShell(0, [
      for (final p in state.profiles)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _choiceTile(
            selected: p.id == _m.profileId,
            leading: ProfileAvatar(profile: p),
            title: p.name,
            subtitle: p.relation,
            onTap: () => setState(() => _m.profileId = p.id!),
          ),
        ),
    ]);
  }

  Widget _choiceTile({
    required bool selected,
    Widget? leading,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary.withValues(alpha: 0.14) : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: selected ? scheme.primary : Colors.transparent, width: 2),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: leading,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: selected
            ? Icon(Icons.check_circle, color: scheme.primary)
            : const Icon(Icons.circle_outlined),
        onTap: onTap,
      ),
    );
  }

  // Step 2: name and purpose ------------------------------------------------

  Widget _stepName() {
    final state = context.watch<AppState>();
    final known = state.medicines.map((m) => m.name).toSet().toList()..sort();
    final q = _name.text.trim().toLowerCase();
    final suggestions = q.isEmpty
        ? <String>[]
        : known
            .where((k) => k.toLowerCase().contains(q) && k.toLowerCase() != q)
            .take(5)
            .toList();
    return _stepShell(1, [
      TextField(
        controller: _name,
        textCapitalization: TextCapitalization.words,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Medicine name',
          hintText: 'Metformin',
          border: OutlineInputBorder(),
        ),
      ),
      if (suggestions.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            children: [
              for (final s in suggestions)
                ActionChip(
                  label: Text(s),
                  onPressed: () => setState(() => _name.text = s),
                ),
            ],
          ),
        ),
      _label('What is it for?'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final p in purposes)
            ChoiceChip(
              label: Text(p),
              selected: _m.purpose == p,
              onSelected: (_) => setState(() {
                _m.purpose = _m.purpose == p ? '' : p;
                _purpose.clear();
              }),
            ),
        ],
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _purpose,
        decoration: const InputDecoration(
          labelText: 'Or type the purpose',
          border: OutlineInputBorder(),
        ),
        onChanged: (v) => setState(() {
          if (v.trim().isNotEmpty) _m.purpose = v.trim();
        }),
      ),
      const SizedBox(height: 16),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _m.critical,
        onChanged: (v) => setState(() => _m.critical = v),
        title: const Text('Critical medicine'),
        subtitle: const Text(
            'Rings at full volume even on silent. Use for insulin, heart medicines and similar.'),
      ),
    ]);
  }

  // Step 3: form and dose -----------------------------------------------------

  Widget _stepForm() {
    final scheme = Theme.of(context).colorScheme;
    return _stepShell(2, [
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: [
          for (final f in MedForm.values)
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() {
                _m.form = f;
                if (f != MedForm.tablet && _m.doseAmount % 1 != 0) {
                  _m.doseAmount = _m.doseAmount.ceilToDouble();
                }
              }),
              child: Container(
                decoration: BoxDecoration(
                  color: _m.form == f
                      ? scheme.primary.withValues(alpha: 0.16)
                      : scheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: _m.form == f ? scheme.primary : Colors.transparent,
                      width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(formIcon(f), size: 28,
                        color: _m.form == f ? scheme.primary : scheme.onSurface),
                    const SizedBox(height: 4),
                    Text(f.label, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
        ],
      ),
      _label('How much each time?'),
      SectionCard(
        child: Row(
          children: [
            IconButton.filledTonal(
              iconSize: 28,
              onPressed: _m.doseAmount > _m.form.step
                  ? () => setState(() => _m.doseAmount -= _m.form.step)
                  : null,
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(formatAmount(_m.doseAmount),
                      style: Theme.of(context)
                          .textTheme
                          .displaySmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(_m.form.unit(_m.doseAmount)),
                ],
              ),
            ),
            IconButton.filledTonal(
              iconSize: 28,
              onPressed: () => setState(() => _m.doseAmount += _m.form.step),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
      _label('Strength (optional)'),
      Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _strength,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: '500',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String>(
              initialValue: strengthUnits.contains(_m.strengthUnit)
                  ? _m.strengthUnit
                  : 'mg',
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: strengthUnits
                  .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                  .toList(),
              onChanged: (v) => setState(() => _m.strengthUnit = v ?? 'mg'),
            ),
          ),
        ],
      ),
    ]);
  }

  // Step 4: schedule ------------------------------------------------------------

  void _setFrequency(Frequency f) {
    final s = _m.schedule;
    s.frequency = f;
    switch (f) {
      case Frequency.onceDaily:
      case Frequency.weekly:
      case Frequency.everyXDays:
        if (s.times.isEmpty) s.times = [DoseTime()];
        if (s.times.length > 1) s.times = [s.times.first];
        if (f == Frequency.weekly && s.weekdays.length != 1) {
          s.weekdays = [DateTime.now().weekday];
        }
        break;
      case Frequency.multipleDaily:
        if (s.times.length < 2) {
          s.times = [
            DoseTime(minutes: 8 * 60, meal: Meal.breakfast),
            DoseTime(minutes: 20 * 60, meal: Meal.dinner),
          ];
        }
        break;
      case Frequency.specificDays:
        if (s.times.isEmpty) s.times = [DoseTime()];
        if (s.weekdays.isEmpty) s.weekdays = [1, 3, 5];
        break;
      case Frequency.everyXHours:
        s.times = [DoseTime(minutes: s.times.isEmpty ? 6 * 60 : s.times.first.minutes)];
        break;
      case Frequency.asNeeded:
        break;
    }
  }

  Widget _stepSchedule() {
    final s = _m.schedule;
    final scheme = Theme.of(context).colorScheme;
    final canUseMeals = s.frequency != Frequency.everyXHours &&
        s.frequency != Frequency.asNeeded;
    final useMeal = s.times.isNotEmpty && s.times.every((t) => t.useMeal);
    final maxTimes = s.frequency == Frequency.multipleDaily ? 6 : 1;

    return _stepShell(3, [
      Text('How often?', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final f in Frequency.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _choiceTile(
            selected: s.frequency == f,
            title: f.label,
            subtitle: f.hint,
            onTap: () => setState(() => _setFrequency(f)),
          ),
        ),
      if (s.frequency == Frequency.specificDays || s.frequency == Frequency.weekly) ...[
        _label(s.frequency == Frequency.weekly ? 'Which day?' : 'Which days?'),
        Wrap(
          spacing: 6,
          children: [
            for (var d = 1; d <= 7; d++)
              FilterChip(
                label: Text(weekdayShort[d - 1]),
                selected: s.weekdays.contains(d),
                onSelected: (_) => setState(() {
                  if (s.frequency == Frequency.weekly) {
                    s.weekdays = [d];
                  } else if (s.weekdays.contains(d)) {
                    s.weekdays.remove(d);
                  } else {
                    s.weekdays.add(d);
                  }
                }),
              ),
          ],
        ),
      ],
      if (s.frequency == Frequency.everyXDays) ...[
        _label('Every how many days?'),
        _counter(s.intervalDays, 2, 30, (v) => s.intervalDays = v, suffix: 'days'),
      ],
      if (s.frequency == Frequency.everyXHours) ...[
        _label('Every how many hours?'),
        _counter(s.intervalHours, 1, 12, (v) => s.intervalHours = v, suffix: 'hours'),
        _label('First dose'),
        _timeTile(s.times.first),
        _label('No doses after'),
        ListTile(
          tileColor: scheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: const Icon(Icons.nightlight_outlined),
          title: Text(formatMinutes(s.windowEnd)),
          subtitle: const Text('So it never rings in the middle of the night'),
          onTap: () async {
            final t = await pickTime(context, s.windowEnd);
            if (t != null) setState(() => s.windowEnd = t);
          },
        ),
      ],
      if (s.frequency == Frequency.asNeeded) ...[
        _label('Most doses in one day'),
        _counter(s.maxPerDay, 1, 12, (v) => s.maxPerDay = v, suffix: 'doses'),
        _label('Minimum gap between doses'),
        _counter(s.minGapHours, 1, 24, (v) => s.minGapHours = v, suffix: 'hours'),
      ],
      if (canUseMeals) ...[
        _label('What time?'),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
                value: false, label: Text('Set exact time'), icon: Icon(Icons.schedule)),
            ButtonSegment(
                value: true, label: Text('Link to meals'), icon: Icon(Icons.restaurant)),
          ],
          selected: {useMeal},
          onSelectionChanged: (v) => setState(() {
            for (final t in s.times) {
              t.useMeal = v.first;
              if (v.first && t.food == FoodTiming.any) t.food = FoodTiming.after;
            }
          }),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < s.times.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(child: _timeTile(s.times[i])),
                if (s.frequency == Frequency.multipleDaily && s.times.length > 2)
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => s.times.removeAt(i)),
                  ),
              ],
            ),
          ),
        if (s.times.length < maxTimes)
          OutlinedButton.icon(
            onPressed: () => setState(() {
              final lastTime = s.times.isEmpty ? 8 * 60 : s.times.last.minutes;
              s.times.add(DoseTime(
                useMeal: useMeal,
                minutes: (lastTime + 4 * 60) % (24 * 60),
                meal: Meal.values[s.times.length % Meal.values.length],
                food: useMeal ? FoodTiming.after : FoodTiming.any,
              ));
            }),
            icon: const Icon(Icons.add),
            label: const Text('Add another time'),
          ),
      ],
    ]);
  }

  Widget _counter(int value, int min, int max, void Function(int) set,
      {String suffix = ''}) {
    return SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: value > min ? () => setState(() => set(value - 1)) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Expanded(
            child: Text('$value $suffix',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
          ),
          IconButton(
            onPressed: value < max ? () => setState(() => set(value + 1)) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }

  Widget _timeTile(DoseTime t) {
    final scheme = Theme.of(context).colorScheme;
    final p = _profile;
    if (t.useMeal) {
      final at = p == null ? null : formatMinutes(t.resolve(p.meals));
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
            color: scheme.surface, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            const Icon(Icons.restaurant),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButton<Meal>(
                value: t.meal,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                items: Meal.values
                    .map((m) => DropdownMenuItem(value: m, child: Text(m.label)))
                    .toList(),
                onChanged: (m) => setState(() => t.meal = m ?? t.meal),
              ),
            ),
            if (at != null)
              Text(at, style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
      );
    }
    return ListTile(
      tileColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: const Icon(Icons.alarm),
      title: Text(formatMinutes(t.minutes),
          style: Theme.of(context).textTheme.titleLarge),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () async {
        final v = await pickTime(context, t.minutes);
        if (v != null) setState(() => t.minutes = v);
      },
    );
  }

  // Step 5: food timing -------------------------------------------------------

  Widget _stepFood() {
    final s = _m.schedule;
    final p = _profile;
    if (s.frequency == Frequency.asNeeded || s.frequency == Frequency.everyXHours) {
      final List<DoseTime> single =
          s.frequency == Frequency.everyXHours && s.times.isNotEmpty ? [s.times.first] : [];
      return _stepShell(4, [
        if (single.isEmpty)
          _foodPicker(
            current: s.prnFood,
            onPick: (f) => setState(() => s.prnFood = f),
          )
        else ...[
          _foodPicker(
            current: single.first.food,
            onPick: (f) => setState(() => single.first.food = f),
          ),
        ],
      ]);
    }
    return _stepShell(4, [
      for (final t in s.times)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.useMeal
                      ? '${t.meal.label}${p == null ? '' : ' · ${formatMinutes(t.resolve(p.meals))}'}'
                      : formatMinutes(t.minutes),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _foodPicker(
                  current: t.food,
                  onPick: (f) => setState(() => t.food = f),
                ),
                if (t.food.hasOffset) ...[
                  const SizedBox(height: 12),
                  Text(t.food == FoodTiming.after
                      ? 'How long after food?'
                      : 'How long before food?'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final o in [15, 30, 45, 60])
                        ChoiceChip(
                          label: Text('$o min'),
                          selected: t.offset == o,
                          onSelected: (_) => setState(() => t.offset = o),
                        ),
                    ],
                  ),
                  if (!t.useMeal)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Tip: link this time to a meal in the Schedule step and the reminder moves with your meal time.',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
    ]);
  }

  Widget _foodPicker(
      {required FoodTiming current, required ValueChanged<FoodTiming> onPick}) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final f in FoodTiming.values)
          ChoiceChip(
            label: Text(f.label),
            selected: current == f,
            onSelected: (_) => onPick(f),
          ),
      ],
    );
  }

  // Step 6: dates and stock ---------------------------------------------------

  Widget _stepDates() {
    final scheme = Theme.of(context).colorScheme;
    return _stepShell(5, [
      ListTile(
        tileColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: const Icon(Icons.play_circle_outline),
        title: const Text('Start date'),
        subtitle: Text(formatDate(_m.startDate)),
        onTap: () async {
          final d = await pickDate(context, _m.startDate);
          if (d != null) setState(() => _m.startDate = dateOnly(d));
        },
      ),
      _label('End date'),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'none', label: Text('No end')),
          ButtonSegment(value: 'date', label: Text('Pick date')),
          ButtonSegment(value: 'days', label: Text('For X days')),
        ],
        selected: {_endMode},
        onSelectionChanged: (v) => setState(() {
          _endMode = v.first;
          if (_endMode == 'date' && _m.endDate == null) {
            _m.endDate = _m.startDate.add(const Duration(days: 30));
          }
        }),
      ),
      const SizedBox(height: 12),
      if (_endMode == 'date')
        ListTile(
          tileColor: scheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: const Icon(Icons.stop_circle_outlined),
          title: const Text('Last day'),
          subtitle: Text(_m.endDate == null ? 'Pick a date' : formatDate(_m.endDate!)),
          onTap: () async {
            final d = await pickDate(context, _m.endDate ?? _m.startDate,
                first: _m.startDate);
            if (d != null) setState(() => _m.endDate = dateOnly(d));
          },
        ),
      if (_endMode == 'days')
        _counter(_forDays, 1, 365, (v) => _forDays = v, suffix: 'days'),
      _label('Stock'),
      TextField(
        controller: _stock,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: 'How many do you have now?',
          suffixText: _m.form.unit(2),
          helperText: 'Leave empty if you don\'t want to track stock',
          border: const OutlineInputBorder(),
        ),
      ),
      _label('Refill alert'),
      _counter(_m.refillDays, 1, 30, (v) => _m.refillDays = v, suffix: 'days left'),
    ]);
  }

  // Step 7: optional details --------------------------------------------------

  Widget _stepOptional() {
    final scheme = Theme.of(context).colorScheme;
    return _stepShell(6, [
      Text('All of these are optional. Skip if you like.',
          style: TextStyle(color: scheme.onSurfaceVariant)),
      _label('Pill colour'),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          GestureDetector(
            onTap: () => setState(() => _m.pillColor = null),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: scheme.surface,
              child: Icon(Icons.block,
                  color: _m.pillColor == null ? scheme.primary : scheme.outline),
            ),
          ),
          for (final c in pillColors)
            GestureDetector(
              onTap: () => setState(() => _m.pillColor = c),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _m.pillColor == c ? scheme.primary : scheme.outlineVariant,
                    width: _m.pillColor == c ? 3 : 1,
                  ),
                ),
              ),
            ),
        ],
      ),
      _label('Pill shape'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final s in pillShapes)
            ChoiceChip(
              label: Text(s),
              selected: _m.pillShape == s,
              onSelected: (_) =>
                  setState(() => _m.pillShape = _m.pillShape == s ? null : s),
            ),
        ],
      ),
      _label('Expiry date'),
      ListTile(
        tileColor: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: const Icon(Icons.event_busy_outlined),
        title: Text(_m.expiry == null ? 'Not set' : formatDate(_m.expiry!)),
        trailing: _m.expiry == null
            ? const Icon(Icons.add)
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _m.expiry = null),
              ),
        onTap: () async {
          final d = await pickDate(
              context, _m.expiry ?? DateTime.now().add(const Duration(days: 365)));
          if (d != null) setState(() => _m.expiry = dateOnly(d));
        },
      ),
      _label('Instructions'),
      TextField(
        controller: _instructions,
        maxLines: 2,
        decoration: const InputDecoration(
          hintText: 'Avoid milk, do not crush',
          border: OutlineInputBorder(),
        ),
      ),
      _label('Prescribing doctor'),
      TextField(
        controller: _doctor,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          hintText: 'Dr. Sharma',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      Text('Pill photos arrive in a later update.',
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
    ]);
  }

  // Step 8: summary -----------------------------------------------------------

  Widget _stepSummary() {
    _syncText();
    final p = _profile;
    final s = _m.schedule;
    final timesText = s.frequency == Frequency.asNeeded
        ? 'No alarm · min ${s.minGapHours} h apart'
        : s.frequency == Frequency.everyXHours
            ? 'From ${formatMinutes(s.times.isEmpty ? 0 : s.times.first.minutes)} until ${formatMinutes(s.windowEnd)}'
            : s.times
                .map((t) => p == null ? formatMinutes(t.minutes) : formatMinutes(t.resolve(p.meals)))
                .join(', ');
    final food = s.frequency == Frequency.asNeeded
        ? s.prnFood.label
        : s.times.map((t) => t.describe()).toSet().join(' · ');
    final rows = <_SummaryRow>[
      _SummaryRow(Icons.person_outline, 'For', p?.name ?? '-', 0),
      _SummaryRow(Icons.medication_outlined, 'Medicine',
          '${_m.displayName}${_m.purpose.isEmpty ? '' : ' · ${_m.purpose}'}${_m.critical ? ' · Critical' : ''}', 1),
      _SummaryRow(formIcon(_m.form), 'Dose', '${_m.doseText} (${_m.form.label})', 2),
      _SummaryRow(Icons.repeat, 'How often', s.summary(), 3),
      _SummaryRow(Icons.alarm, 'Times', timesText, 3),
      _SummaryRow(Icons.restaurant, 'Food', food, 4),
      _SummaryRow(
          Icons.date_range,
          'Dates',
          '${formatDateShort(_m.startDate)} → ${_m.endDate == null ? 'no end' : formatDateShort(_m.endDate!)}',
          5),
      _SummaryRow(
          Icons.inventory_2_outlined,
          'Stock',
          _m.stock == null
              ? 'Not tracked'
              : '${formatAmount(_m.stock!)} ${_m.form.unit(_m.stock!)} · alert at ${_m.refillDays} days left',
          5),
      if (_m.instructions.isNotEmpty || _m.doctor.isNotEmpty || _m.expiry != null)
        _SummaryRow(
            Icons.notes,
            'Details',
            [
              if (_m.instructions.isNotEmpty) _m.instructions,
              if (_m.doctor.isNotEmpty) _m.doctor,
              if (_m.expiry != null) 'Expires ${formatDateShort(_m.expiry!)}',
            ].join(' · '),
            6),
    ];
    return _stepShell(7, [
      Text('Tap any line to change it.',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height: 12),
      SectionCard(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            for (final r in rows)
              ListTile(
                leading: Icon(r.icon),
                title: Text(r.label,
                    style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
                subtitle: Text(r.value,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _go(r.step),
              ),
          ],
        ),
      ),
    ]);
  }
}

class _SummaryRow {
  final IconData icon;
  final String label;
  final String value;
  final int step;
  _SummaryRow(this.icon, this.label, this.value, this.step);
}
