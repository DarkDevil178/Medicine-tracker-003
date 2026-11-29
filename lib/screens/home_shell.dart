import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../theme/app_themes.dart';
import '../widgets/ui.dart';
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

  Widget _gfab(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    final p = AppColors.of(context);
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            gradient: p.accentGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(color: p.accent.withValues(alpha: 0.5), blurRadius: 20, offset: const Offset(0, 8)),
            ],
          ),
          child: Icon(icon, color: p.onAccent, size: 30),
        ),
      ),
    );
  }

  Widget? _fab(BuildContext context, int? filter) {
    switch (_tab) {
      case 0:
      case 1:
        return _gfab(context, Icons.add_rounded, t('Add medicine'), () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => MedicineWizard(profileId: filter)),
          ));
      case 2:
        return _gfab(context, Icons.event_available_rounded, t('Appointments'), () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AppointmentsScreen()),
          ));
      case 3:
        return _gfab(context, Icons.add_a_photo_rounded, t('Add report'), () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ReportEditScreen(profileId: filter)),
          ));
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
      extendBody: true,
      body: IndexedStack(index: _tab, children: pages),
      floatingActionButton: _fab(context, filter),
      bottomNavigationBar: GlassNavBar(
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
        items: [
          (Icons.today_outlined, Icons.today_rounded, t('Today')),
          (Icons.medication_outlined, Icons.medication_rounded, t('Medicines')),
          (Icons.calendar_month_outlined, Icons.calendar_month_rounded, t('Calendar')),
          (Icons.folder_outlined, Icons.folder_rounded, t('Reports')),
          (Icons.insights_outlined, Icons.insights_rounded, t('Stats')),
        ],
      ),
    );
  }
}
