// Draws the main screens with example data into screenshot_test/goldens/.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscription_tracker/engine.dart';
import 'package:subscription_tracker/main.dart';
import 'package:subscription_tracker/screens/detail_screen.dart';
import 'package:subscription_tracker/screens/edit_screen.dart';
import 'package:subscription_tracker/screens/settings_screen.dart';
import 'package:subscription_tracker/screens/share_screen.dart';
import 'package:subscription_tracker/store.dart';
import 'package:subscription_tracker/theme.dart';

Future<ByteData> _bytes(String path) async =>
    ByteData.view(Uint8List.fromList(await File(path).readAsBytes()).buffer);

Future<void> _fonts() async {
  final f = FontLoader('Jakarta');
  for (final w in ['400Regular', '500Medium', '600SemiBold', '700Bold', '800ExtraBold']) {
    f.addFont(_bytes('assets/fonts/PlusJakartaSans_$w.ttf'));
  }
  await f.load();
  final which = await Process.run('which', ['flutter']);
  final root = File((which.stdout as String).trim()).parent.parent.path;
  final icons = FontLoader('MaterialIcons')
    ..addFont(_bytes('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

void main() {
  testWidgets('screens', (tester) async {
    await tester.runAsync(_fonts);
    clock = () => DateTime(2026, 12, 14, 9, 30);
    store = Store(null);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;

    Future<void> shoot(String name, Widget home, {bool dark = false, Future<void> Function()? act}) async {
      await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: buildTheme(dark ? themeById(store.look).dark : themeById(store.look).light),
          home: home));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 2));
      if (act != null) await act();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 2));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    }

    Future<void> scroll(double by) async {
      await tester.drag(find.byType(ListView).first, Offset(0, -by), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));
    }

    await shoot('00_empty', const Shell());
    store.loadExamples();
    await shoot('01_home_light', const Shell());
    await shoot('02_home_dark', const Shell(), dark: true);
    await shoot('03_future_light', const Shell(tab: 2));
    await shoot('04_future_dark', const Shell(tab: 2), dark: true);
    await shoot('05_future_list', const Shell(tab: 2), act: () => scroll(560));
    await shoot('06_future_off', const Shell(tab: 2), dark: true, act: () async {
      await tester.tap(find.byType(Switch).first);
      await tester.pump(const Duration(milliseconds: 500));
    });
    await shoot('07_future_goals', const Shell(tab: 2), act: () async {
      await scroll(560);
      await scroll(700);
    });
    await shoot('16_goal_line', const Shell(tab: 2), dark: true, act: () async {
      await scroll(560);
      await scroll(560);
      await tester.tap(find.text('Motorbike'));
      await tester.pump(const Duration(milliseconds: 300));
      await scroll(-3000);
      await tester.tapAt(const Offset(250, 250));
    });
    store.investOn = true;
    store.riseOn = true;
    store.changed();
    await shoot('08_future_invest', const Shell(tab: 2));
    store.investOn = false;
    store.riseOn = false;
    store.changed();
    await shoot('09_calendar', const Shell(tab: 1), dark: true);
    await shoot('10_all', const Shell(tab: 3), dark: true);
    await shoot('11_add', const EditScreen(), dark: true);
    await shoot('12_edit_dark', EditScreen(sub: store.subs[3]), dark: true);
    await shoot('13_detail', DetailScreen(id: store.subs.first.id), dark: true);
    await shoot('14_settings', const SettingsScreen(), dark: true);
    await shoot('15_share', ShareScreen(projection: store.projection(), year: 20), dark: true);

    await shoot('17_home_day', const Shell(), dark: true, act: () => tester.tap(find.text('16').first));
    await shoot('18_home_lower', const Shell(), dark: true, act: () => scroll(620));
    store.setStatus(store.subs[2], SubStatus.paused);
    await shoot('19_paused', DetailScreen(id: store.subs[2].id), dark: true);
    store.look = 'midnight';
    await shoot('21_home_cobalt', const Shell(), dark: true);
    store.look = 'night';
    await shoot('22_home_forest', const Shell());
    store.look = 'neon';

    // Small phone, large text: must not overflow.
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    for (final (n, t) in [('home', 0), ('calendar', 1), ('future', 2), ('all', 3)]) {
      await shoot('20_small_$n', Shell(tab: t));
    }
    await shoot('20_small_add', const EditScreen());
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
