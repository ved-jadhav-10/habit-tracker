import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../db/app_database.dart';
import 'backup_service.dart';

/// Phone-facing parts of backup: sharing the file out and picking one to restore.
class BackupActions {
  BackupActions(this._db);

  final AppDatabase _db;

  /// Writes a backup file and opens the share sheet so it can be saved anywhere.
  Future<void> exportAndShare() async {
    final json = await BackupService(_db).exportJson();
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final file = File('${dir.path}/habit-tracker-backup-$stamp.json');
    await file.writeAsString(json);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'Habit tracker backup'),
    );
  }

  /// Lets the user pick a backup file and restores it, replacing current data.
  /// Returns false if they cancelled. Throws [BackupException] for a bad file.
  Future<bool> pickAndRestore() async {
    final picked = await FilePicker.pickFile(type: FileType.any);
    final path = picked?.path;
    if (path == null) return false;
    final text = await File(path).readAsString();
    await BackupService(_db).importJson(text);
    return true;
  }
}
