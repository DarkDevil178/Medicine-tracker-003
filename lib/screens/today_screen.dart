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
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Refresh every minute so "next dose" and overdue states stay current.
    _tick = Timer.periodic(Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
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
              if (d != null) setState(() => _day = dateOnly(d));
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

  /// Monday-to-Sunday strip for the selected week.
  Widget _weekStrip(BuildContext context) {
    final p = AppColors.of(context);
    final today = dateOnly(DateTime.now());
    final monday = _day.subtract(Duration(days: _day.weekday - 1));
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
      child: Row(
        children: [
          _arrow(Icons.chevron_left_rounded,
              () => setState(() => _day = _day.subtract(const Duration(days: 7)))),
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Builder(builder: (context) {
                final d = DateTime(monday.year, monday.month, monday.day + i);
                final sel = d == _day;
                final isToday = d == today;
                return GestureDetector(
                  onTap: () => setState(() => _day = d),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      gradient: sel ? p.accentGradient : null,
                      color: sel ? null : p.glass,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: sel ? Colors.transparent : p.glassBorder),
                      boxShadow: sel
                          ? [
                              BoxShadow(
                                  color: p.accent.withValues(alpha: 0.4),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6))
                            ]
                          : null,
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
                                ? (sel ? p.onAccent : p.accent)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          _arrow(Icons.chevron_right_rounded,
              () => setState(() => _day = _day.add(const Duration(days: 7)))),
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

/// Gradient hero: progress ring, counts and the next dose with a Take button.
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
    const ink = Colors.white;
    final c1 = deepen(p.accent);
    final c2 = deepen(p.accent2);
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c1, c2],
          ),
          boxShadow: [
            BoxShadow(
                color: c1.withValues(alpha: 0.35), blurRadius: 26, offset: const Offset(0, 10)),
          ],
        ),
        child: Stack(
          children: [
            // Decorative circles.
            Positioned(
              right: -40,
              top: -50,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.10)),
              ),
            ),
            Positioned(
              left: -30,
              bottom: -60,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.07)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ProgressRing(
                        value: value,
                        size: 96,
                        stroke: 10,
                        colors: [Colors.white, Colors.white.withValues(alpha: 0.85)],
                        trackColor: Colors.white.withValues(alpha: 0.22),
                        child: Text('${(value * 100).round()}%',
                            style: TextStyle(
                                color: ink, fontSize: 22, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(isToday ? t('Today') : t('Doses taken'),
                                style: TextStyle(
                                    color: ink.withValues(alpha: 0.8),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13)),
                            const SizedBox(height: 2),
                            Text(tf('{a} of {b} taken', {'a': taken, 'b': total}),
                                style: TextStyle(
                                    color: ink,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6)),
                            if (taken == total && total > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Row(
                                  children: [
                                    Icon(Icons.celebration_rounded, color: ink, size: 18),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(t('All done'),
                                          style: TextStyle(color: ink, fontWeight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (next.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.alarm_rounded, color: ink, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                  '${t('Next dose')} · ${formatMinutes(next.first.at.hour * 60 + next.first.at.minute)}',
                                  style: TextStyle(
                                      color: ink, fontWeight: FontWeight.w800, fontSize: 14)),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(when ?? '',
                                    style: TextStyle(
                                        color: ink, fontSize: 12, fontWeight: FontWeight.w800)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final d in next.take(3))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '${d.medicine.displayName} · ${d.medicine.doseText}${next.map((x) => x.profile.id).toSet().length > 1 ? ' · ${d.profile.name}' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: ink, fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                            ),
                          if (next.length > 3)
                            Text('+${next.length - 3}',
                                style: TextStyle(color: ink.withValues(alpha: 0.8))),
                          Text(next.first.foodLabel,
                              style: TextStyle(color: ink.withValues(alpha: 0.8), fontSize: 13)),
                          const SizedBox(height: 12),
                          GradientButton(
                            label: next.length > 1 ? t('Take all now') : t('Take now'),
                            icon: Icons.check_circle_rounded,
                            height: 50,
                            gradient: const LinearGradient(colors: [Colors.white, Colors.white]),
                            foreground: c1,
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
              gradient: selected ? p.accentGradient : null,
              color: selected ? null : p.glass,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: selected ? Colors.transparent : p.glassBorder),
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
                        color: selected ? p.onAccent : p.text)),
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
                  ? Colors.white.withValues(alpha: 0.25)
                  : p.accent.withValues(alpha: 0.18),
              child: Icon(Icons.groups_rounded,
                  size: 18, color: filter.value == null ? p.onAccent : p.accent),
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
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: p.accentGradient,
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: [
                    BoxShadow(
                        color: p.accent.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 5)),
                  ],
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
        radius: 24,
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
                          size: 13, color: isLate ? StatusColors.missed : p.accent2),
                      const SizedBox(width: 4),
                      Text(formatMinutes(dose.at.hour * 60 + dose.at.minute),
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isLate ? StatusColors.missed : p.accent2)),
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
                    [m.doseText, if (m.purpose.isNotEmpty) m.purpose, dose.foodLabel].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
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
          color: c.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(24)),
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
