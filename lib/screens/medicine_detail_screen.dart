import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../logic/schedule_engine.dart';
import '../theme/app_themes.dart';
import '../widgets/common.dart';
import 'medicine_wizard.dart';

class MedicineDetailScreen extends StatelessWidget {
  const MedicineDetailScreen({super.key, required this.medicineId});
  final int medicineId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final m = state.medicineById(medicineId);
    if (m == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Medicine deleted')));
    }
    final p = state.profileById(m.profileId);
    final scheme = Theme.of(context).colorScheme;
    final history = state.historyFor(m).take(30).toList();
    final now = DateTime.now();
    final paused = m.isPausedOn(now);

    // Adherence over the last 30 days of scheduled doses.
    var scheduled = 0, taken = 0;
    if (p != null && m.schedule.frequency != Frequency.asNeeded) {
      for (var i = 0; i < 30; i++) {
        final day = dateOnly(now).subtract(Duration(days: i));
        if (!ScheduleEngine.isDoseDay(m, day)) continue;
        for (final slot in ScheduleEngine.timesFor(m, p)) {
          final at = day.add(Duration(minutes: slot.minutes));
          if (at.isAfter(now)) continue;
          scheduled++;
          final dose = PlannedDose(medicine: m, profile: p, at: at);
          if (state.logFor(dose)?.status == DoseStatus.taken) taken++;
        }
      }
    }
    final adherence = scheduled == 0 ? null : (taken * 100 / scheduled).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(m.name),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => MedicineWizard(medicine: m))),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'delete') {
                final ok = await confirm(context, 'Delete ${m.name}?',
                    'Its history will be deleted too. This can\'t be undone.');
                if (ok) {
                  await state.deleteMedicine(m);
                  if (context.mounted) Navigator.pop(context);
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'delete', child: Text('Delete medicine')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          SectionCard(
            child: Row(
              children: [
                PillIcon(medicine: m, size: 64),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.displayName,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      Text([
                        m.doseText,
                        if (m.purpose.isNotEmpty) m.purpose,
                        if (p != null) p.name,
                      ].join(' · ')),
                      if (m.critical)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: StatusChip(
                              label: 'Critical · loud alarm', color: StatusColors.missed),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _h(context, 'Schedule'),
                Text(m.schedule.summary(),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                if (p != null && m.schedule.frequency != Frequency.asNeeded)
                  for (final slot in ScheduleEngine.timesFor(m, p))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                          '${formatMinutes(slot.minutes)} · ${slot.time.describe()}'),
                    ),
                if (m.schedule.frequency == Frequency.asNeeded)
                  Text(
                      'Max ${m.schedule.maxPerDay} a day, at least ${m.schedule.minGapHours} hours apart · ${m.schedule.prnFood.label}'),
                const SizedBox(height: 6),
                Text(
                  'From ${formatDate(m.startDate)}${m.endDate == null ? ', no end date' : ' to ${formatDate(m.endDate!)}'}',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _h(context, 'Stock'),
                if (m.stock == null)
                  Text('Not tracked', style: TextStyle(color: scheme.onSurfaceVariant))
                else
                  Text(
                    '${formatAmount(m.stock!)} ${m.form.unit(m.stock!)} left'
                    '${m.daysLeft() == null ? '' : ' · about ${m.daysLeft()} days'}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _addStock(context, state, m),
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(m.stock == null ? 'Start tracking stock' : 'Add stock'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _h(context, 'Pause'),
                Text(paused
                    ? 'Paused${m.pauseTo == null ? '' : ' until ${formatDate(m.pauseTo!)}'}. No reminders while paused.'
                    : 'Pause reminders for travel or a hospital stay. Paused days don\'t count as missed.'),
                const SizedBox(height: 10),
                paused
                    ? FilledButton.icon(
                        onPressed: () => state.setPaused(m, false),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Resume now'),
                      )
                    : OutlinedButton.icon(
                        onPressed: () => _pause(context, state, m),
                        icon: const Icon(Icons.pause),
                        label: const Text('Pause'),
                      ),
              ],
            ),
          ),
          if (adherence != null) ...[
            const SizedBox(height: 12),
            SectionCard(
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: adherence / 100,
                          strokeWidth: 7,
                          color: StatusColors.taken,
                          backgroundColor: StatusColors.taken.withValues(alpha: 0.18),
                        ),
                        Text('$adherence%',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text('$taken of $scheduled doses taken in the last 30 days'),
                  ),
                ],
              ),
            ),
          ],
          if (m.instructions.isNotEmpty || m.doctor.isNotEmpty || m.expiry != null) ...[
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _h(context, 'Details'),
                  if (m.instructions.isNotEmpty) Text('Instructions: ${m.instructions}'),
                  if (m.doctor.isNotEmpty) Text('Doctor: ${m.doctor}'),
                  if (m.expiry != null) Text('Expires: ${formatDate(m.expiry!)}'),
                  if (m.pillShape != null) Text('Shape: ${m.pillShape}'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _h(context, 'Recent history'),
                if (history.isEmpty)
                  Text('Nothing logged yet', style: TextStyle(color: scheme.onSurfaceVariant)),
                for (final l in history)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          l.status == DoseStatus.taken
                              ? Icons.check_circle
                              : l.status == DoseStatus.skipped
                                  ? Icons.remove_circle
                                  : Icons.cancel,
                          size: 18,
                          color: l.status == DoseStatus.taken
                              ? StatusColors.taken
                              : l.status == DoseStatus.skipped
                                  ? StatusColors.skipped
                                  : StatusColors.missed,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${formatDateShort(l.scheduledAt)} ${formatMinutes(l.scheduledAt.hour * 60 + l.scheduledAt.minute)} · '
                            '${l.status.name[0].toUpperCase()}${l.status.name.substring(1)}'
                            '${l.reason.isEmpty ? '' : ' · ${l.reason}'}',
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _h(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      );

  Future<void> _addStock(BuildContext context, AppState state, Medicine m) async {
    final ctrl = TextEditingController();
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add stock'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'How many did you buy?',
            suffixText: m.form.unit(2),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text.trim())),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (v != null && v > 0) await state.addStock(m, v);
  }

  Future<void> _pause(BuildContext context, AppState state, Medicine m) async {
    final until = await showDatePicker(
      context: context,
      helpText: 'Pause until (inclusive)',
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: dateOnly(DateTime.now()),
      lastDate: DateTime(2100),
    );
    if (until == null) return;
    await state.setPaused(m, true, from: dateOnly(DateTime.now()), to: dateOnly(until));
  }
}
