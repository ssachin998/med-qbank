import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';

/// Exports progress only, never the owner's imported PDF/question content.
class ProgressBackupService {
  ProgressBackupService(this._database);
  final AppDatabase _database;
  static const _tables = [
    'attempts',
    'bookmarks',
    'bookmark_folders',
    'question_flags',
    'revision_items',
    'test_sessions'
  ];

  Future<File> exportProgress() async {
    final snapshot = <String, Object?>{
      'format': 'med_qbank_progress',
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'data': {
        for (final table in _tables) table: await _database.db.query(table)
      },
    };
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path,
        'med_qbank_progress_${DateTime.now().millisecondsSinceEpoch}.json'));
    return file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(snapshot),
        flush: true);
  }
}
