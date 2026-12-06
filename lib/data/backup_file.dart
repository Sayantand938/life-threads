import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../config/app_config.dart';

/// A backup written to disk: [picked] is false when the platform has no save
/// dialog and the app chose the folder itself.
typedef BackupFile = ({String path, bool picked});

const _typeGroup = XTypeGroup(
  label: 'JSON',
  extensions: [AppConfig.backupExtension],
  mimeTypes: ['application/json'],
);

/// e.g. `life_threads-2026-12-06.json`.
String backupName(DateTime now) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'life_threads-${now.year}-${two(now.month)}-${two(now.day)}.json';
}

/// Writes [content] to the file the user picks; null when they cancel the
/// dialog. Android has no save dialog, so there it lands in the app's document
/// folder and the caller reports the path.
Future<BackupFile?> writeBackup(String content, String suggestedName) async {
  try {
    final location = await getSaveLocation(
      suggestedName: suggestedName,
      acceptedTypeGroups: const [_typeGroup],
    );
    if (location == null) return null;
    final path = location.path.endsWith('.json')
        ? location.path
        : '${location.path}.json';
    await File(path).writeAsString(content);
    return (path: path, picked: true);
  } on UnimplementedError {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, suggestedName);
    await File(path).writeAsString(content);
    return (path: path, picked: false);
  }
}

/// The text of the backup the user picks, or null when they cancel.
Future<String?> readBackup() async {
  final file = await openFile(acceptedTypeGroups: const [_typeGroup]);
  return file?.readAsString();
}
