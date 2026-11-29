import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../logic/stats.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'today_screen.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filter = context.watch<ProfileFilter>().value;
    final scheme = Theme.of(context).colorScheme;
    final pal = AppColors.of(context);
    final r = Stats.compute(state, _days, filter);
    final adherence = r.adherence;
    final streak = state.streaksEnabled ? Stats.streak(state, filter) : 0;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 20, 4),
            child: Text(t('Stats'),
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
          ),
          const ProfileFilterBar(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 7, label: Text(t('Week'))),
                ButtonSegment(value: 30, label: Text(t('Month'))),
                ButtonSegment(value: 90, label: Text(t('3 months'))),
              ],
              selected: {_days},
              onSelectionChanged: (v) => setState(() => _days = v.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FadeSlideIn(
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    ProgressRing(
                      value: adherence ?? 0,
                      size: 124,
                      stroke: 14,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(adherence == null ? '–' : '${(adherence * 100).round()}%',
                              style: const TextStyle(
                                  fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1)),
                          Text(t('Doses taken'),
                              style: TextStyle(fontSize: 11, color: pal.textSecondary)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('Daily adherence'),
                              style: TextStyle(
                                  color: pal.textSecondary, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text('${r.taken} / ${r.scheduled}',
                              style: const TextStyle(
                                  fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1.2)),
                          const SizedBox(height: 6),
                          CountBadge(
                            r.notTaken.isEmpty
                                ? t('Nothing missed. Well done!')
                                : tf('Missed and skipped ({n})', {'n': r.notTaken.length}),
                            color: r.notTaken.isEmpty ? StatusColors.taken : StatusColors.missed,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: FadeSlideIn(
                    index: 1,
                    child: StatTile(
                      color: pal.profileColors[1 % pal.profileColors.length],
                      icon: Icons.timer_rounded,
                      label: t('On time (within 30 min)'),
                      value: r.onTimeRate == null ? '–' : '${(r.onTimeRate! * 100).round()}%',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FadeSlideIn(
                    index: 2,
                    child: StatTile(
                      color: state.streaksEnabled ? StatusColors.refill : pal.profileColors[2 % pal.profileColors.length],
                      icon: state.streaksEnabled ? Icons.local_fire_department_rounded : Icons.check_circle_rounded,
                      label: state.streaksEnabled ? t('Streaks and badges') : t('Doses taken'),
                      value: state.streaksEnabled ? '$streak' : '${r.taken}',
                      sub: state.streaksEnabled ? tf('{n} day streak', {'n': streak}) : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (state.streaksEnabled) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _StreakCard(streak: streak),
            ),
          ],
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FadeSlideIn(
              index: 3,
              child: GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(t('Daily adherence'),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                        ),
                        CountBadge(adherence == null ? '–' : '${(adherence * 100).round()}%'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AreaChart(
                      values: r.days.map((d) => d.adherence).toList(),
                      labels: r.days
                          .map((d) => _days <= 7
                              ? t(weekdayShort[d.day.weekday - 1])
                              : '${d.day.day}/${d.day.month}')
                          .toList(),
                      height: 170,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('By medicine'),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(t('Lowest first, so the one that needs attention is on top.'),
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  if (r.medicines.isEmpty)
                    Text(t('No doses in this period yet.'),
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  for (final ms in r.medicines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          PillIcon(medicine: ms.medicine, size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ms.medicine.displayName,
                                    style: const TextStyle(fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: ms.adherence,
                                    minHeight: 10,
                                    color: _colorFor(ms.adherence),
                                    backgroundColor: _colorFor(ms.adherence).withValues(alpha: 0.15),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('${(ms.adherence * 100).round()}%',
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tf('Missed and skipped ({n})', {'n': r.notTaken.length}),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 8),
                  if (r.notTaken.isEmpty)
                    Text(t('Nothing missed. Well done!'),
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  for (final (d, log) in r.notTaken.take(40))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            log?.status == DoseStatus.skipped
                                ? Icons.remove_circle
                                : Icons.cancel,
                            size: 18,
                            color: log?.status == DoseStatus.skipped
                                ? StatusColors.skipped
                                : StatusColors.missed,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${formatDateShort(d.at)} ${formatMinutes(d.at.hour * 60 + d.at.minute)} · '
                              '${filter == null ? '${d.profile.name} · ' : ''}${d.medicine.name}'
                              '${log?.status == DoseStatus.skipped ? ' · ${t('Skipped')}' : ' · ${t('Missed')}'}'
                              '${(log?.reason ?? '').isEmpty ? '' : ' (${t(log!.reason)})'}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _colorFor(double a) {
    if (a >= 0.9) return StatusColors.taken;
    if (a >= 0.7) return StatusColors.refill;
    return StatusColors.missed;
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.days});
  final List<DayStat> days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final showLabels = days.length <= 7;
    final labelEvery = days.length <= 7 ? 1 : (days.length <= 31 ? 7 : 15);
    return LayoutBuilder(builder: (context, c) {
      final gap = days.length <= 7 ? 10.0 : (days.length <= 31 ? 3.0 : 1.0);
      final barW = math.max(2.0, (c.maxWidth - gap * (days.length - 1)) / days.length);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            SizedBox(
              width: barW,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: days[i].adherence ?? 0),
                        duration: Duration(milliseconds: 400 + i * 10),
                        builder: (context, v, _) => FractionallySizedBox(
                          heightFactor: days[i].adherence == null ? 0.04 : math.max(0.04, v),
                          child: Container(
                            decoration: BoxDecoration(
                              color: days[i].adherence == null
                                  ? scheme.outlineVariant
                                  : (days[i].adherence! >= 0.999
                                      ? StatusColors.taken
                                      : days[i].adherence! > 0
                                          ? StatusColors.refill
                                          : StatusColors.missed),
                              borderRadius: BorderRadius.circular(barW > 6 ? 6 : 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 16,
                    child: (showLabels || i % labelEvery == 0)
                        ? OverflowBox(
                            maxWidth: 40,
                            child: Text(
                              showLabels
                                  ? t(weekdayShort[days[i].day.weekday - 1])
                                  : '${days[i].day.day}/${days[i].day.month}',
                              style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ],
      );
    });
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});
  final int streak;

  static const badges = [7, 30, 100, 365];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                builder: (context, v, child) => Transform.scale(scale: v, child: child),
                child: const Icon(Icons.local_fire_department, color: StatusColors.refill, size: 40),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tf('{n} day streak', {'n': streak}),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  Text(t('Days in a row with every dose taken'),
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final b in badges)
                Column(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: streak >= b
                          ? StatusColors.refill
                          : scheme.outlineVariant.withValues(alpha: 0.4),
                      child: Icon(Icons.emoji_events,
                          color: streak >= b ? Colors.white : scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Text(tf('{n} days', {'n': b}), style: const TextStyle(fontSize: 12)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
