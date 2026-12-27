import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'engine.dart';
import 'icons.dart';
import 'screens/calendar_screen.dart';
import 'screens/edit_screen.dart';
import 'screens/future_screen.dart';
import 'screens/home_screen.dart';
import 'screens/wallet_screen.dart';
import 'screens/welcome_screen.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  store = await Store.open();
  runApp(const App());
  store.changed();
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => Live((_) => MaterialApp(
        title: 'Subscription Tracker',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(false, store.look),
        darkTheme: buildTheme(true, store.look),
        themeMode: store.theme,
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: store.welcomed ? const Shell() : const WelcomeScreen(),
        ),
      ));
}

class Shell extends StatefulWidget {
  final int tab;
  const Shell({super.key, this.tab = 0});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  late int _tab = widget.tab;
  DateTime _seen = today;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The app may have been left open overnight.
    if (state == AppLifecycleState.resumed && today != _seen) {
      _seen = today;
      store.changed();
    }
  }

  void _go(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_tab) {
      0 => HomeScreen(openTab: _go),
      1 => const CalendarScreen(),
      2 => const FutureScreen(),
      _ => const WalletScreen(),
    };
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (done, _) {
        if (!done) setState(() => _tab = 0);
      },
      child: Scaffold(
        extendBody: true,
        body: AnimatedSwitcher(
          duration: Duration(milliseconds: still(context) ? 0 : 260),
          child: KeyedSubtree(key: ValueKey(_tab), child: body),
        ),
        bottomNavigationBar: Dock(
          index: _tab,
          onGo: _go,
          onAdd: () => Navigator.push(context, to<void>(const EditScreen())),
        ),
      ),
    );
  }
}

/// Floating bar: four places, with Add in the middle.
class Dock extends StatelessWidget {
  final int index;
  final ValueChanged<int> onGo;
  final VoidCallback onAdd;
  const Dock({super.key, required this.index, required this.onGo, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget item(int i, IconData icon, IconData fill, String label) {
      final on = i == index;
      return Expanded(
        child: Press(
          label: label,
          selected: on,
          onTap: () => onGo(i),
          child: SizedBox(
            height: 68,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Icon(on ? fill : icon,
                    key: ValueKey(on), size: 25, color: on ? p.accentInk : p.mute),
              ),
              const SizedBox(height: 4),
              Text(label,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                      color: on ? p.ink : p.mute)),
            ]),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFF06161D).withValues(alpha: p.dark ? 0.5 : 0.14),
                  blurRadius: 28,
                  offset: const Offset(0, 10)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.84),
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: Pal.white.withValues(alpha: p.dark ? 0.09 : 0.7)),
                ),
                child: Row(children: [
                  item(0, Ph.house, Ph.houseFill, 'Home'),
                  item(1, Ph.calendarDots, Ph.calendarDotsFill, 'Calendar'),
                  Press(
                    label: 'Add subscription',
                    onTap: onAdd,
                    child: Container(
                      width: 54,
                      height: 54,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                      child: Icon(Ph.plus, size: 25, color: p.onAccent),
                    ),
                  ),
                  item(2, Ph.chartLineUp, Ph.chartLineUpFill, '20 years'),
                  item(3, Ph.wallet, Ph.walletFill, 'Wallet'),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
