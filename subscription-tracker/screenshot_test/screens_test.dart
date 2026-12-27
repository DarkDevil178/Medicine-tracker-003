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
import 'package:subscription_tracker/screens/welcome_screen.dart';
import 'package:subscription_tracker/store.dart';
import 'package:subscription_tracker/theme.dart';

Future<ByteData> _bytes(String path) async =>
    ByteData.view(Uint8List.fromList(await File(path).readAsBytes()).buffer);

Future<void> _fonts() async {
  final f = FontLoader('Geist');
  for (final w in ['400Regular', '500Medium', '600SemiBold', '700Bold']) {
    f.addFont(_bytes('assets/fonts/Geist_$w.ttf'));
  }
  await f.load();
  await (FontLoader('Phosphor')..addFont(_bytes('assets/fonts/Phosphor.ttf'))).load();
  await (FontLoader('PhosphorFill')..addFont(_bytes('assets/fonts/Phosphor-Fill.ttf'))).load();
}

void main() {
  testWidgets('screens', (tester) async {
    await tester.runAsync(_fonts);
    debugDisableShadows = false;
    clock = () => DateTime(2026, 12, 14, 9, 30);
    store = Store(null);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;

    Future<void> shoot(String name, Widget home, {bool dark = false, Future<void> Function()? act}) async {
      await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          debugShowCheckedModeBanner: false,
          theme: buildTheme(dark, store.look),
          home: home));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 2));
      if (act != null) await act();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 2));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    }

    Future<void> page(double by) async {
      await tester.drag(find.byType(Scrollable).first, Offset(0, -by), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 600));
    }

    await shoot('w1_hello', const WelcomeScreen());
    await shoot('w2_taste', const WelcomeScreen(page: 1));
    await shoot('w3_you', const WelcomeScreen(page: 2));
    store.look = 'cobalt';
    await shoot('w4_cobalt', const WelcomeScreen());
    store.look = 'dusk';
    store.welcomed = true;
    store.name = 'Keerthana';
    await shoot('00_empty', const Shell());
    store.loadExamples();
    await shoot('01_home_light', const Shell());
    await shoot('02_home_dark', const Shell(), dark: true);
    await shoot('03_home_scrolled', const Shell(), act: () => page(520));
    await shoot('04_home_end', const Shell(), dark: true, act: () => page(1200));
    await shoot('05_future', const Shell(tab: 2), dark: true);
    await shoot('06_future_off', const Shell(tab: 2), act: () async {
      await page(300);
      await tester.tap(find.byType(Switch).first);
      await page(-600);
      await tester.tapAt(const Offset(255, 420));
    });
    await shoot('07_future_goals', const Shell(tab: 2), act: () => page(1010));
    store.investOn = true;
    store.riseOn = true;
    store.changed();
    await shoot('08_future_invest', const Shell(tab: 2), dark: true);
    store.investOn = false;
    store.riseOn = false;
    store.changed();
    await shoot('09_calendar_light', const Shell(tab: 1));
    await shoot('10_calendar_dark', const Shell(tab: 1), dark: true);
    await shoot('11_wallet_light', const Shell(tab: 3));
    await shoot('12_wallet_dark', const Shell(tab: 3), dark: true);
    await shoot('13_add', const EditScreen());
    await shoot('14_edit_dark', EditScreen(sub: store.subs[3]), dark: true);
    await shoot('15_detail_light', DetailScreen(id: store.subs.first.id));
    await shoot('16_settings', const SettingsScreen(), dark: true);
    await shoot('17_share', ShareScreen(projection: store.projection(), year: 20));
    store.setStatus(store.subs[2], SubStatus.paused);
    await shoot('18_paused', DetailScreen(id: store.subs[2].id), dark: true);
    for (final m in ['forest', 'cobalt', 'rose']) {
      store.look = m;
      await shoot('19_home_$m', const Shell(), dark: m != 'forest');
    }
    store.look = 'dusk';

    // Small phone, large text: must not overflow.
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    for (final (n, t) in [('home', 0), ('calendar', 1), ('future', 2), ('all', 3)]) {
      await shoot('20_small_$n', Shell(tab: t));
    }
    await shoot('20_small_add', const EditScreen());
    for (final i in [0, 1, 2]) {
      await shoot('20_small_w$i', WelcomeScreen(page: i));
    }
    debugDisableShadows = true;
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
