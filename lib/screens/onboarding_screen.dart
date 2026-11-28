import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import '../platform/native_bridge.dart';
import 'profile_edit_screen.dart';
import 'reliability_screen.dart';
import 'settings_screen.dart';

/// First launch: welcome, disclaimer, first profile, theme.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    Widget body;
    if (_step == 0) {
      body = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedAvatar(avatar: 9, color: Color(0xFF9267FE), size: 120),
          SizedBox(height: 32),
          Text(t('#003 Medicine Tracker'),
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          SizedBox(height: 12),
          Text(
            'Medicine reminders for the whole family. Everything stays on this phone.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
          ),
          SizedBox(height: 24),
          SectionCard(
            child: Text(
              'This app is a reminder tool, not medical advice. Always follow your doctor\'s instructions.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      );
    } else if (_step == 2) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 24),
          Icon(Icons.notifications_active, size: 64, color: scheme.primary),
          SizedBox(height: 16),
          Text(t('Make sure alarms ring'),
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          Text(
            'The app rings like a phone call when medicines are due. Android needs a few permissions for that. Tap below, allow each one, then try the test ring.',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 15),
          ),
          SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: Size.fromHeight(52)),
            onPressed: () async {
              await NativeBridge.requestNotifications();
              if (!context.mounted) return;
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ReliabilityScreen()));
            },
            icon: Icon(Icons.verified_user_outlined),
            label: Text(t('Set up alarm permissions')),
          ),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 24),
          Text(t('Pick a look'),
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          Text(t('You can change this any time in Settings.'),
              style: TextStyle(color: scheme.onSurfaceVariant)),
          SizedBox(height: 20),
          ThemePicker(),
          SizedBox(height: 16),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(value: ThemeMode.system, label: Text(t('System'))),
              ButtonSegment(value: ThemeMode.light, label: Text(t('Light'))),
              ButtonSegment(value: ThemeMode.dark, label: Text(t('Dark'))),
            ],
            selected: {state.themeMode},
            onSelectionChanged: (v) => state.setThemeMode(v.first),
          ),
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(padding: EdgeInsets.all(24), child: body),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: Size.fromHeight(56)),
            onPressed: () async {
              if (_step == 0) {
                if (state.profiles.isEmpty) {
                  final p = await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ProfileEditScreen(firstRun: true)),
                  );
                  if (p == null) return;
                }
                setState(() => _step = 1);
              } else if (_step == 1) {
                setState(() => _step = 2);
              } else {
                await state.setSetting('onboarded', '1');
              }
            },
            child: Text(_step == 0 ? t('Get started') : _step == 1 ? t('Next') : t('Done'),
                style: TextStyle(fontSize: 16)),
          ),
        ),
      ),
    );
  }
}
