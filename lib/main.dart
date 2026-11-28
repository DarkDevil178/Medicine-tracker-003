import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/app_state.dart';
import 'data/database.dart';
import 'data/files.dart';
import 'l10n/strings.dart';
import 'platform/native_bridge.dart';
import 'screens/emergency_screen.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/ring_screen.dart';
import 'screens/today_screen.dart';
import 'theme/app_themes.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  NativeBridge.init();
  await initFiles();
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

class MedicineTrackerApp extends StatefulWidget {
  const MedicineTrackerApp({super.key});

  @override
  State<MedicineTrackerApp> createState() => _MedicineTrackerAppState();
}

class _MedicineTrackerAppState extends State<MedicineTrackerApp>
    with WidgetsBindingObserver {
  bool _ringOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NativeBridge.onLaunchAvailable = _handleLaunch;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleLaunch();
      context.read<AppState>().syncNative();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      final state = context.read<AppState>();
      state.autoMarkMissed().then((_) => state.refresh());
      _handleLaunch();
    }
  }

  Future<void> _handleLaunch() async {
    final launch = await NativeBridge.takeLaunch();
    if (launch == null) return;
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    final type = launch['type'];
    Map<String, dynamic> payload = {};
    try {
      payload = Map<String, dynamic>.from(jsonDecode(launch['payload'] ?? '{}') as Map);
    } catch (_) {}

    if (type == 'ring') {
      if (_ringOpen) return;
      final test = payload['test'] == true;
      final at = DateTime.fromMillisecondsSinceEpoch(
          (payload['at'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch);
      final notifId = (payload['notifId'] as num?)?.toInt() ?? 999990;
      _ringOpen = true;
      await nav.push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => RingScreen(at: at, notifId: test ? 999990 : notifId, test: test),
      ));
      _ringOpen = false;
    } else if (type == 'emergency') {
      await nav.push(MaterialPageRoute(builder: (_) => const EmergencyScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = state.theme;
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Medicine Tracker',
      debugShowCheckedModeBanner: false,
      theme: _elder(buildTheme(theme.light), state.elderlyMode),
      darkTheme: _elder(buildTheme(theme.dark), state.elderlyMode),
      themeMode: state.themeMode,
      locale: Locale(state.language),
      supportedLocales: [for (final code in languages.keys) Locale(code)],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(state.effectiveTextScale)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: state.onboarded && state.profiles.isNotEmpty
          ? const HomeShell()
          : const OnboardingScreen(),
    );
  }
}

/// Bigger touch targets in elderly mode.
ThemeData _elder(ThemeData base, bool on) => on
    ? base.copyWith(
        visualDensity: const VisualDensity(horizontal: 2, vertical: 2),
        iconTheme: base.iconTheme.copyWith(size: 30),
      )
    : base;
