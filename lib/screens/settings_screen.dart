import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';
import 'appointments_screen.dart';
import 'backup_screen.dart';
import 'emergency_screen.dart';
import 'profile_edit_screen.dart';
import 'reliability_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    Widget nav(IconData icon, String title, String sub, Widget page) => ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(sub),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
        );

    Widget toggle(String title, String? sub, bool value, ValueChanged<bool> onChanged) =>
        SwitchListTile(
          title: Text(title),
          subtitle: sub == null ? null : Text(sub),
          value: value,
          onChanged: onChanged,
        );

    return Scaffold(
      appBar: AppBar(title: Text(t('Settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          _section(context, t('Profiles')),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final p in state.profiles)
                  ListTile(
                    leading: ProfileAvatar(profile: p, size: 40),
                    title: Text(p.name),
                    subtitle: Text(t(p.relation)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ProfileDetailScreen(profileId: p.id!))),
                  ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.primary.withValues(alpha: 0.15),
                    child: Icon(Icons.person_add_alt_1, color: scheme.primary),
                  ),
                  title: Text(t('Add profile')),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ProfileEditScreen())),
                ),
              ],
            ),
          ),
          _section(context, t('Language')),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final e in languages.entries)
                  ListTile(
                    leading: Icon(
                      state.language == e.key
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: state.language == e.key ? scheme.primary : null,
                    ),
                    title: Text(e.value),
                    onTap: () => state.setSetting('language', e.key),
                  ),
              ],
            ),
          ),
          _section(context, t('Alarms and reminders')),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                nav(Icons.verified_user_outlined, t('Alarm reliability'),
                    t('Permissions, test ring, phone tips, alarm log'), const ReliabilityScreen()),
                toggle(t('Nightly missed-dose summary'), null, state.summaryEnabled,
                    (v) => state.setSetting('summary', v ? '1' : '0')),
                if (state.summaryEnabled) ...[
                  ListTile(
                    leading: const Icon(Icons.nightlight_outlined),
                    title: Text(t('Summary time')),
                    trailing: Text(formatMinutes(state.summaryMinutes),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () async {
                      final m = await pickTime(context, state.summaryMinutes);
                      if (m != null) await state.setSetting('summaryAt', '$m');
                    },
                  ),
                  toggle(t('Stay silent when nothing was missed'), null,
                      state.summaryQuietIfNone,
                      (v) => state.setSetting('summaryQuiet', v ? '1' : '0')),
                ],
                toggle(t('Suggest better reminder times'),
                    t('When a dose is usually taken late'), state.nudgeEnabled,
                    (v) => state.setSetting('nudge', v ? '1' : '0')),
                ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(t('Default refill alert')),
                  subtitle: Text(tf('When {n} days of medicine are left',
                      {'n': state.defaultRefillDays})),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: state.defaultRefillDays > 1
                            ? () => state.setSetting(
                                'refillDays', '${state.defaultRefillDays - 1}')
                            : null,
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: state.defaultRefillDays < 30
                            ? () => state.setSetting(
                                'refillDays', '${state.defaultRefillDays + 1}')
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _section(context, t('Appearance')),
          const ThemePicker(),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(t('System')),
                  icon: const Icon(Icons.brightness_auto)),
              ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(t('Light')),
                  icon: const Icon(Icons.light_mode)),
              ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text(t('Dark')),
                  icon: const Icon(Icons.dark_mode)),
            ],
            selected: {state.themeMode},
            onSelectionChanged: (v) => state.setThemeMode(v.first),
          ),
          const SizedBox(height: 12),
          SegmentedButton<double>(
            segments: [
              ButtonSegment(value: 1.0, label: Text(t('Normal'))),
              ButtonSegment(value: 1.25, label: Text(t('Large'))),
              ButtonSegment(value: 1.5, label: Text(t('Extra large'))),
            ],
            selected: {state.textScale},
            onSelectionChanged: (v) =>
                state.setSetting('textScale', v.first.toString()),
          ),
          const SizedBox(height: 8),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: toggle(t('Elderly mode'),
                t('Extra-large text, bigger buttons and a simpler Today screen'),
                state.elderlyMode, (v) => state.setSetting('elderly', v ? '1' : '0')),
          ),
          _section(context, t('Optional features')),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                toggle(t('Streaks and badges'), t('Shown on the Stats tab'),
                    state.streaksEnabled, (v) => state.setSetting('streaks', v ? '1' : '0')),
                toggle(t('Emergency card'),
                    t('Blood group, allergies and contacts on the lock screen'),
                    state.emergencyEnabled,
                    (v) => state.setSetting('emergency', v ? '1' : '0')),
                if (state.emergencyEnabled)
                  nav(Icons.emergency_outlined, t('View emergency card'),
                      t('Edit details in each profile'), const EmergencyScreen()),
              ],
            ),
          ),
          _section(context, t('Data')),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                nav(Icons.backup_outlined, t('Backup and restore'),
                    t('Backup file, restore, CSV export'), const BackupScreen()),
                nav(Icons.event_available, t('Doctor appointments'),
                    t('Visits and reminders'), const AppointmentsScreen()),
              ],
            ),
          ),
          _section(context, t('About')),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('#003 Medicine Tracker',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  '${t('All your data stays on this phone. No account, no internet.')}\n\n'
                  '${t('This app is a reminder tool, not medical advice. Always follow your doctor\'s instructions.')}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      );
}

/// Five theme cards, each showing its colours.
class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: appThemes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final th = appThemes[i];
          final p = dark ? th.dark : th.light;
          final selected = state.themeId == th.id;
          return GestureDetector(
            onTap: () => state.setSetting('theme', th.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 116,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? p.accent : p.textSecondary.withValues(alpha: 0.3),
                  width: selected ? 3 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 34,
                    decoration: BoxDecoration(
                        color: p.surface, borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        CircleAvatar(radius: 8, backgroundColor: p.profileColors.first),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                    color: p.textSecondary.withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(3)))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final c in p.profileColors.take(4))
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: CircleAvatar(radius: 7, backgroundColor: c),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Text(t(th.name),
                      style: TextStyle(
                          color: p.text, fontWeight: FontWeight.w700, fontSize: 13)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ProfileDetailScreen extends StatelessWidget {
  const ProfileDetailScreen({super.key, required this.profileId});
  final int profileId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.profileById(profileId);
    if (p == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(t('Profile deleted'))));
    }
    final meds = state.medicines.where((m) => m.profileId == p.id).toList();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ProfileEditScreen(profile: p))),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: ProfileAvatar(profile: p, size: 96)),
          const SizedBox(height: 12),
          Center(
            child: Text(
                '${t(p.relation)}${p.age == null ? '' : ' · ${tf('{n} years', {'n': p.age})}'} · ${tf('{n} medicines', {'n': meds.length})}'),
          ),
          const SizedBox(height: 20),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('Meal times'), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                    '${t('Breakfast')} ${formatMinutes(p.meals.breakfast)} · ${t('Lunch')} ${formatMinutes(p.meals.lunch)}\n'
                    '${t('Dinner')} ${formatMinutes(p.meals.dinner)} · ${t('Bedtime')} ${formatMinutes(p.meals.bedtime)}'),
                const SizedBox(height: 12),
                Text(t('Alarm sound'), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(p.ringtoneTitle.isEmpty ? t('Default alarm sound') : p.ringtoneTitle),
              ],
            ),
          ),
          if (p.hasEmergencyInfo) ...[
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('Emergency information'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  if (p.bloodGroup.isNotEmpty) Text('${t('Blood group')}: ${p.bloodGroup}'),
                  if (p.allergies.isNotEmpty) Text('${t('Allergies')}: ${p.allergies}'),
                  if (p.conditions.isNotEmpty) Text('${t('Conditions')}: ${p.conditions}'),
                  if (p.emergencyContacts.isNotEmpty)
                    Text('${t('Emergency contacts')}: ${p.emergencyContacts}'),
                  if (p.doctorPhone.isNotEmpty) Text('${t('Doctor\'s phone')}: ${p.doctorPhone}'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: StatusColors.missed),
            onPressed: state.profiles.length <= 1
                ? null
                : () async {
                    final ok = await confirm(
                        context,
                        tf('Delete {name}?', {'name': p.name}),
                        tf('This deletes {name}\'s medicines, reports and all history. This can\'t be undone. Make a backup first if unsure.',
                            {'name': p.name}),
                        ok: t('Delete'));
                    if (ok) {
                      await state.deleteProfile(p);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
            icon: const Icon(Icons.delete_outline),
            label: Text(state.profiles.length <= 1
                ? t('The only profile can\'t be deleted')
                : t('Delete profile')),
          ),
          const SizedBox(height: 8),
          Text(
            t('Tip: Settings > Backup makes a copy of everything before you delete.'),
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
