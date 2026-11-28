import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// App-private folders. Call [initFiles] once at startup.
late String appDocsPath;

Future<void> initFiles() async {
  appDocsPath = (await getApplicationDocumentsDirectory()).path;
  await Directory(reportsDir).create(recursive: true);
}

String get reportsDir => p.join(appDocsPath, 'reports');

/// Report files are stored by name inside [reportsDir].
String reportFilePath(String name) => p.join(reportsDir, name);

/// Copies a picked file into app storage and returns its stored name.
Future<String> importReportFile(String sourcePath) async {
  final ext = p.extension(sourcePath).toLowerCase();
  final name = 'r${DateTime.now().microsecondsSinceEpoch}$ext';
  await File(sourcePath).copy(reportFilePath(name));
  return name;
}

Future<void> deleteReportFiles(List<String> names) async {
  for (final n in names) {
    final f = File(reportFilePath(n));
    if (await f.exists()) await f.delete();
  }
}
