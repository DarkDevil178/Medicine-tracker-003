// Renders key screens with sample data into PNG files (screenshot_test/goldens/)
// so the design can be reviewed without a phone. Run with:
//   flutter test --update-goldens screenshot_test/
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_tracker/data/app_state.dart';
import 'package:medicine_tracker/data/database.dart';
import 'package:medicine_tracker/data/models.dart';
import 'package:medicine_tracker/screens/home_shell.dart';
import 'package:medicine_tracker/screens/medicine_wizard.dart';
import 'package:medicine_tracker/screens/ring_screen.dart';
import 'package:medicine_tracker/screens/settings_screen.dart';
import 'package:medicine_tracker/screens/today_screen.dart';
import 'package:medicine_tracker/theme/app_themes.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<ByteData> _bytes(String path) async =>
    ByteData.view(Uint8List.fromList(await File(path).readAsBytes()).buffer);

Future<void> _loadFonts() async {
  final jakarta = FontLoader('Jakarta');
  for (final w in ['400Regular', '500Medium', '600SemiBold', '700Bold', '800ExtraBold']) {
    jakarta.addFont(_bytes('assets/fonts/PlusJakartaSans_$w.ttf'));
  }
  await jakarta.load();
  var root = Platform.environment['FLUTTER_ROOT'] ?? '';
  if (root.isEmpty) {
    final which = await Process.run('which', ['flutter']);
    root = File((which.stdout as String).trim()).parent.parent.path;
  }
  final icons = FontLoader('MaterialIcons');
  icons.addFont(_bytes('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<AppState> _demoState() async {
  final db = await AppDatabase.open();
  final s = AppState(db);
  await s.load();
  await s.setSetting('onboarded', '1');
  final mom = await s.saveProfile(Profile(name: 'Lakshmi', relation: 'Mother', avatar: 1, colorIndex: 0));
  await s.saveProfile(Profile(name: 'Ravi', relation: 'Father', avatar: 4, colorIndex: 1));
  final today = dateOnly(DateTime.now());
  DoseTime at(int h, int m, FoodTiming f) => DoseTime(minutes: h * 60 + m, food: f);
  final meds = [
    Medicine(profileId: mom.id!, name: 'Metformin', strengthValue: '500', purpose: 'Sugar',
        schedule: Schedule(frequency: Frequency.multipleDaily,
            times: [at(8, 30, FoodTiming.after), at(20, 30, FoodTiming.after)]),
        stock: 46, startDate: today.subtract(const Duration(days: 20))),
    Medicine(profileId: mom.id!, name: 'Telmisartan', strengthValue: '40', purpose: 'BP',
        critical: true,
        schedule: Schedule(times: [at(9, 0, FoodTiming.before)]),
        stock: 4, startDate: today.subtract(const Duration(days: 20))),
    Medicine(profileId: mom.id!, name: 'Vitamin D3', strengthValue: '60000', strengthUnit: 'IU',
        form: MedForm.capsule, purpose: 'Vitamin',
        schedule: Schedule(times: [at(14, 0, FoodTiming.withFood)]),
        stock: 8, startDate: today.subtract(const Duration(days: 20))),
    Medicine(profileId: mom.id! + 1, name: 'Atorvastatin', strengthValue: '10', purpose: 'Cholesterol',
        schedule: Schedule(times: [at(21, 30, FoodTiming.any)]),
        stock: 28, startDate: today.subtract(const Duration(days: 20))),
    Medicine(profileId: mom.id! + 1, name: 'Eye drops', form: MedForm.drops, doseAmount: 2,
        purpose: 'Other',
        schedule: Schedule(frequency: Frequency.multipleDaily,
            times: [at(7, 0, FoodTiming.any), at(18, 0, FoodTiming.any)])),
  ];
  for (final m in meds) {
    await s.saveMedicine(m);
  }
  // History: last 14 days mostly taken, a few missed.
  for (var i = 14; i >= 1; i--) {
    final day = today.subtract(Duration(days: i));
    for (final d in s.dosesForDay(day)) {
      final miss = (i + d.medicine.id!) % 6 == 0;
      await s.markDose(d, miss ? DoseStatus.missed : DoseStatus.taken);
    }
  }
  // Today: the first two doses taken.
  final todays = s.dosesForDay(today);
  for (final d in todays.take(2)) {
    await s.markDose(d, DoseStatus.taken);
  }
  await s.setSetting('streaks', '1');
  return s;
}

Widget _app(AppState s, Widget home, ThemeMode mode) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppState>.value(value: s),
      ChangeNotifierProvider<ProfileFilter>(create: (_) => ProfileFilter()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(s.theme.light),
      darkTheme: buildTheme(s.theme.dark),
      themeMode: mode,
      home: home,
    ),
  );
}

void main() {
  late AppState state;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('mt');
    await databaseFactory.setDatabasesPath(dir.path);
  });

  Future<void> shoot(WidgetTester tester, String name, Widget Function() home,
      {ThemeMode mode = ThemeMode.dark, Future<void> Function()? after}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    await tester.pumpWidget(_app(state, home(), mode));
    await tester.pump(const Duration(milliseconds: 100));
    if (after != null) await after();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('screens', (tester) async {
    await tester.runAsync(() async {
      await _loadFonts();
      state = await _demoState();
    });

    await shoot(tester, '01_today_dark', () => const HomeShell());
    await shoot(tester, '02_today_light', () => const HomeShell(), mode: ThemeMode.light);

    Future<void> tab(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pump(const Duration(milliseconds: 600));
    }

    await shoot(tester, '03_medicines', () => const HomeShell(), after: () => tab('Medicines'));
    await shoot(tester, '04_calendar', () => const HomeShell(), after: () => tab('Calendar'));
    await shoot(tester, '05_stats', () => const HomeShell(), after: () => tab('Stats'));
    await shoot(tester, '06_reports', () => const HomeShell(), after: () => tab('Reports'));

    final upcoming = state
        .dosesForDay(dateOnly(DateTime.now()))
        .where((d) => state.logFor(d) == null)
        .toList();
    final ringAt = upcoming.isNotEmpty ? upcoming.first.at : DateTime.now();
    await shoot(tester, '07_ring', () => RingScreen(at: ringAt, notifId: 1));
    await shoot(tester, '08_wizard', () => const MedicineWizard());
    await shoot(tester, '09_settings', () => const SettingsScreen());

    for (final th in ['blush', 'midnight', 'plum']) {
      await tester.runAsync(() => state.setSetting('theme', th));
      await shoot(tester, '10_today_$th', () => const HomeShell());
    }
    await tester.runAsync(() => state.setSetting('theme', 'neon'));

    // Let pending timers finish.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
