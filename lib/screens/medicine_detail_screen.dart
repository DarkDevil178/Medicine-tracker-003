import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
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
      return Scaffold(appBar: AppBar(), body: Center(child: Text(t('Medicine deleted'))));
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
            tooltip: t('Edit'),
            icon: Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => MedicineWizard(medicine: m))),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'delete') {
                final ok = await confirm(context, tf('Delete {name}?', {'name': m.name}),
                    t('Its history will be deleted too. This can\'t be undone.'));
                if (ok) {
                  await state.deleteMedicine(m);
                  if (context.mounted) Navigator.pop(context);
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'delete', child: Text(t('Delete medicine'))),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          SectionCard(
            child: Row(
              children: [
                PillIcon(medicine: m, size: 64),
                SizedBox(width: 16),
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
                        Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: StatusChip(
                              label: t('Critical · loud alarm'), color: StatusColors.missed),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _h(context, t('Schedule')),
                Text(m.schedule.summary(),
                    style: TextStyle(fontWeight: FontWeight.w600)),
                SizedBox(height: 6),
                if (p != null && m.schedule.frequency != Frequency.asNeeded)
                  for (final slot in ScheduleEngine.timesFor(m, p))
                    Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                          '${formatMinutes(slot.minutes)} · ${slot.time.describe()}'),
                    ),
                if (m.schedule.frequency == Frequency.asNeeded)
                  Text(
                      '${tf('Max {a} a day, at least {b} hours apart', {'a': m.schedule.maxPerDay, 'b': m.schedule.minGapHours})} · ${m.schedule.prnFood.label}'),
                SizedBox(height: 6),
                Text(
                  '${t('From')} ${formatDate(m.startDate)}${m.endDate == null ? ', ${t('no end date')}' : ' → ${formatDate(m.endDate!)}'}',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _h(context, t('Stock')),
                if (m.stock == null)
                  Text(t('Not tracked'), style: TextStyle(color: scheme.onSurfaceVariant))
                else
                  Text(
                    '${formatAmount(m.stock!)} ${m.form.unit(m.stock!)} ${t('left')}'
                    '${m.daysLeft() == null ? '' : ' · ${tf('about {n} days', {'n': m.daysLeft()})}'}',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _addStock(context, state, m),
                  icon: Icon(Icons.add_shopping_cart),
                  label: Text(m.stock == null ? t('Start tracking stock') : t('Add stock')),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _h(context, t('Pause')),
                Text(paused
                    ? '${t('Paused')}${m.pauseTo == null ? '' : ' → ${formatDate(m.pauseTo!)}'}. ${t('No reminders while paused.')}'
                    : t('Pause reminders for travel or a hospital stay. Paused days don\'t count as missed.')),
                SizedBox(height: 10),
                paused
                    ? FilledButton.icon(
                        onPressed: () => state.setPaused(m, false),
                        icon: Icon(Icons.play_arrow),
                        label: Text(t('Resume now')),
                      )
                    : OutlinedButton.icon(
                        onPressed: () => _pause(context, state, m),
                        icon: Icon(Icons.pause),
                        label: Text(t('Pause')),
                      ),
              ],
            ),
          ),
          if (adherence != null) ...[
            SizedBox(height: 12),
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
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Text(tf('{a} of {b} doses taken in the last 30 days', {'a': taken, 'b': scheduled})),
                  ),
                ],
              ),
            ),
          ],
          if (m.instructions.isNotEmpty || m.doctor.isNotEmpty || m.expiry != null) ...[
            SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _h(context, t('Details')),
                  if (m.instructions.isNotEmpty) Text('${t('Instructions')}: ${m.instructions}'),
                  if (m.doctor.isNotEmpty) Text('${t('Doctor')}: ${m.doctor}'),
                  if (m.expiry != null) Text('${t('Expires')}: ${formatDate(m.expiry!)}'),
                  if (m.pillShape != null) Text('${t('Shape')}: ${t(m.pillShape!)}'),
                ],
              ),
            ),
          ],
          SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _h(context, t('Recent history')),
                if (history.isEmpty)
                  Text(t('Nothing logged yet'), style: TextStyle(color: scheme.onSurfaceVariant)),
                for (final l in history)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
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
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${formatDateShort(l.scheduledAt)} ${formatMinutes(l.scheduledAt.hour * 60 + l.scheduledAt.minute)} · '
                            '${t(l.status.name[0].toUpperCase() + l.status.name.substring(1))}'
                            '${l.reason.isEmpty ? '' : ' · ${t(l.reason)}'}',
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
        padding: EdgeInsets.only(bottom: 8),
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
        title: Text(t('Add stock')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: t('How many did you buy?'),
            suffixText: m.form.unit(2),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('Cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text.trim())),
            child: Text(t('Add')),
          ),
        ],
      ),
    );
    if (v != null && v > 0) await state.addStock(m, v);
  }

  Future<void> _pause(BuildContext context, AppState state, Medicine m) async {
    final until = await showDatePicker(
      context: context,
      helpText: t('Pause until (inclusive)'),
      initialDate: DateTime.now().add(Duration(days: 7)),
      firstDate: dateOnly(DateTime.now()),
      lastDate: DateTime(2100),
    );
    if (until == null) return;
    await state.setPaused(m, true, from: dateOnly(DateTime.now()), to: dateOnly(until));
  }
}
