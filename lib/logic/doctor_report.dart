import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/app_state.dart';
import '../data/models.dart';
import 'schedule_engine.dart';
import 'stats.dart';

/// The built-in PDF font only covers Latin characters, so anything else
/// (for example names typed in Tamil) is replaced rather than breaking the file.
String _latin(String s) => String.fromCharCodes(
    s.runes.map((r) => r <= 0xFF ? r : 0x3F)); // '?'

/// Builds the doctor report for one profile and returns the PDF file path.
Future<String> buildDoctorReport(AppState s, Profile prof, int days) async {
  final now = DateTime.now();
  final from = dateOnly(now).subtract(Duration(days: days - 1));
  final r = Stats.compute(s, days, prof.id);
  final meds = s.medicines
      .where((m) => m.profileId == prof.id && !m.isCompleted(now))
      .toList();
  final adherenceByMed = {for (final ms in r.medicines) ms.medicine.id: ms};

  String times(Medicine m) {
    if (m.schedule.frequency == Frequency.asNeeded) {
      return 'As needed, max ${m.schedule.maxPerDay}/day, ${m.schedule.minGapHours} h apart';
    }
    return ScheduleEngine.timesFor(m, prof)
        .map((t) => '${formatMinutes(t.minutes)} (${t.time.describe()})')
        .join(', ');
  }

  final doc = pw.Document();
  final h1 = pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold);
  final h2 = pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold);
  final small = const pw.TextStyle(fontSize: 9, color: PdfColors.grey700);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Medicine Tracker - page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: small),
      ),
      build: (ctx) => [
        pw.Text(_latin('Medication report: ${prof.name}'), style: h1),
        pw.SizedBox(height: 4),
        pw.Text(_latin([
          if (prof.age != null) 'Age ${prof.age}',
          if (prof.bloodGroup.isNotEmpty) 'Blood group ${prof.bloodGroup}',
          if (prof.allergies.isNotEmpty) 'Allergies: ${prof.allergies}',
          if (prof.conditions.isNotEmpty) 'Conditions: ${prof.conditions}',
        ].join('  |  '))),
        pw.SizedBox(height: 4),
        pw.Text('Period: ${formatDate(from)} to ${formatDate(now)}  ($days days)', style: small),
        pw.Text('Created ${formatDate(now)} ${formatMinutes(now.hour * 60 + now.minute)}',
            style: small),
        pw.SizedBox(height: 16),
        pw.Text('Summary', style: h2),
        pw.SizedBox(height: 6),
        pw.Text(r.adherence == null
            ? 'No scheduled doses in this period.'
            : 'Doses taken: ${r.taken} of ${r.scheduled} (${(r.adherence! * 100).round()}%).'
                '${r.onTimeRate == null ? '' : '  Taken on time (within 30 min): ${(r.onTimeRate! * 100).round()}%.'}'),
        pw.SizedBox(height: 16),
        pw.Text('Current medicines', style: h2),
        pw.SizedBox(height: 6),
        if (meds.isEmpty) pw.Text('None'),
        if (meds.isNotEmpty)
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: ['Medicine', 'Dose', 'Purpose', 'When', 'Since', 'Taken'],
            data: [
              for (final m in meds)
                [
                  _latin(m.displayName),
                  _latin(m.doseText),
                  _latin(m.purpose),
                  _latin(times(m)),
                  formatDateShort(m.startDate),
                  adherenceByMed[m.id] == null
                      ? '-'
                      : '${(adherenceByMed[m.id]!.adherence * 100).round()}%',
                ],
            ],
          ),
        pw.SizedBox(height: 16),
        pw.Text('Missed and skipped doses (${r.notTaken.length})', style: h2),
        pw.SizedBox(height: 6),
        if (r.notTaken.isEmpty) pw.Text('None.'),
        if (r.notTaken.isNotEmpty)
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: ['Date', 'Time', 'Medicine', 'Status', 'Reason'],
            data: [
              for (final (d, log) in r.notTaken)
                [
                  formatDate(d.at),
                  formatMinutes(d.at.hour * 60 + d.at.minute),
                  _latin(d.medicine.displayName),
                  log?.status == DoseStatus.skipped ? 'Skipped' : 'Missed',
                  _latin(log?.reason ?? ''),
                ],
            ],
          ),
        pw.SizedBox(height: 16),
        pw.Text('Stock', style: h2),
        pw.SizedBox(height: 6),
        for (final m in meds.where((m) => m.stock != null))
          pw.Text(_latin(
              '${m.displayName}: ${formatAmount(m.stock!)} ${m.form.unit(m.stock!)} left'
              '${m.daysLeft() == null ? '' : ' (about ${m.daysLeft()} days)'}')),
        pw.SizedBox(height: 20),
        pw.Text(
            'This report was made by the Medicine Tracker app from doses marked on the phone. '
            'It is a record, not medical advice.',
            style: small),
      ],
    ),
  );

  final dir = await getTemporaryDirectory();
  final safeName = prof.name.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
  final file = File(p.join(dir.path,
      'medication-report-${safeName.isEmpty ? 'profile' : safeName}-${dateKey(now)}.pdf'));
  await file.writeAsBytes(await doc.save());
  return file.path;
}
