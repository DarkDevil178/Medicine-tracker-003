import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../l10n/strings.dart';
import '../logic/doctor_report.dart';
import '../widgets/common.dart';
import 'reports_screen.dart';

class DoctorReportScreen extends StatefulWidget {
  const DoctorReportScreen({super.key});

  @override
  State<DoctorReportScreen> createState() => _DoctorReportScreenState();
}

class _DoctorReportScreenState extends State<DoctorReportScreen> {
  int? _profileId;
  int _days = 30;
  bool _busy = false;
  String? _path;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    _profileId ??= state.profiles.isEmpty ? null : state.profiles.first.id;
    return Scaffold(
      appBar: AppBar(title: Text(t('Doctor report PDF'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            t('A one-page summary to show your doctor: current medicines, how many doses were taken, and what was missed.'),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Text(t('For'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in state.profiles)
                ChoiceChip(
                  avatar: ProfileAvatar(profile: p, size: 22),
                  label: Text(p.name),
                  selected: _profileId == p.id,
                  onSelected: (_) => setState(() {
                    _profileId = p.id;
                    _path = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(t('Period'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 7, label: Text(t('7 days'))),
              ButtonSegment(value: 30, label: Text(t('30 days'))),
              ButtonSegment(value: 90, label: Text(t('90 days'))),
            ],
            selected: {_days},
            onSelectionChanged: (v) => setState(() {
              _days = v.first;
              _path = null;
            }),
          ),
          const SizedBox(height: 8),
          Text(t('The PDF is written in English so any doctor can read it.'),
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _busy || _profileId == null
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      final prof = state.profileById(_profileId!)!;
                      final path = await buildDoctorReport(state, prof, _days);
                      setState(() => _path = path);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${t('Could not create the PDF')}: $e')));
                      }
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            icon: _busy
                ? const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf),
            label: Text(t('Create PDF')),
          ),
          if (_path != null) ...[
            const SizedBox(height: 16),
            SectionCard(
              child: Column(
                children: [
                  const Icon(Icons.check_circle, size: 40),
                  const SizedBox(height: 8),
                  Text(t('Report ready')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => OpenFilex.open(_path!),
                          icon: const Icon(Icons.open_in_new),
                          label: Text(t('Open')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => shareFiles([_path!], t('Medication report')),
                          icon: const Icon(Icons.share),
                          label: Text(t('Share or print')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
