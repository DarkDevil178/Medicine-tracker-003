import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
import '../data/models.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';
import 'medicine_detail_screen.dart';
import 'today_screen.dart';

class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key});

  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  String _tab = 'active';

  String _statusOf(Medicine m) {
    final now = DateTime.now();
    if (m.isCompleted(now)) return 'completed';
    if (m.isPausedOn(now)) return 'paused';
    return 'active';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filter = context.watch<ProfileFilter>().value;
    final meds = state.medicines
        .where((m) => (filter == null || m.profileId == filter) && _statusOf(m) == _tab)
        .toList();
    final byProfile = <int, List<Medicine>>{};
    for (final m in meds) {
      byProfile.putIfAbsent(m.profileId, () => []).add(m);
    }

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(t('Medicines'),
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ),
          ),
          SliverToBoxAdapter(child: ProfileFilterBar()),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'active', label: Text(t('Active'))),
                  ButtonSegment(value: 'paused', label: Text(t('Paused'))),
                  ButtonSegment(value: 'completed', label: Text(t('Completed'))),
                ],
                selected: {_tab},
                onSelectionChanged: (v) => setState(() => _tab = v.first),
              ),
            ),
          ),
          if (meds.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Text(
                  _tab == 'active'
                      ? t('No medicines yet. Tap + to add one.')
                      : t('Nothing here.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
            ),
          for (final entry in byProfile.entries) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    if (state.profileById(entry.key) != null)
                      ProfileAvatar(profile: state.profileById(entry.key)!, size: 28),
                    SizedBox(width: 10),
                    Text(state.profileById(entry.key)?.name ?? '',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
            SliverList.builder(
              itemCount: entry.value.length,
              itemBuilder: (context, i) => Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: MedicineCard(medicine: entry.value[i]),
              ),
            ),
          ],
          SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

class MedicineCard extends StatelessWidget {
  const MedicineCard({super.key, required this.medicine});
  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final m = medicine;
    final scheme = Theme.of(context).colorScheme;
    final left = m.daysLeft();
    Widget? badge;
    if (left != null) {
      if (m.stock != null && m.stock! <= 0) {
        badge = StatusChip(label: t('Out of stock'), color: StatusColors.missed);
      } else if (left <= m.refillDays) {
        badge = StatusChip(label: '${t('Refill soon')} · ${tf('{n} days', {'n': left})}', color: StatusColors.refill);
      } else {
        badge = StatusChip(label: tf('{n} days left', {'n': left}), color: StatusColors.taken);
      }
    }
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => MedicineDetailScreen(medicineId: m.id!))),
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Row(
            children: [
              PillIcon(medicine: m, size: 48),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.displayName,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text(
                      [
                        m.doseText,
                        if (m.purpose.isNotEmpty) m.purpose,
                        m.schedule.summary(),
                      ].join(' · '),
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                    if (badge != null) ...[SizedBox(height: 8), badge],
                  ],
                ),
              ),
              Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
