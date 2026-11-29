import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../logic/stats.dart';
import '../theme/app_themes.dart';
import 'appointments_screen.dart';
import 'today_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selected = dateOnly(DateTime.now());
  late DateTime _month = DateTime(_selected.year, _selected.month);
  bool _week = false;

  Color _markColor(DayMark m, ColorScheme scheme) {
    switch (m) {
      case DayMark.allTaken:
        return StatusColors.taken;
      case DayMark.someMissed:
        return StatusColors.refill;
      case DayMark.allMissed:
        return StatusColors.missed;
      case DayMark.upcoming:
        return scheme.primary.withValues(alpha: 0.45);
      case DayMark.none:
        return Colors.transparent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filter = context.watch<ProfileFilter>().value;
    final scheme = Theme.of(context).colorScheme;
    final today = dateOnly(DateTime.now());

    // Days to show: full month grid (Monday first) or one week.
    final List<DateTime> days;
    if (_week) {
      final start = _selected.subtract(Duration(days: _selected.weekday - 1));
      days = List.generate(7, (i) => start.add(Duration(days: i)));
    } else {
      final first = DateTime(_month.year, _month.month, 1);
      final start = first.subtract(Duration(days: first.weekday - 1));
      final last = DateTime(_month.year, _month.month + 1, 0);
      final end = last.add(Duration(days: 7 - last.weekday));
      final count = end.difference(start).inDays + 1;
      days = List.generate(count, (i) => DateTime(start.year, start.month, start.day + i));
    }

    final apptDays = <DateTime>{
      for (final a in state.appointments)
        if (filter == null || a.profileId == filter) dateOnly(a.at)
    };

    final doses = state
        .dosesForDay(_selected)
        .where((d) => filter == null || d.profile.id == filter)
        .toList();
    final appts = state.appointments
        .where((a) =>
            dateOnly(a.at) == _selected && (filter == null || a.profileId == filter))
        .toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(t('Calendar'),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: false, label: Text(t('Month'))),
                      ButtonSegment(value: true, label: Text(t('Week'))),
                    ],
                    selected: {_week},
                    onSelectionChanged: (v) => setState(() => _week = v.first),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: ProfileFilterBar()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() {
                      if (_week) {
                        _selected = _selected.subtract(const Duration(days: 7));
                        _month = DateTime(_selected.year, _selected.month);
                      } else {
                        _month = DateTime(_month.year, _month.month - 1);
                      }
                    }),
                  ),
                  Expanded(
                    child: Text(
                      '${monthShort[(_week ? _selected : _month).month - 1]} ${(_week ? _selected : _month).year}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _selected = today;
                      _month = DateTime(today.year, today.month);
                    }),
                    child: Text(t('Today')),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() {
                      if (_week) {
                        _selected = _selected.add(const Duration(days: 7));
                        _month = DateTime(_selected.year, _selected.month);
                      } else {
                        _month = DateTime(_month.year, _month.month + 1);
                      }
                    }),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  for (final w in weekdayShort)
                    Expanded(
                      child: Center(
                        child: Text(t(w),
                            style: TextStyle(
                                fontSize: 12, color: scheme.onSurfaceVariant)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            sliver: SliverGrid.count(
              crossAxisCount: 7,
              childAspectRatio: 0.82,
              children: [
                for (final d in days)
                  _dayCell(context, state, d, filter, today, apptDays.contains(d)),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _legend(StatusColors.taken, t('All taken')),
                  _legend(StatusColors.refill, t('Some missed')),
                  _legend(StatusColors.missed, t('All missed')),
                  _legend(scheme.primary.withValues(alpha: 0.45), t('Upcoming')),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                _selected == today ? t('Today') : formatDate(_selected),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          for (final a in appts)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: AppointmentTile(appointment: a),
              ),
            ),
          if (doses.isEmpty && appts.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(t('Nothing scheduled on this day.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              ),
            ),
          SliverList.builder(
            itemCount: doses.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: DoseTile(dose: doses[i], showProfile: filter == null),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  Widget _legend(Color c, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      );

  Widget _dayCell(BuildContext context, AppState state, DateTime d, int? filter,
      DateTime today, bool hasAppt) {
    final scheme = Theme.of(context).colorScheme;
    final inMonth = _week || d.month == _month.month;
    final selected = d == _selected;
    final isToday = d == today;
    final mark = Stats.markFor(state, d, filter);
    return GestureDetector(
      onTap: () => setState(() {
        _selected = d;
        if (!_week) _month = DateTime(d.year, d.month);
      }),
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.of(context).accentGradient : null,
          color: selected ? null : (isToday ? scheme.primary.withValues(alpha: 0.14) : AppColors.of(context).glass),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? Colors.transparent : AppColors.of(context).glassBorder),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${d.day}',
              style: TextStyle(
                fontWeight: isToday || selected ? FontWeight.w800 : FontWeight.w500,
                color: selected
                    ? AppColors.of(context).onAccent
                    : inMonth
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _markColor(mark, scheme),
                    shape: BoxShape.circle,
                    border: selected && mark != DayMark.none
                        ? Border.all(color: scheme.onPrimary, width: 1)
                        : null,
                  ),
                ),
                if (hasAppt) ...[
                  const SizedBox(width: 2),
                  Icon(Icons.event, size: 10,
                      color: selected ? scheme.onPrimary : scheme.primary),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
