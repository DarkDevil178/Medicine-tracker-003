import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/app_state.dart';
import 'data/database.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/today_screen.dart';
import 'theme/app_themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  final state = AppState(db);
  await state.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        ChangeNotifierProvider<ProfileFilter>(create: (_) => ProfileFilter()),
      ],
      child: const MedicineTrackerApp(),
    ),
  );
}

class MedicineTrackerApp extends StatelessWidget {
  const MedicineTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = state.theme;
    return MaterialApp(
      title: 'Medicine Tracker',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(theme.light),
      darkTheme: buildTheme(theme.dark),
      themeMode: state.themeMode,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(state.textScale)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: state.onboarded && state.profiles.isNotEmpty
          ? const HomeShell()
          : const OnboardingScreen(),
    );
  }
}
