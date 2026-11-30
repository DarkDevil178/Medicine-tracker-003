import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../logic/schedule_engine.dart';
import '../l10n/strings.dart';
import '../logic/stats.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'medicine_detail_screen.dart';
import 'reliability_screen.dart';
import 'settings_screen.dart';

const skipReasons = [
  'Felt unwell',
  'Side effect',
  'Doctor said stop',
  'Ran out',
  'Forgot to carry',
  'Other',
];

/// Shared profile filter (null = everyone) used by Today and Medicines.
class ProfileFilter extends ValueNotifier<int?> {
  ProfileFilter() : super(null);
}

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime _day = dateOnly(DateTime.now());
  DateTime _lastToday = dateOnly(DateTime.now());
  int _dir = 1; // 1 = moved forward, -1 = moved back (week slide direction)
  Timer? _tick;

  void _goTo(DateTime d) {
    final d0 = dateOnly(d);
    final m0 = _day.subtract(Duration(days: _day.weekday - 1));
    final m1 = d0.subtract(Duration(days: d0.weekday - 1));
    setState(() {
      if (m1 != m0) _dir = m1.isAfter(m0) ? 1 : -1;
      _day = d0;
    });
  }

  @override
  void initState() {
    super.initState();
    // Refresh every minute so "next dose" and overdue states stay current.
    _tick = Timer.periodic(Duration(minutes: 1), (_) {
      if (!mounted) return;
      final now = dateOnly(DateTime.now());
      setState(() {
        // Follow midnight if the user was looking at "today".
        if (now != _lastToday) {
          if (_day == _lastToday) _day = now;
          _lastToday = now;
        }
      });
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  bool get _isToday => _day == dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filter = context.watch<ProfileFilter>().value;
    final now = DateTime.now();

    final doses = state
        .dosesForDay(_day)
        .where((d) => filter == null || d.profile.id == filter)
        .toList();
    final prnMeds = state.medicines
        .where((m) =>
            m.schedule.frequency == Frequency.asNeeded &&
            !m.isCompleted(_day) &&
            !m.isPausedOn(_day) &&
            (filter == null || m.profileId == filter))
        .toList();
    final lowStock = state.medicines
        .where((m) =>
            (filter == null || m.profileId == filter) &&
            !m.isCompleted(now) &&
            m.daysLeft() != null &&
            m.daysLeft()! <= m.refillDays)
        .toList();

    // Next dose group: earliest unmarked dose not more than 60 minutes late.
    List<PlannedDose> next = [];
    if (_isToday) {
      final pending = doses
          .where((d) =>
              state.logFor(d) == null &&
              d.at.isAfter(now.subtract(const Duration(minutes: 60))))
          .toList();
      if (pending.isNotEmpty) {
        final first = pending.first.at;
        next = pending.where((d) => d.at == first).toList();
      }
    }

    final groups = <String, List<PlannedDose>>{};
    for (final d in doses) {
      groups.putIfAbsent(_slot(d.at.hour), () => []).add(d);
    }

    final takenCount = doses.where((d) => state.logFor(d)?.status == DoseStatus.taken).length;
    var idx = 0;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _header(context, state)),
          SliverToBoxAdapter(child: _weekStrip(context)),
          const SliverToBoxAdapter(child: ProfileFilterBar()),
          if (_isToday) const SliverToBoxAdapter(child: PermissionStrip()),
          if (doses.isNotEmpty)
            SliverToBoxAdapter(
              child: FadeSlideIn(
                child: _HeroCard(
                  taken: takenCount,
                  total: doses.length,
                  next: next,
                  isToday: _isToday,
                ),
              ),
            ),
          if (lowStock.isNotEmpty && _isToday)
            SliverToBoxAdapter(child: _refillStrip(context, lowStock)),
          if (_isToday && state.nudgeEnabled && !state.elderlyMode)
            for (final n in Stats.nudges(state)
                .where((n) => filter == null || n.medicine.profileId == filter))
              SliverToBoxAdapter(child: _NudgeCard(nudge: n)),
          if (doses.isEmpty && prnMeds.isEmpty)
            SliverToBoxAdapter(child: _empty(context, state)),
          for (final entry in groups.entries) ...[
            SliverToBoxAdapter(
              child: SectionHeader(
                entry.key,
                trailing: CountBadge(
                    '${entry.value.where((d) => state.logFor(d)?.status == DoseStatus.taken).length}/${entry.value.length}'),
              ),
            ),
            SliverList.builder(
              itemCount: entry.value.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: FadeSlideIn(
                  index: idx++,
                  child: DoseTile(dose: entry.value[i], showProfile: filter == null),
                ),
              ),
            ),
          ],
          if (prnMeds.isNotEmpty) ...[
            SliverToBoxAdapter(child: SectionHeader(t('Take as needed'))),
            SliverList.builder(
              itemCount: prnMeds.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _PrnTile(medicine: prnMeds[i], day: _day),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 140)),
        ],
      ),
    );
  }

  String _slot(int hour) {
    if (hour < 12) return t('Morning');
    if (hour < 17) return t('Afternoon');
    if (hour < 21) return t('Evening');
    return t('Night');
  }

  Widget _header(BuildContext context, AppState state) {
    final p = AppColors.of(context);
    final h = DateTime.now().hour;
    final greet = h < 12
        ? t('Good morning')
        : h < 17
            ? t('Good afternoon')
            : t('Good evening');
    final me = state.profiles.isEmpty ? null : state.profiles.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 6),
      child: Row(
        children: [
          if (me != null) ...[
            ProfileAvatar(profile: me, size: 48),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greet,
                    style: TextStyle(
                        color: p.textSecondary, fontWeight: FontWeight.w600, fontSize: 14)),
                Text(
                  me == null ? t('Today\'s medicines') : '${me.name}!',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                ),
              ],
            ),
          ),
          GlassIconButton(
            icon: Icons.calendar_month_rounded,
            tooltip: t('Pick a date'),
            onTap: () async {
              final d = await pickDate(context, _day);
              if (d != null) _goTo(d);
            },
          ),
          const SizedBox(width: 10),
          GlassIconButton(
            icon: Icons.tune_rounded,
            tooltip: t('Settings'),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
    );
  }

  /// Month label, then the Monday-to-Sunday strip; slides between weeks.
  Widget _weekStrip(BuildContext context) {
    final p = AppColors.of(context);
    final today = dateOnly(DateTime.now());
    final monday = _day.subtract(Duration(days: _day.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final thisWeek = !today.isBefore(monday) && !today.isAfter(sunday);
    final label = monday.month == sunday.month
        ? '${t(monthShort[monday.month - 1])} ${monday.year}'
        : monday.year == sunday.year
            ? '${t(monthShort[monday.month - 1])} - ${t(monthShort[sunday.month - 1])} ${sunday.year}'
            : '${t(monthShort[monday.month - 1])} ${monday.year} - ${t(monthShort[sunday.month - 1])} ${sunday.year}';
    final reduce = MediaQuery.of(context).disableAnimations;
    final week = Row(
      key: ValueKey(monday),
      children: [
      for (var i = 0; i < 7; i++)
        Expanded(
          child: Builder(builder: (context) {
            final d = DateTime(monday.year, monday.month, monday.day + i);
            final sel = d == _day;
            final isToday = d == today;
            return GestureDetector(
              onTap: () => _goTo(d),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: sel ? p.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(t(weekdayShort[d.weekday - 1]),
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: sel ? p.onAccent.withValues(alpha: 0.85) : p.textSecondary)),
                    const SizedBox(height: 4),
                    Text('${d.day}',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: sel ? p.onAccent : p.text)),
                    const SizedBox(height: 4),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isToday
                            ? (sel ? p.onAccent : inkAccent(p))
                            : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 8, 4),
            child: SizedBox(
              height: 34,
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: reduce ? 0 : 220),
                      layoutBuilder: (cur, prev) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [...prev, if (cur != null) cur],
                      ),
                      child: Text(label,
                          key: ValueKey(label),
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700, color: p.text)),
                    ),
                  ),
                  if (!thisWeek || _day != today)
                    TextButton(
                      onPressed: () => _goTo(today),
                      style: TextButton.styleFrom(
                        foregroundColor: inkAccent(p),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(t('Today')),
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              _arrow(Icons.chevron_left_rounded,
                  () => _goTo(_day.subtract(const Duration(days: 7)))),
              Expanded(
                child: GestureDetector(
                  onHorizontalDragEnd: (e) {
                    final v = e.primaryVelocity ?? 0;
                    if (v < -250) _goTo(_day.add(const Duration(days: 7)));
                    if (v > 250) _goTo(_day.subtract(const Duration(days: 7)));
                  },
                  child: ClipRect(
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: reduce ? 0 : 280),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) {
                        final incoming = child.key == ValueKey(monday);
                        final from = incoming ? 0.35 * _dir : -0.35 * _dir;
                        return FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(begin: Offset(from, 0), end: Offset.zero)
                                .animate(anim),
                            child: child,
                          ),
                        );
                      },
                      child: week,
                    ),
                  ),
                ),
              ),
              _arrow(Icons.chevron_right_rounded,
                  () => _goTo(_day.add(const Duration(days: 7)))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _arrow(IconData icon, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 20),
          child: Icon(icon, size: 22, color: AppColors.of(context).textSecondary),
        ),
      );

  Widget _refillStrip(BuildContext context, List<Medicine> meds) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderColor: StatusColors.refill.withValues(alpha: 0.5),
        child: Row(
          children: [
            const IconBubble(icon: Icons.inventory_2_rounded, color: StatusColors.refill, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('Refill soon'),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  Text(
                    meds.map((m) => '${m.name} · ${tf('{n} days', {'n': m.daysLeft()})}').join('\n'),
                    style: TextStyle(fontSize: 13, color: AppColors.of(context).textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(BuildContext context, AppState state) {
    final p = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
      child: FadeSlideIn(
        child: GlassCard(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
          child: Column(
            children: [
              ProgressRing(
                value: 0,
                size: 110,
                child: IconBubble(icon: Icons.medication_rounded, size: 58, color: p.accent),
              ),
              const SizedBox(height: 18),
              Text(
                state.medicines.isEmpty ? t('Add your first medicine') : t('Nothing scheduled'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                state.medicines.isEmpty
                    ? t('Tap the + button below to add a medicine and its times.')
                    : t('No doses on this day.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: p.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today summary: type-led count, accent ring and the next dose.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.taken, required this.total, required this.next, required this.isToday});
  final int taken;
  final int total;
  final List<PlannedDose> next;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final p = AppColors.of(context);
    final state = context.read<AppState>();
    final ink = inkAccent(p);
    final value = total == 0 ? 0.0 : taken / total;
    String? when;
    if (next.isNotEmpty) {
      final diff = next.first.at.difference(DateTime.now());
      when = diff.isNegative
          ? tf('Due {n} min ago', {'n': -diff.inMinutes})
          : diff.inMinutes < 1
              ? t('Due now')
              : diff.inHours >= 1
                  ? tf('In {h} h {m} min', {'h': diff.inHours, 'm': diff.inMinutes % 60})
                  : tf('In {n} min', {'n': diff.inMinutes});
    }
    final multi = next.map((x) => x.profile.id).toSet().length > 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isToday ? t('Today') : t('Doses taken'),
                          style: TextStyle(
                              color: p.textSecondary, fontWeight: FontWeight.w600, fontSize: 14)),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(
                              text: '$taken',
                              style: TextStyle(
                                  fontSize: 44, fontWeight: FontWeight.w800, letterSpacing: -1.5, color: p.text)),
                          TextSpan(
                              text: ' / $total',
                              style: TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w700, color: p.textSecondary)),
                        ]),
                      ),
                      Text(
                        taken == total && total > 0 ? t('All done') : tf('{a} of {b} taken', {'a': taken, 'b': total}),
                        style: TextStyle(
                            color: taken == total && total > 0 ? StatusColors.taken : p.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
                ProgressRing(
                  value: value,
                  size: 84,
                  stroke: 9,
                  child: Text('${(value * 100).round()}%',
                      style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            if (next.isNotEmpty) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.alarm_rounded, color: ink, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                              '${t('Next dose')}  ${formatMinutes(next.first.at.hour * 60 + next.first.at.minute)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 14)),
                        ),
                        Text(when ?? '',
                            style: TextStyle(color: p.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final d in next.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${d.medicine.displayName}  ${d.medicine.doseText}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (multi)
                              Text(d.profile.name,
                                  style: TextStyle(color: p.textSecondary, fontSize: 13)),
                          ],
                        ),
                      ),
                    if (next.length > 3)
                      Text('+${next.length - 3}', style: TextStyle(color: p.textSecondary)),
                    Text(next.first.foodLabel, style: TextStyle(color: p.textSecondary, fontSize: 13)),
                    const SizedBox(height: 12),
                    GradientButton(
                      label: next.length > 1 ? t('Take all now') : t('Take now'),
                      icon: Icons.check_rounded,
                      height: 50,
                      onPressed: () async {
                        for (final d in next) {
                          await state.markDose(d, DoseStatus.taken);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "All" plus one chip per profile.
class ProfileFilterBar extends StatelessWidget {
  const ProfileFilterBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filter = context.watch<ProfileFilter>();
    if (state.profiles.length < 2) return const SizedBox(height: 4);
    final p = AppColors.of(context);
    Widget chip({required bool selected, required String label, required Widget lead, required VoidCallback onTap}) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
            decoration: BoxDecoration(
              color: selected ? p.accentSoft : p.surface,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: selected ? Colors.transparent : p.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                lead,
                const SizedBox(width: 8),
                Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: selected ? inkAccent(p) : p.text)),
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          chip(
            selected: filter.value == null,
            label: t('All'),
            lead: CircleAvatar(
              radius: 15,
              backgroundColor: filter.value == null
                  ? p.accent
                  : p.accentSoft,
              child: Icon(Icons.groups_rounded,
                  size: 18, color: filter.value == null ? p.onAccent : inkAccent(p)),
            ),
            onTap: () => filter.value = null,
          ),
          for (final pr in state.profiles)
            chip(
              selected: filter.value == pr.id,
              label: pr.name,
              lead: AnimatedAvatar(
                  avatar: pr.avatar, color: profileColor(context, pr), size: 30, animate: false),
              onTap: () => filter.value = pr.id,
            ),
        ],
      ),
    );
  }
}

class DoseTile extends StatelessWidget {
  const DoseTile({super.key, required this.dose, this.showProfile = true});
  final PlannedDose dose;
  final bool showProfile;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final log = state.logFor(dose);
    final m = dose.medicine;
    final now = DateTime.now();
    final isLate = log == null && now.isAfter(dose.at.add(Duration(minutes: 60)));

    final p = AppColors.of(context);
    Widget trailing;
    if (log == null || log.status == DoseStatus.missed) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (log == null)
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => skipWithReason(context, dose),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.close_rounded, color: p.textSecondary, size: 22),
              ),
            ),
          const SizedBox(width: 4),
          Tooltip(
            message: log == null ? t('Taken') : t('Taken late'),
            child: GestureDetector(
              onTap: () => state.markDose(dose, DoseStatus.taken),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: p.accent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.check_rounded, color: p.onAccent, size: 26),
              ),
            ),
          ),
        ],
      );
    } else if (log.status == DoseStatus.taken) {
      trailing = const PopTick(size: 34);
    } else {
      trailing = StatusChip(label: t('Skipped'), color: StatusColors.skipped);
    }

    final done = log != null && log.status != DoseStatus.missed;
    final tile = AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: done ? 0.72 : 1,
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        radius: 20,
        borderColor: log?.status == DoseStatus.missed
            ? StatusColors.missed.withValues(alpha: 0.55)
            : (m.critical && log == null ? StatusColors.missed.withValues(alpha: 0.35) : null),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => MedicineDetailScreen(medicineId: m.id!))),
        onLongPress: log == null ? null : () => _undoMenu(context, state, log),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                PillIcon(medicine: m, size: 52),
                if (showProfile)
                  Positioned(
                    right: -6,
                    bottom: -6,
                    child: AnimatedAvatar(
                      avatar: dose.profile.avatar,
                      color: profileColor(context, dose.profile),
                      size: 24,
                      animate: false,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded,
                          size: 13, color: isLate ? StatusColors.missed : inkAccent(p)),
                      const SizedBox(width: 4),
                      Text(formatMinutes(dose.at.hour * 60 + dose.at.minute),
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isLate ? StatusColors.missed : inkAccent(p))),
                      if (m.critical) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.priority_high_rounded, size: 14, color: StatusColors.missed),
                      ],
                      if (showProfile) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text('· ${dose.profile.name}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: p.textSecondary)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(m.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        decoration: log?.status == DoseStatus.taken ? TextDecoration.lineThrough : null,
                        decorationColor: p.textSecondary,
                      )),
                  const SizedBox(height: 3),
                  Text(
                    [m.doseText, if (m.purpose.isNotEmpty) m.purpose].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                  Text(
                    dose.foodLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                  ),
                  if (log != null && log.status == DoseStatus.taken)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          tf('Taken at {time}', {'time': formatMinutes(log.actionAt.hour * 60 + log.actionAt.minute)}),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700, color: StatusColors.taken)),
                    ),
                  if (log?.status == DoseStatus.missed)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: StatusChip(label: t('Missed'), color: StatusColors.missed),
                    ),
                  if (isLate)
                    Text(t('Not marked yet'),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: StatusColors.missed)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );

    if (log != null) return tile;
    return Dismissible(
      key: ValueKey('dose-${dose.key}'),
      background: _swipeBg(Alignment.centerLeft, StatusColors.taken, Icons.check, t('Taken')),
      secondaryBackground:
          _swipeBg(Alignment.centerRight, StatusColors.skipped, Icons.close, t('Skip')),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          await state.markDose(dose, DoseStatus.taken);
        } else {
          await skipWithReason(context, dose);
        }
        return false;
      },
      child: tile,
    );
  }

  Widget _swipeBg(Alignment a, Color c, IconData icon, String label) {
    return Container(
      alignment: a,
      padding: EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, color: c), SizedBox(width: 6), Text(label)],
      ),
    );
  }

  void _undoMenu(BuildContext context, AppState state, DoseLog log) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.undo),
              title: Text(t('Undo')),
              subtitle: Text(t('Mark this dose as not done yet')),
              onTap: () {
                Navigator.pop(ctx);
                state.clearDose(dose);
              },
            ),
            if (log.status != DoseStatus.taken)
              ListTile(
                leading: Icon(Icons.check),
                title: Text(t('Change to taken')),
                onTap: () {
                  Navigator.pop(ctx);
                  state.markDose(dose, DoseStatus.taken);
                },
              ),
            if (log.status != DoseStatus.skipped)
              ListTile(
                leading: Icon(Icons.close),
                title: Text(t('Change to skipped')),
                onTap: () {
                  Navigator.pop(ctx);
                  skipWithReason(context, dose);
                },
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> skipWithReason(BuildContext context, PlannedDose dose) async {
  final state = context.read<AppState>();
  final reason = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text(t('Why skip this dose?'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          for (final r in skipReasons)
            ListTile(title: Text(t(r)), onTap: () => Navigator.pop(ctx, r)),
          ListTile(
            title: Text(t('No reason')),
            onTap: () => Navigator.pop(ctx, ''),
          ),
        ],
      ),
    ),
  );
  if (reason == null) return;
  await state.markDose(dose, DoseStatus.skipped, reason: reason);
}

class _PrnTile extends StatelessWidget {
  const _PrnTile({required this.medicine, required this.day});
  final Medicine medicine;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final m = medicine;
    final logs = state.prnLogs(m, day);
    final last = state.lastPrnLog(m);
    final p = state.profileById(m.profileId);

    return SectionCard(
      padding: EdgeInsets.all(12),
      child: Row(
        children: [
          PillIcon(medicine: m),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.displayName,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(
                  '${p?.name ?? ''} · ${m.doseText} · ${tf('{a} of {b} today', {'a': logs.length, 'b': m.schedule.maxPerDay})}',
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                if (last != null)
                  Text(
                    '${t('Last')}: ${formatDateShort(last.scheduledAt)} ${formatMinutes(last.scheduledAt.hour * 60 + last.scheduledAt.minute)}',
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          GradientButton(
            label: t('Log dose'),
            expand: false,
            height: 44,
            fontSize: 14,
            onPressed: () => _log(context, state, logs, last),
          ),
        ],
      ),
    );
  }

  Future<void> _log(BuildContext context, AppState state, List<DoseLog> today,
      DoseLog? last) async {
    final m = medicine;
    final warnings = <String>[];
    if (today.length >= m.schedule.maxPerDay) {
      warnings.add(tf('Already {a} doses today (max {b}).', {'a': today.length, 'b': m.schedule.maxPerDay}));
    }
    if (last != null) {
      final gap = DateTime.now().difference(last.scheduledAt);
      if (gap.inMinutes < m.schedule.minGapHours * 60) {
        final h = gap.inMinutes ~/ 60;
        final mins = gap.inMinutes % 60;
        warnings.add(tf('Last dose was {h} h {m} min ago. Minimum gap is {g} hours.',
            {'h': h, 'm': mins, 'g': m.schedule.minGapHours}));
      }
    }
    if (warnings.isNotEmpty) {
      final ok = await confirm(context, t('Take anyway?'), warnings.join('\n\n'),
          ok: t('Log dose'));
      if (!ok) return;
    }
    await state.logPrn(m);
  }
}

class _NudgeCard extends StatelessWidget {
  const _NudgeCard({required this.nudge});
  final Nudge nudge;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final p = state.profileById(nudge.medicine.profileId);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SectionCard(
        color: scheme.primary.withValues(alpha: 0.10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: scheme.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(t('Move this reminder?'),
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            SizedBox(height: 6),
            Text(tf(
                '{who} usually takes {med} around {usual}. Move the reminder from {from}?',
                {
                  'who': p?.name ?? '',
                  'med': nudge.medicine.name,
                  'usual': formatMinutes(nudge.toMinutes),
                  'from': formatMinutes(nudge.fromMinutes),
                })),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => state.setSetting(nudge.key, dateKey(DateTime.now())),
                  child: Text(t('Keep')),
                ),
                SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    await state.moveDoseTime(nudge.medicine, nudge.time, nudge.toMinutes);
                    await state.setSetting(nudge.key, dateKey(DateTime.now()));
                  },
                  child: Text(tf('Move to {t}', {'t': formatMinutes(nudge.toMinutes)})),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
