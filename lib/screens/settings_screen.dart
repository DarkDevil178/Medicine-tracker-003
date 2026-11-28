import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';
import 'profile_edit_screen.dart';
import 'reliability_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          _section(context, 'Profiles'),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final p in state.profiles)
                  ListTile(
                    leading: ProfileAvatar(profile: p, size: 40),
                    title: Text(p.name),
                    subtitle: Text(p.relation),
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
                  title: const Text('Add profile'),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ProfileEditScreen())),
                ),
              ],
            ),
          ),
          _section(context, 'Alarms'),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: ListTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: const Text('Alarm reliability'),
              subtitle: const Text('Permissions, test ring, phone tips, alarm log'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ReliabilityScreen())),
            ),
          ),
          _section(context, 'Theme'),
          const ThemePicker(),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.brightness_auto)),
              ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode)),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
            ],
            selected: {state.themeMode},
            onSelectionChanged: (v) => state.setThemeMode(v.first),
          ),
          _section(context, 'Text size'),
          SegmentedButton<double>(
            segments: const [
              ButtonSegment(value: 1.0, label: Text('Normal')),
              ButtonSegment(value: 1.25, label: Text('Large')),
              ButtonSegment(value: 1.5, label: Text('Extra large')),
            ],
            selected: {state.textScale},
            onSelectionChanged: (v) => state.setSetting('textScale', v.first.toString()),
          ),
          _section(context, 'Language'),
          SectionCard(
            child: Text(
              'English for now. Hindi, Tamil, Telugu, Malayalam and Kannada arrive in a later update.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          _section(context, 'About'),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('#003 Medicine Tracker',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  'All your data stays on this phone. No account, no internet.\n\n'
                  'This app is a reminder tool, not medical advice. Always follow your doctor\'s instructions.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
        child: Text(t,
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
          final t = appThemes[i];
          final p = dark ? t.dark : t.light;
          final selected = state.themeId == t.id;
          return GestureDetector(
            onTap: () => state.setSetting('theme', t.id),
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
                  Text(t.name,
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
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Profile deleted')));
    }
    final meds = state.medicines.where((m) => m.profileId == p.id).toList();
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
            child: Text('${p.relation} · ${meds.length} medicine${meds.length == 1 ? '' : 's'}'),
          ),
          const SizedBox(height: 20),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Meal times', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                    'Breakfast ${_t(p.meals.breakfast)} · Lunch ${_t(p.meals.lunch)}\n'
                    'Dinner ${_t(p.meals.dinner)} · Bedtime ${_t(p.meals.bedtime)}'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: StatusColors.missed),
            onPressed: state.profiles.length <= 1
                ? null
                : () async {
                    final ok = await confirm(context, 'Delete ${p.name}?',
                        'This deletes ${p.name}\'s ${meds.length} medicines and all their history. This can\'t be undone.');
                    if (ok) {
                      await state.deleteProfile(p);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
            icon: const Icon(Icons.delete_outline),
            label: Text(state.profiles.length <= 1
                ? 'The only profile can\'t be deleted'
                : 'Delete profile'),
          ),
        ],
      ),
    );
  }

  String _t(int m) => formatMinutesShort(m);
}

String formatMinutesShort(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m.toString().padLeft(2, '0')}${h < 12 ? 'am' : 'pm'}';
}
