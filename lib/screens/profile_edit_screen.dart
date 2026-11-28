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
          .showSnackBar(SnackBar(content: Text(t('Enter a name'))));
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
        title: Text(widget.profile == null ? t('New profile') : t('Edit profile')),
        automaticallyImplyLeading: !widget.firstRun,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          Center(child: AnimatedAvatar(avatar: _avatar, color: color, size: 96)),
          SizedBox(height: 20),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: t('Name'),
              hintText: t('Mom'),
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _relation,
            decoration: InputDecoration(
                labelText: t('Relation'), border: OutlineInputBorder()),
            items: relations
                .map((r) => DropdownMenuItem(value: r, child: Text(t(r))))
                .toList(),
            onChanged: (v) => setState(() => _relation = v ?? 'Self'),
          ),
          SizedBox(height: 24),
          Text(t('Avatar'), style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < avatarIcons.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _avatar = i),
                  child: Container(
                    padding: EdgeInsets.all(3),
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
          SizedBox(height: 24),
          Text(t('Colour'), style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: 8),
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
          SizedBox(height: 28),
          Text(t('Meal times'), style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: 4),
          Text(t('Reminders linked to meals follow these times.'),
              style: TextStyle(color: palette.textSecondary)),
          if (others.isNotEmpty) ...[
            SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _copyFrom,
              decoration: InputDecoration(
                  labelText: t('Use the same meal times as'),
                  border: OutlineInputBorder()),
              items: [
                DropdownMenuItem<int?>(
                    value: null, child: Text(t('Set my own'))),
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
          SizedBox(height: 8),
          for (final meal in Meal.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(_mealIcon(meal)),
              title: Text(meal.label),
              trailing: Text(formatMinutes(_meals.of(meal)),
                  style: Theme.of(context).textTheme.titleMedium),
              onTap: () async {
                final picked = await pickTime(context, _meals.of(meal));
                if (picked != null) {
                  setState(() {
                    _meals.set(meal, picked);
                    _copyFrom = null;
                  });
                }
              },
            ),
          SizedBox(height: 20),
          Text(t('Alarm sound'), style: Theme.of(context).textTheme.titleMedium),
          SizedBox(height: 4),
          Text(t('Each person can have their own ring, so you know whose medicine it is.'),
              style: TextStyle(color: palette.textSecondary)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.music_note_outlined),
            title: Text(_ringtoneTitle.isEmpty ? t('Default alarm sound') : _ringtoneTitle),
            trailing: Icon(Icons.chevron_right),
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
            leading: Icon(Icons.cake_outlined),
            title: Text(_birth == null ? t('Date of birth (optional)') : formatDate(_birth!)),
            subtitle: Text(t('Shown on the doctor report')),
            onTap: () async {
              final d = await pickDate(context, _birth ?? DateTime(1960), last: DateTime.now());
              if (d != null) setState(() => _birth = dateOnly(d));
            },
          ),
          SizedBox(height: 16),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            leading: Icon(Icons.emergency_outlined),
            title: Text(t('Emergency information (optional)')),
            subtitle: Text(t('For the emergency card')),
            children: [
              SizedBox(height: 8),
              TextField(controller: _blood, decoration: InputDecoration(labelText: t('Blood group'), hintText: t('B+'), border: OutlineInputBorder())),
              SizedBox(height: 10),
              TextField(controller: _allergies, decoration: InputDecoration(labelText: t('Allergies'), hintText: t('Penicillin'), border: OutlineInputBorder())),
              SizedBox(height: 10),
              TextField(controller: _conditions, decoration: InputDecoration(labelText: t('Conditions'), hintText: t('Diabetes, BP'), border: OutlineInputBorder())),
              SizedBox(height: 10),
              TextField(controller: _contacts, keyboardType: TextInputType.text, decoration: InputDecoration(labelText: t('Emergency contacts'), hintText: t('Ravi 98xxxxxx10'), border: OutlineInputBorder())),
              SizedBox(height: 10),
              TextField(controller: _docPhone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: t('Doctor\'s phone'), border: OutlineInputBorder())),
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
          padding: EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: Size.fromHeight(56)),
            onPressed: _save,
            child: Text(t('Save profile'), style: TextStyle(fontSize: 16)),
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
