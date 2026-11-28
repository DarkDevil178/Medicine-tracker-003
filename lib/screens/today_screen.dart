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
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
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
    final palette = paletteOf(context);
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
        final t = pending.first.at;
        next = pending.where((d) => d.at == t).toList();
      }
    }

    final groups = <String, List<PlannedDose>>{};
    for (final d in doses) {
      groups.putIfAbsent(_slot(d.at.hour), () => []).add(d);
    }

    final takenCount = doses.where((d) => state.logFor(d)?.status == DoseStatus.taken).length;

    return Container(
      decoration: palette.background2 == null
          ? null
          : BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [palette.background, palette.background2!],
              ),
            ),
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header(context, state)),
            SliverToBoxAdapter(child: const ProfileFilterBar()),
            if (_isToday) const SliverToBoxAdapter(child: PermissionStrip()),
            SliverToBoxAdapter(child: _dayNav(context, takenCount, doses.length)),
            if (lowStock.isNotEmpty && _isToday)
              SliverToBoxAdapter(child: _refillStrip(context, lowStock)),
            if (next.isNotEmpty)
              SliverToBoxAdapter(child: _NextDoseCard(doses: next)),
            if (_isToday && state.nudgeEnabled)
              for (final n in Stats.nudges(state)
                  .where((n) => filter == null || n.medicine.profileId == filter))
                SliverToBoxAdapter(child: _NudgeCard(nudge: n)),
            if (doses.isEmpty && prnMeds.isEmpty)
              SliverToBoxAdapter(child: _empty(context, state)),
            for (final entry in groups.entries) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text(entry.key,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ),
              SliverList.builder(
                itemCount: entry.value.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: DoseTile(dose: entry.value[i], showProfile: filter == null),
                ),
              ),
            ],
            if (prnMeds.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text('Take as needed',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ),
              SliverList.builder(
                itemCount: prnMeds.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: _PrnTile(medicine: prnMeds[i], day: _day),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );
  }

  String _slot(int hour) {
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    if (hour < 21) return 'Evening';
    return 'Night';
  }

  Widget _header(BuildContext context, AppState state) {
    final h = DateTime.now().hour;
    final greet = h < 12
        ? 'Good morning'
        : h < 17
            ? 'Good afternoon'
            : 'Good evening';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greet,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
                Text('Today\'s medicines',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
    );
  }

  Widget _dayNav(BuildContext context, int taken, int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () =>
                setState(() => _day = _day.subtract(const Duration(days: 1))),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                final d = await pickDate(context, _day);
                if (d != null) setState(() => _day = dateOnly(d));
              },
              child: Column(
                children: [
                  Text(_isToday ? 'Today' : formatDate(_day),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (total > 0)
                    Text('$taken of $total taken',
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
          if (!_isToday)
            TextButton(
              onPressed: () => setState(() => _day = dateOnly(DateTime.now())),
              child: const Text('Today'),
            ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => setState(() => _day = _day.add(const Duration(days: 1))),
          ),
        ],
      ),
    );
  }

  Widget _refillStrip(BuildContext context, List<Medicine> meds) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: SectionCard(
        color: StatusColors.refill.withValues(alpha: 0.18),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.inventory_2_outlined, color: StatusColors.refill),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Refill soon: ${meds.map((m) => '${m.name} (${m.daysLeft()} days)').join(', ')}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(BuildContext context, AppState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 0),
      child: Column(
        children: [
          Icon(Icons.medication_outlined,
              size: 72, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            state.medicines.isEmpty ? 'Add your first medicine' : 'Nothing scheduled',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            state.medicines.isEmpty
                ? 'Tap the + button below to add a medicine and its times.'
                : 'No doses on this day.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// "All" plus one avatar per profile.
class ProfileFilterBar extends StatelessWidget {
  const ProfileFilterBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filter = context.watch<ProfileFilter>();
    if (state.profiles.length < 2) return const SizedBox(height: 4);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 84,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          _item(
            context,
            selected: filter.value == null,
            label: 'All',
            child: CircleAvatar(
              radius: 22,
              backgroundColor: scheme.primary,
              child: Icon(Icons.groups_rounded, color: scheme.onPrimary),
            ),
            onTap: () => filter.value = null,
          ),
          for (final p in state.profiles)
            _item(
              context,
              selected: filter.value == p.id,
              label: p.name,
              child: ProfileAvatar(profile: p),
              onTap: () => filter.value = p.id,
            ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context,
      {required bool selected,
      required String label,
      required Widget child,
      required VoidCallback onTap}) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: selected ? scheme.primary : Colors.transparent, width: 2.5),
              ),
              child: child,
            ),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}

class _NextDoseCard extends StatelessWidget {
  const _NextDoseCard({required this.doses});
  final List<PlannedDose> doses;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final at = doses.first.at;
    final diff = at.difference(DateTime.now());
    final when = diff.isNegative
        ? 'Due ${(-diff.inMinutes)} min ago'
        : diff.inMinutes < 1
            ? 'Due now'
            : diff.inHours >= 1
                ? 'In ${diff.inHours} h ${diff.inMinutes % 60} min'
                : 'In ${diff.inMinutes} min';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(24),
        ),
        child: DefaultTextStyle(
          style: TextStyle(color: scheme.onPrimary),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.alarm, color: scheme.onPrimary),
                  const SizedBox(width: 8),
                  Text('Next dose · ${formatMinutes(at.hour * 60 + at.minute)}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const Spacer(),
                  Text(when, style: const TextStyle(fontSize: 13)),
                ],
              ),
              const SizedBox(height: 12),
              for (final d in doses)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '${d.profile.name} · ${d.medicine.displayName} · ${d.medicine.doseText}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              Text(doses.first.foodLabel, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.onPrimary,
                    foregroundColor: scheme.primary,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () async {
                    for (final d in doses) {
                      await state.markDose(d, DoseStatus.taken);
                    }
                  },
                  icon: const Icon(Icons.check),
                  label: Text(doses.length > 1 ? 'Take all now' : 'Take now'),
                ),
              ),
            ],
          ),
        ),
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
    final isLate = log == null && now.isAfter(dose.at.add(const Duration(minutes: 60)));

    Widget trailing;
    if (log == null) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Skip',
            onPressed: () => skipWithReason(context, dose),
            icon: const Icon(Icons.close_rounded),
          ),
          IconButton.filled(
            tooltip: 'Taken',
            onPressed: () => state.markDose(dose, DoseStatus.taken),
            icon: const Icon(Icons.check_rounded),
          ),
        ],
      );
    } else if (log.status == DoseStatus.taken) {
      trailing = const PopTick();
    } else if (log.status == DoseStatus.missed) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StatusChip(label: 'Missed', color: StatusColors.missed),
          IconButton(
            tooltip: 'Taken late',
            onPressed: () => state.markDose(dose, DoseStatus.taken),
            icon: const Icon(Icons.check_rounded),
          ),
        ],
      );
    } else {
      trailing = const StatusChip(label: 'Skipped', color: StatusColors.skipped);
    }

    final subtitleParts = <String>[
      m.doseText,
      if (m.purpose.isNotEmpty) m.purpose,
      dose.foodLabel,
    ];

    final tile = Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => MedicineDetailScreen(medicineId: m.id!))),
        onLongPress: log == null ? null : () => _undoMenu(context, state, log),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  PillIcon(medicine: m),
                  if (showProfile)
                    Positioned(
                      right: -6,
                      bottom: -6,
                      child: AnimatedAvatar(
                        avatar: dose.profile.avatar,
                        color: profileColor(context, dose.profile),
                        size: 22,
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
                        Text(formatMinutes(dose.at.hour * 60 + dose.at.minute),
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isLate ? StatusColors.missed : scheme.primary)),
                        if (m.critical) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.priority_high_rounded,
                              size: 14, color: StatusColors.missed),
                        ],
                        if (showProfile) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text('· ${dose.profile.name}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 12, color: scheme.onSurfaceVariant)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(m.displayName,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitleParts.join(' · '),
                        style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                    if (log != null && log.status == DoseStatus.taken)
                      Text(
                          'Taken at ${formatMinutes(log.actionAt.hour * 60 + log.actionAt.minute)}',
                          style: const TextStyle(
                              fontSize: 12, color: StatusColors.taken)),
                    if (isLate)
                      const Text('Not marked yet',
                          style: TextStyle(fontSize: 12, color: StatusColors.missed)),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );

    if (log != null) return tile;
    return Dismissible(
      key: ValueKey('dose-${dose.key}'),
      background: _swipeBg(Alignment.centerLeft, StatusColors.taken, Icons.check, 'Taken'),
      secondaryBackground:
          _swipeBg(Alignment.centerRight, StatusColors.skipped, Icons.close, 'Skip'),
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
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, color: c), const SizedBox(width: 6), Text(label)],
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
              leading: const Icon(Icons.undo),
              title: const Text('Undo'),
              subtitle: const Text('Mark this dose as not done yet'),
              onTap: () {
                Navigator.pop(ctx);
                state.clearDose(dose);
              },
            ),
            if (log.status != DoseStatus.taken)
              ListTile(
                leading: const Icon(Icons.check),
                title: const Text('Change to taken'),
                onTap: () {
                  Navigator.pop(ctx);
                  state.markDose(dose, DoseStatus.taken);
                },
              ),
            if (log.status != DoseStatus.skipped)
              ListTile(
                leading: const Icon(Icons.close),
                title: const Text('Change to skipped'),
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
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text('Why skip this dose?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          for (final r in skipReasons)
            ListTile(title: Text(r), onTap: () => Navigator.pop(ctx, r)),
          ListTile(
            title: const Text('No reason'),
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
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          PillIcon(medicine: m),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.displayName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(
                  '${p?.name ?? ''} · ${m.doseText} · ${logs.length} of ${m.schedule.maxPerDay} today',
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                if (last != null)
                  Text(
                    'Last: ${formatDateShort(last.scheduledAt)} ${formatMinutes(last.scheduledAt.hour * 60 + last.scheduledAt.minute)}',
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          FilledButton.tonal(
            onPressed: () => _log(context, state, logs, last),
            child: const Text('Log dose'),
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
      warnings.add('Already ${today.length} doses today (max ${m.schedule.maxPerDay}).');
    }
    if (last != null) {
      final gap = DateTime.now().difference(last.scheduledAt);
      if (gap.inMinutes < m.schedule.minGapHours * 60) {
        final h = gap.inMinutes ~/ 60;
        final mins = gap.inMinutes % 60;
        warnings.add(
            'Last dose was ${h > 0 ? '$h h ' : ''}$mins min ago. Minimum gap is ${m.schedule.minGapHours} hours.');
      }
    }
    if (warnings.isNotEmpty) {
      final ok = await confirm(context, 'Take anyway?', warnings.join('\n\n'),
          ok: 'Log dose');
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SectionCard(
        color: scheme.primary.withValues(alpha: 0.10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(t('Move this reminder?'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(tf(
                '{who} usually takes {med} around {usual}. Move the reminder from {from}?',
                {
                  'who': p?.name ?? '',
                  'med': nudge.medicine.name,
                  'usual': formatMinutes(nudge.toMinutes),
                  'from': formatMinutes(nudge.fromMinutes),
                })),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => state.setSetting(nudge.key, dateKey(DateTime.now())),
                  child: Text(t('Keep')),
                ),
                const SizedBox(width: 8),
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
