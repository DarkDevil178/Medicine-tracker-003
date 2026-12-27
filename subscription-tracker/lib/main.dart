import 'package:flutter/material.dart';

import 'engine.dart';
import 'screens/calendar_screen.dart';
import 'screens/edit_screen.dart';
import 'screens/future_screen.dart';
import 'screens/home_screen.dart';
import 'screens/subs_screen.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
        theme: buildTheme(Pal.light),
        darkTheme: buildTheme(Pal.night),
        themeMode: store.theme,
        home: const Shell(),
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

  @override
  Widget build(BuildContext context) {
    final body = switch (_tab) {
      0 => HomeScreen(openFuture: () => setState(() => _tab = 2)),
      1 => const CalendarScreen(),
      2 => const FutureScreen(),
      _ => const SubsScreen(),
    };
    return Scaffold(
      body: body,
      floatingActionButton: _tab == 0 || _tab == 3
          ? Live((context) => _tab == 0 && store.subs.isEmpty
              ? const SizedBox.shrink() // the empty screen has its own button
              : FloatingActionButton.extended(
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute<void>(builder: (_) => const EditScreen())),
                  icon: const Icon(Icons.add),
                  label: const Text('Add')))
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Calendar'),
          NavigationDestination(
              icon: Icon(Icons.stacked_line_chart_rounded), label: '20 years'),
          NavigationDestination(
              icon: Icon(Icons.view_agenda_outlined),
              selectedIcon: Icon(Icons.view_agenda),
              label: 'All'),
        ],
      ),
    );
  }
}
