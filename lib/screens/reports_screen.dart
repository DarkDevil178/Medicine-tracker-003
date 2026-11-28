import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_state.dart';
import '../data/files.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../widgets/common.dart';
import 'doctor_report_screen.dart';
import 'today_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String? _type;
  String _query = '';
  bool _grid = true;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filter = context.watch<ProfileFilter>().value;
    final scheme = Theme.of(context).colorScheme;
    final q = _query.toLowerCase();
    final list = state.reports.where((r) {
      if (filter != null && r.profileId != filter) return false;
      if (_type != null && r.type != _type) return false;
      if (q.isNotEmpty &&
          !(r.title.toLowerCase().contains(q) ||
              r.notes.toLowerCase().contains(q) ||
              r.doctor.toLowerCase().contains(q))) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(t('Reports'),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  IconButton(
                    tooltip: t('Doctor report PDF'),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const DoctorReportScreen())),
                  ),
                  IconButton(
                    icon: Icon(_grid ? Icons.view_list : Icons.grid_view),
                    onPressed: () => setState(() => _grid = !_grid),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: ProfileFilterBar()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: t('Search reports'),
                  filled: true,
                  fillColor: scheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t('All')),
                      selected: _type == null,
                      onSelected: (_) => setState(() => _type = null),
                    ),
                  ),
                  for (final ty in reportTypes)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(t(ty)),
                        selected: _type == ty,
                        onSelected: (_) => setState(() => _type = _type == ty ? null : ty),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (list.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(Icons.folder_open, size: 64, color: scheme.primary),
                    const SizedBox(height: 12),
                    Text(t('Keep prescriptions and lab reports here.'),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text(t('Tap + to take a photo or add a PDF.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
            )
          else if (_grid)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.78,
                children: [for (final r in list) _ReportCard(report: r)],
              ),
            )
          else
            SliverList.builder(
              itemCount: list.length,
              itemBuilder: (context, i) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: _ReportRow(report: list[i]),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

Widget reportThumb(Report r, {double radius = 16}) {
  if (r.fileType == 'image' && r.files.isNotEmpty) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.file(
        File(reportFilePath(r.files.first)),
        fit: BoxFit.cover,
        cacheWidth: 400,
        errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image)),
      ),
    );
  }
  return Builder(builder: (context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(child: Icon(Icons.picture_as_pdf, size: 40, color: scheme.primary)),
    );
  });
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final state = context.read<AppState>();
    final p = state.profileById(r.profileId);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => openReport(context, r),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: SizedBox(width: double.infinity, child: reportThumb(r))),
              const SizedBox(height: 8),
              Text(r.title.isEmpty ? t(r.type) : r.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${formatDateShort(r.date)} ${r.date.year}${p == null ? '' : ' · ${p.name}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final p = context.read<AppState>().profileById(r.profileId);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        leading: SizedBox(width: 52, height: 52, child: reportThumb(r, radius: 12)),
        title: Text(r.title.isEmpty ? t(r.type) : r.title,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text([
          t(r.type),
          formatDate(r.date),
          if (p != null) p.name,
          if (r.doctor.isNotEmpty) r.doctor,
        ].join(' · ')),
        onTap: () => openReport(context, r),
      ),
    );
  }
}

Future<void> openReport(BuildContext context, Report r) async {
  await Navigator.push(
      context, MaterialPageRoute(builder: (_) => ReportViewScreen(reportId: r.id!)));
}

Future<void> shareFiles(List<String> paths, String text) async {
  await SharePlus.instance.share(
    ShareParams(files: paths.map((p) => XFile(p)).toList(), text: text),
  );
}

class ReportViewScreen extends StatefulWidget {
  const ReportViewScreen({super.key, required this.reportId});
  final int reportId;

  @override
  State<ReportViewScreen> createState() => _ReportViewScreenState();
}

class _ReportViewScreenState extends State<ReportViewScreen> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = state.reports.where((x) => x.id == widget.reportId).firstOrNull;
    if (r == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(t('Report deleted'))));
    }
    final scheme = Theme.of(context).colorScheme;
    final p = state.profileById(r.profileId);
    return Scaffold(
      appBar: AppBar(
        title: Text(r.title.isEmpty ? t(r.type) : r.title),
        actions: [
          IconButton(
            tooltip: t('Share'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () => shareFiles(
                r.files.map(reportFilePath).toList(), '${r.title} ${formatDate(r.date)}'),
          ),
          IconButton(
            tooltip: t('Edit'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => ReportEditScreen(report: r))),
          ),
          IconButton(
            tooltip: t('Delete'),
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await confirm(context, t('Delete this report?'),
                  t('The photos or PDF will be removed from the app.'),
                  ok: t('Delete'));
              if (!ok) return;
              await deleteReportFiles(r.files);
              await state.deleteReport(r);
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: r.fileType == 'pdf'
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.picture_as_pdf, size: 96, color: scheme.primary),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => OpenFilex.open(reportFilePath(r.files.first)),
                          icon: const Icon(Icons.open_in_new),
                          label: Text(t('Open PDF')),
                        ),
                      ],
                    ),
                  )
                : PageView.builder(
                    itemCount: r.files.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (context, i) => InteractiveViewer(
                      maxScale: 6,
                      child: Center(
                        child: Image.file(File(reportFilePath(r.files[i])),
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.broken_image, size: 64)),
                      ),
                    ),
                  ),
          ),
          if (r.fileType == 'image' && r.files.length > 1)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text('${_page + 1} / ${r.files.length}'),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                [
                  t(r.type),
                  formatDate(r.date),
                  if (p != null) p.name,
                  if (r.doctor.isNotEmpty) r.doctor,
                  if (r.notes.isNotEmpty) r.notes,
                ].join(' · '),
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReportEditScreen extends StatefulWidget {
  const ReportEditScreen({
    super.key,
    this.report,
    this.profileId,
    this.presetDoctor,
    this.presetDate,
  });
  final Report? report;
  final int? profileId;
  final String? presetDoctor;
  final DateTime? presetDate;

  @override
  State<ReportEditScreen> createState() => _ReportEditScreenState();
}

class _ReportEditScreenState extends State<ReportEditScreen> {
  late Report _r;
  late final TextEditingController _title, _doctor, _notes;
  final _picker = ImagePicker();
  bool _busy = false;
  final List<String> _added = [];

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final src = widget.report;
    _r = src == null
        ? Report(
            profileId: widget.profileId ??
                (state.profiles.isEmpty ? 0 : state.profiles.first.id!),
            doctor: widget.presetDoctor ?? '',
            date: widget.presetDate,
          )
        : Report.fromRow(src.toRow());
    _title = TextEditingController(text: _r.title);
    _doctor = TextEditingController(text: _r.doctor);
    _notes = TextEditingController(text: _r.notes);
  }

  @override
  void dispose() {
    _title.dispose();
    _doctor.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _addFrom(String source) async {
    setState(() => _busy = true);
    try {
      if (source == 'camera') {
        final x = await _picker.pickImage(
            source: ImageSource.camera, imageQuality: 75, maxWidth: 2200);
        if (x != null) {
          final name = await importReportFile(x.path);
          _added.add(name);
          setState(() {
            _r.fileType = 'image';
            _r.files.add(name);
          });
        }
      } else if (source == 'gallery') {
        final xs = await _picker.pickMultiImage(imageQuality: 75, maxWidth: 2200);
        for (final x in xs) {
          final name = await importReportFile(x.path);
          _added.add(name);
          _r.files.add(name);
        }
        setState(() => _r.fileType = 'image');
      } else {
        final res = await FilePicker.platform
            .pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
        final path = res?.files.single.path;
        if (path != null) {
          final name = await importReportFile(path);
          _added.add(name);
          setState(() {
            _clearFiles();
            _r.fileType = 'pdf';
            _r.files = [name];
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${t('Could not add the file')}: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // PDF replaces any photos already picked.
  void _clearFiles() {
    _r.files = [];
  }

  Future<void> _save() async {
    if (_r.files.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t('Add a photo or a PDF first'))));
      return;
    }
    _r
      ..title = _title.text.trim()
      ..doctor = _doctor.text.trim()
      ..notes = _notes.text.trim();
    // Remove files the user took out while editing.
    if (widget.report != null) {
      final removed = widget.report!.files.where((f) => !_r.files.contains(f)).toList();
      await deleteReportFiles(removed);
    }
    await context.read<AppState>().saveReport(_r);
    _added.clear();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    InputDecoration dec(String label, [String? hint]) =>
        InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder());
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _added.isNotEmpty) {
          // Discard files added but never saved.
          deleteReportFiles(_added.where((f) => !(widget.report?.files.contains(f) ?? false)).toList());
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.report == null ? t('Add report') : t('Edit report'))),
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
                    selected: _r.profileId == p.id,
                    onSelected: (_) => setState(() => _r.profileId = p.id!),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_r.files.isNotEmpty)
              SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _r.files.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => Stack(
                    children: [
                      SizedBox(
                        width: 100,
                        height: 120,
                        child: _r.fileType == 'pdf'
                            ? Container(
                                decoration: BoxDecoration(
                                    color: scheme.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12)),
                                child: Icon(Icons.picture_as_pdf, color: scheme.primary, size: 40),
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(File(reportFilePath(_r.files[i])),
                                    fit: BoxFit.cover, cacheWidth: 300),
                              ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: IconButton.filledTonal(
                          iconSize: 16,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _r.files.removeAt(i)),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : () => _addFrom('camera'),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(_r.files.isEmpty || _r.fileType == 'pdf'
                      ? t('Take photo')
                      : t('Add another page')),
                ),
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : () => _addFrom('gallery'),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(t('From gallery')),
                ),
                FilledButton.tonalIcon(
                  onPressed: _busy ? null : () => _addFrom('pdf'),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(t('PDF file')),
                ),
              ],
            ),
            if (_busy) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
            const SizedBox(height: 16),
            TextField(controller: _title, decoration: dec(t('Title'), t('Blood test'))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: reportTypes.contains(_r.type) ? _r.type : 'Other',
              decoration: dec(t('Type')),
              items: reportTypes
                  .map((ty) => DropdownMenuItem(value: ty, child: Text(t(ty))))
                  .toList(),
              onChanged: (v) => setState(() => _r.type = v ?? 'Other'),
            ),
            const SizedBox(height: 12),
            ListTile(
              tileColor: scheme.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              leading: const Icon(Icons.event),
              title: Text(formatDate(_r.date)),
              onTap: () async {
                final d = await pickDate(context, _r.date);
                if (d != null) setState(() => _r.date = dateOnly(d));
              },
            ),
            const SizedBox(height: 12),
            TextField(
                controller: _doctor,
                textCapitalization: TextCapitalization.words,
                decoration: dec(t('Doctor or lab'))),
            const SizedBox(height: 12),
            TextField(controller: _notes, maxLines: 3, decoration: dec(t('Notes'))),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: _busy ? null : _save,
              child: Text(t('Save report')),
            ),
          ),
        ),
      ),
    );
  }
}
