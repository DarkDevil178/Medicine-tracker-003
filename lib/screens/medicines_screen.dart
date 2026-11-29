import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
import '../data/models.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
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
              padding: EdgeInsets.fromLTRB(22, 18, 20, 4),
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
                child: FadeSlideIn(index: i, child: MedicineCard(medicine: entry.value[i])),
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
    final p = AppColors.of(context);
    final left = m.daysLeft();
    Color stockColor = StatusColors.taken;
    String? stockLabel;
    double? stockValue;
    if (left != null) {
      stockValue = (left / 30).clamp(0.0, 1.0);
      if (m.stock != null && m.stock! <= 0) {
        stockColor = StatusColors.missed;
        stockLabel = t('Out of stock');
      } else if (left <= m.refillDays) {
        stockColor = StatusColors.refill;
        stockLabel = '${t('Refill soon')} · ${tf('{n} days', {'n': left})}';
      } else {
        stockLabel = tf('{n} days left', {'n': left});
      }
    }
    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => MedicineDetailScreen(medicineId: m.id!))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PillIcon(medicine: m, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        CountBadge(m.doseText, color: p.accent2),
                        CountBadge(m.schedule.summary(), color: p.accent),
                        if (m.purpose.isNotEmpty) CountBadge(t(m.purpose), color: StatusColors.taken),
                        if (m.critical) CountBadge(t('Critical'), color: StatusColors.missed),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textSecondary),
            ],
          ),
          if (stockValue != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.inventory_2_rounded, size: 15, color: stockColor),
                const SizedBox(width: 6),
                Text(stockLabel ?? '',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: stockColor)),
                const Spacer(),
                Text('${formatAmount(m.stock!)} ${m.form.unit(m.stock!)}',
                    style: TextStyle(fontSize: 12, color: p.textSecondary)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: stockValue),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => Stack(
                  children: [
                    Container(height: 8, color: p.textSecondary.withValues(alpha: 0.15)),
                    FractionallySizedBox(
                      widthFactor: v,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [stockColor, Color.lerp(stockColor, Colors.white, 0.3)!]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
