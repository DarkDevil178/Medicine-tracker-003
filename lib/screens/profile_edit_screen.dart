import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../platform/native_bridge.dart';
import '../widgets/common.dart';

const relations = ['Self', 'Mother', 'Father', 'Spouse', 'Child', 'Grandparent', 'Other'];

/// Create or edit a profile. Pops with the saved profile.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key, this.profile, this.firstRun = false});
  final Profile? profile;
  final bool firstRun;

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final TextEditingController _name;
  late String _relation;
  late int _avatar;
  late int _color;
  late MealTimes _meals;
  int? _copyFrom;
  late String _ringtone;
  late String _ringtoneTitle;
  DateTime? _birth;
  bool _emergencyOnLock = false;
  late final TextEditingController _blood, _allergies, _conditions, _contacts, _docPhone;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    final state = context.read<AppState>();
    _name = TextEditingController(text: p?.name ?? '');
    _relation = p?.relation ?? (state.profiles.isEmpty ? 'Self' : 'Mother');
    _avatar = p?.avatar ?? state.profiles.length % avatarIcons.length;
    _color = p?.colorIndex ?? state.profiles.length;
    _meals = p?.meals.copy() ?? MealTimes();
    _ringtone = p?.ringtone ?? '';
    _ringtoneTitle = p?.ringtoneTitle ?? '';
    _birth = p?.birthDate;
    _emergencyOnLock = p?.emergencyOnLock ?? false;
    _blood = TextEditingController(text: p?.bloodGroup ?? '');
    _allergies = TextEditingController(text: p?.allergies ?? '');
    _conditions = TextEditingController(text: p?.conditions ?? '');
    _contacts = TextEditingController(text: p?.emergencyContacts ?? '');
    _docPhone = TextEditingController(text: p?.doctorPhone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in [_blood, _allergies, _conditions, _contacts, _docPhone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter a name')));
      return;
    }
    final state = context.read<AppState>();
    final p = widget.profile ?? Profile(name: name);
    p
      ..name = name
      ..relation = _relation
      ..avatar = _avatar
      ..colorIndex = _color
      ..meals = _meals
      ..ringtone = _ringtone
      ..ringtoneTitle = _ringtoneTitle
      ..birthDate = _birth
      ..bloodGroup = _blood.text.trim()
      ..allergies = _allergies.text.trim()
      ..conditions = _conditions.text.trim()
      ..emergencyContacts = _contacts.text.trim()
      ..doctorPhone = _docPhone.text.trim()
      ..emergencyOnLock = _emergencyOnLock;
    final saved = await state.saveProfile(p);
    if (mounted) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final palette = paletteOf(context);
    final others =
        state.profiles.where((p) => p.id != widget.profile?.id).toList();
    final color = palette.profileColors[_color % palette.profileColors.length];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.profile == null ? 'New profile' : 'Edit profile'),
        automaticallyImplyLeading: !widget.firstRun,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          Center(child: AnimatedAvatar(avatar: _avatar, color: color, size: 96)),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'Mom',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _relation,
            decoration: const InputDecoration(
                labelText: 'Relation', border: OutlineInputBorder()),
            items: relations
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) => setState(() => _relation = v ?? 'Self'),
          ),
          const SizedBox(height: 24),
          Text('Avatar', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < avatarIcons.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _avatar = i),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: i == _avatar ? color : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: AnimatedAvatar(
                        avatar: i, color: color, size: 48, animate: i == _avatar),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Colour', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            children: [
              for (var i = 0; i < palette.profileColors.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _color = i),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.profileColors[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: i == _color % palette.profileColors.length
                            ? Theme.of(context).colorScheme.onSurface
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 28),
          Text('Meal times', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('Reminders linked to meals follow these times.',
              style: TextStyle(color: palette.textSecondary)),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _copyFrom,
              decoration: const InputDecoration(
                  labelText: 'Use the same meal times as',
                  border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem<int?>(
                    value: null, child: Text('Set my own')),
                for (final o in others)
                  DropdownMenuItem<int?>(value: o.id, child: Text(o.name)),
              ],
              onChanged: (v) {
                setState(() {
                  _copyFrom = v;
                  if (v != null) {
                    final src = state.profileById(v);
                    if (src != null) _meals = src.meals.copy();
                  }
                });
              },
            ),
          ],
          const SizedBox(height: 8),
          for (final meal in Meal.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(_mealIcon(meal)),
              title: Text(meal.label),
              trailing: Text(formatMinutes(_meals.of(meal)),
                  style: Theme.of(context).textTheme.titleMedium),
              onTap: () async {
                final t = await pickTime(context, _meals.of(meal));
                if (t != null) {
                  setState(() {
                    _meals.set(meal, t);
                    _copyFrom = null;
                  });
                }
              },
            ),
          const SizedBox(height: 20),
          Text('Alarm sound', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('Each person can have their own ring, so you know whose medicine it is.',
              style: TextStyle(color: palette.textSecondary)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.music_note_outlined),
            title: Text(_ringtoneTitle.isEmpty ? 'Default alarm sound' : _ringtoneTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final r = await NativeBridge.pickRingtone(_ringtone);
              if (r != null && mounted) {
                setState(() {
                  _ringtone = r['uri'] ?? '';
                  _ringtoneTitle = r['title'] ?? '';
                });
              }
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cake_outlined),
            title: Text(_birth == null ? t('Date of birth (optional)') : formatDate(_birth!)),
            subtitle: Text(t('Shown on the doctor report')),
            onTap: () async {
              final d = await pickDate(context, _birth ?? DateTime(1960), last: DateTime.now());
              if (d != null) setState(() => _birth = dateOnly(d));
            },
          ),
          const SizedBox(height: 16),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            leading: const Icon(Icons.emergency_outlined),
            title: Text(t('Emergency information (optional)')),
            subtitle: Text(t('For the emergency card')),
            children: [
              const SizedBox(height: 8),
              TextField(controller: _blood, decoration: InputDecoration(labelText: t('Blood group'), hintText: 'B+', border: const OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: _allergies, decoration: InputDecoration(labelText: t('Allergies'), hintText: 'Penicillin', border: const OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: _conditions, decoration: InputDecoration(labelText: t('Conditions'), hintText: 'Diabetes, BP', border: const OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: _contacts, keyboardType: TextInputType.text, decoration: InputDecoration(labelText: t('Emergency contacts'), hintText: 'Ravi 98xxxxxx10', border: const OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: _docPhone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: t('Doctor\'s phone'), border: const OutlineInputBorder())),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _emergencyOnLock,
                onChanged: (v) => setState(() => _emergencyOnLock = v),
                title: Text(t('Show on lock screen')),
                subtitle: Text(t('Anyone holding the phone can read it. Needs Emergency card turned on in Settings.')),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _save,
            child: const Text('Save profile', style: TextStyle(fontSize: 16)),
          ),
        ),
      ),
    );
  }
}

IconData _mealIcon(Meal m) {
  switch (m) {
    case Meal.breakfast:
      return Icons.free_breakfast_outlined;
    case Meal.lunch:
      return Icons.lunch_dining_outlined;
    case Meal.dinner:
      return Icons.dinner_dining_outlined;
    case Meal.bedtime:
      return Icons.bedtime_outlined;
  }
}
