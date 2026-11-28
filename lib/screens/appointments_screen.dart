import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import 'reports_screen.dart';

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final now = DateTime.now();
    final upcoming = state.appointments.where((a) => a.at.isAfter(now)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    final past = state.appointments.where((a) => !a.at.isAfter(now)).toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    return Scaffold(
      appBar: AppBar(title: Text(t('Doctor appointments'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const AppointmentEditScreen())),
        icon: const Icon(Icons.add),
        label: Text(t('Add appointment')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          if (upcoming.isEmpty && past.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Text(t('No appointments yet.'), textAlign: TextAlign.center),
            ),
          if (upcoming.isNotEmpty) _h(context, t('Upcoming')),
          for (final a in upcoming)
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppointmentTile(appointment: a)),
          if (past.isNotEmpty) _h(context, t('Past')),
          for (final a in past)
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppointmentTile(appointment: a)),
        ],
      ),
    );
  }

  Widget _h(BuildContext context, String s) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
        child: Text(s,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      );
}

class AppointmentTile extends StatelessWidget {
  const AppointmentTile({super.key, required this.appointment});
  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final state = context.watch<AppState>();
    final p = state.profileById(a.profileId);
    final scheme = Theme.of(context).colorScheme;
    final past = !a.at.isAfter(DateTime.now());
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => AppointmentEditScreen(appointment: a))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.event_available, color: scheme.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.doctor.isEmpty ? t('Doctor visit') : a.doctor,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      [
                        if (p != null) p.name,
                        if (a.speciality.isNotEmpty) a.speciality,
                        if (a.place.isNotEmpty) a.place,
                      ].join(' · '),
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                    Text(
                      '${formatDate(a.at)} · ${formatMinutes(a.at.hour * 60 + a.at.minute)}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: past ? scheme.onSurfaceVariant : scheme.primary),
                    ),
                  ],
                ),
              ),
              if (past)
                IconButton(
                  tooltip: t('Add a report from this visit'),
                  icon: const Icon(Icons.note_add_outlined),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReportEditScreen(
                        profileId: a.profileId,
                        presetDoctor: a.doctor,
                        presetDate: dateOnly(a.at),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppointmentEditScreen extends StatefulWidget {
  const AppointmentEditScreen({super.key, this.appointment});
  final Appointment? appointment;

  @override
  State<AppointmentEditScreen> createState() => _AppointmentEditScreenState();
}

class _AppointmentEditScreenState extends State<AppointmentEditScreen> {
  late Appointment _a;
  late final TextEditingController _doctor, _spec, _place, _phone, _notes;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final src = widget.appointment;
    _a = src == null
        ? Appointment(profileId: state.profiles.isEmpty ? 0 : state.profiles.first.id!)
        : Appointment.fromRow(src.toRow());
    _doctor = TextEditingController(text: _a.doctor);
    _spec = TextEditingController(text: _a.speciality);
    _place = TextEditingController(text: _a.place);
    _phone = TextEditingController(text: _a.phone);
    _notes = TextEditingController(text: _a.notes);
  }

  @override
  void dispose() {
    for (final c in [_doctor, _spec, _place, _phone, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    _a
      ..doctor = _doctor.text.trim()
      ..speciality = _spec.text.trim()
      ..place = _place.text.trim()
      ..phone = _phone.text.trim()
      ..notes = _notes.text.trim();
    await context.read<AppState>().saveAppointment(_a);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    InputDecoration dec(String label, [String? hint]) =>
        InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder());
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.appointment == null ? t('Add appointment') : t('Edit appointment')),
        actions: [
          if (widget.appointment != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await confirm(context, t('Delete appointment?'), t('This can\'t be undone.'),
                    ok: t('Delete'));
                if (ok) {
                  await state.deleteAppointment(widget.appointment!);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in state.profiles)
                ChoiceChip(
                  avatar: ProfileAvatar(profile: p, size: 22),
                  label: Text(p.name),
                  selected: _a.profileId == p.id,
                  onSelected: (_) => setState(() => _a.profileId = p.id!),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(controller: _doctor, textCapitalization: TextCapitalization.words,
              decoration: dec(t('Doctor'), 'Dr. Rao')),
          const SizedBox(height: 12),
          TextField(controller: _spec, textCapitalization: TextCapitalization.words,
              decoration: dec(t('Speciality'), t('Cardiologist'))),
          const SizedBox(height: 12),
          TextField(controller: _place, textCapitalization: TextCapitalization.words,
              decoration: dec(t('Hospital or clinic'))),
          const SizedBox(height: 12),
          ListTile(
            tileColor: scheme.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.event),
            title: Text(formatDate(_a.at)),
            onTap: () async {
              final d = await pickDate(context, _a.at);
              if (d != null) {
                setState(() => _a.at = DateTime(d.year, d.month, d.day, _a.at.hour, _a.at.minute));
              }
            },
          ),
          const SizedBox(height: 8),
          ListTile(
            tileColor: scheme.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.schedule),
            title: Text(formatMinutes(_a.at.hour * 60 + _a.at.minute)),
            onTap: () async {
              final m = await pickTime(context, _a.at.hour * 60 + _a.at.minute);
              if (m != null) {
                setState(() => _a.at = DateTime(_a.at.year, _a.at.month, _a.at.day, m ~/ 60, m % 60));
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(controller: _phone, keyboardType: TextInputType.phone,
              decoration: dec(t('Phone number'))),
          const SizedBox(height: 12),
          TextField(controller: _notes, maxLines: 3, decoration: dec(t('Notes'))),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Remind 1 day before (7 PM)')),
            value: _a.remindDayBefore,
            onChanged: (v) => setState(() => _a.remindDayBefore = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Remind 2 hours before')),
            value: _a.remindTwoHours,
            onChanged: (v) => setState(() => _a.remindTwoHours = v),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _save,
            child: Text(t('Save')),
          ),
        ),
      ),
    );
  }
}
