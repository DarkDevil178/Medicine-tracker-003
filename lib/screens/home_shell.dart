import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import 'appointments_screen.dart';
import 'calendar_screen.dart';
import 'medicine_wizard.dart';
import 'medicines_screen.dart';
import 'reports_screen.dart';
import 'stats_screen.dart';
import 'today_screen.dart';

/// Bottom tabs: Today · Medicines · Calendar · Reports · Stats.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  Widget? _fab(BuildContext context, int? filter) {
    switch (_tab) {
      case 0:
      case 1:
        return FloatingActionButton.extended(
          heroTag: 'fab-med',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => MedicineWizard(profileId: filter)),
          ),
          icon: const Icon(Icons.add),
          label: Text(t('Add medicine')),
        );
      case 2:
        return FloatingActionButton.extended(
          heroTag: 'fab-appt',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AppointmentsScreen()),
          ),
          icon: const Icon(Icons.event_available),
          label: Text(t('Appointments')),
        );
      case 3:
        return FloatingActionButton.extended(
          heroTag: 'fab-report',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ReportEditScreen(profileId: filter)),
          ),
          icon: const Icon(Icons.add_a_photo_outlined),
          label: Text(t('Add report')),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = context.watch<ProfileFilter>().value;
    const pages = <Widget>[
      TodayScreen(),
      MedicinesScreen(),
      CalendarScreen(),
      ReportsScreen(),
      StatsScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      floatingActionButton: _fab(context, filter),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.today_outlined),
              selectedIcon: const Icon(Icons.today),
              label: t('Today')),
          NavigationDestination(
              icon: const Icon(Icons.medication_outlined),
              selectedIcon: const Icon(Icons.medication),
              label: t('Medicines')),
          NavigationDestination(
              icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon: const Icon(Icons.calendar_month),
              label: t('Calendar')),
          NavigationDestination(
              icon: const Icon(Icons.folder_outlined),
              selectedIcon: const Icon(Icons.folder),
              label: t('Reports')),
          NavigationDestination(
              icon: const Icon(Icons.insights_outlined),
              selectedIcon: const Icon(Icons.insights),
              label: t('Stats')),
        ],
      ),
    );
  }
}
