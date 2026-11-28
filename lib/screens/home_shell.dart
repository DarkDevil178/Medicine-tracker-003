import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'medicine_wizard.dart';
import 'medicines_screen.dart';
import 'today_screen.dart';

/// Bottom tabs: Today · Medicines · Calendar · Reports · Stats.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final filter = context.watch<ProfileFilter>().value;
    final pages = <Widget>[
      const TodayScreen(),
      const MedicinesScreen(),
      const _ComingSoon(
          icon: Icons.calendar_month,
          title: 'Calendar',
          text: 'Month view with coloured days arrives in Phase 3. Use the arrows on Today to see other days for now.'),
      const _ComingSoon(
          icon: Icons.folder_copy_outlined,
          title: 'Reports',
          text: 'Store prescriptions and lab reports as photos or PDFs. Arrives in Phase 4.'),
      const _ComingSoon(
          icon: Icons.insights,
          title: 'Stats',
          text: 'Adherence charts per profile arrive in Phase 3. Each medicine\'s page already shows its last 30 days.'),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      floatingActionButton: _tab <= 1
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MedicineWizard(profileId: filter)),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add medicine'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Today'),
          NavigationDestination(icon: Icon(Icons.medication_outlined), selectedIcon: Icon(Icons.medication), label: 'Medicines'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Calendar'),
          NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Stats'),
        ],
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 72, color: scheme.primary),
              const SizedBox(height: 16),
              Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
