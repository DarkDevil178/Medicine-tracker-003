import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../platform/native_bridge.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';

/// Full-screen emergency card, also reachable from the lock-screen notification.
class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final shown = state.profiles.where((p) => p.hasEmergencyInfo).toList();
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) NativeBridge.releaseLock();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(t('Emergency card')),
          backgroundColor: StatusColors.missed,
          foregroundColor: Colors.white,
        ),
        body: shown.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    t('No emergency information yet. Add it in Settings > Profiles.'),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final p in shown) ...[
                    _card(context, state, p),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _card(BuildContext context, AppState state, Profile p) {
    final meds = state.medicines
        .where((m) => m.profileId == p.id && !m.isCompleted(DateTime.now()))
        .map((m) => '${m.displayName} (${m.doseText}, ${m.schedule.summary()})')
        .toList();
    Widget row(String label, String value) => value.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
                Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ],
            ),
          );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProfileAvatar(profile: p, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${p.name}${p.age == null ? '' : ', ${p.age}'}',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          row(t('Blood group'), p.bloodGroup),
          row(t('Allergies'), p.allergies),
          row(t('Conditions'), p.conditions),
          row(t('Emergency contacts'), p.emergencyContacts),
          row(t('Doctor\'s phone'), p.doctorPhone),
          row(t('Current medicines'), meds.join('\n')),
        ],
      ),
    );
  }
}
