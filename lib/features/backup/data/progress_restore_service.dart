import 'dart:convert';
import 'dart:io';

import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';

class RestoreReport {
  const RestoreReport({required this.restored, required this.skipped});
  final int restored;
  final int skipped;
}

/// Restores progress only when it still points at questions present locally.
/// Content is never replaced or downloaded as part of a restore.
class ProgressRestoreService {
  ProgressRestoreService(this._database);
  final AppDatabase _database;
  static const _tables = [
    'bookmark_folders',
    'test_sessions',
    'attempts',
    'bookmarks',
    'question_flags',
    'revision_items'
  ];

  Future<RestoreReport> restore(File file) async {
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map ||
        decoded['format'] != 'med_qbank_progress' ||
        decoded['version'] != 1 ||
        decoded['data'] is! Map) {
      throw const FormatException(
          'This is not a compatible MedQBank progress backup.');
    }
    final data = decoded['data'] as Map;
    var restored = 0;
    var skipped = 0;
    await _database.db.transaction((txn) async {
      final questionRows = await txn.query('questions', columns: ['id']);
      final questionIds =
          questionRows.map((row) => row['id']! as String).toSet();
      for (final table in _tables) {
        final rawRows = data[table];
        if (rawRows is! List) continue;
        for (final raw in rawRows) {
          if (raw is! Map) {
            skipped++;
            continue;
          }
          final row = Map<String, Object?>.from(raw);
          final questionId = row['question_id'] as String?;
          if (questionId != null && !questionIds.contains(questionId)) {
            skipped++;
            continue;
          }
          // selected options can change between imports; use a skipped attempt
          // rather than violating a foreign-key constraint.
          if (table == 'attempts' && row['selected_option_id'] != null) {
            final exists = await txn.query('question_options',
                columns: ['id'],
                where: 'id = ?',
                whereArgs: [row['selected_option_id']],
                limit: 1);
            if (exists.isEmpty) row['selected_option_id'] = null;
          }
          try {
            await txn.insert(table, row,
                conflictAlgorithm: ConflictAlgorithm.ignore);
            restored++;
          } catch (_) {
            skipped++;
          }
        }
      }
    });
    return RestoreReport(restored: restored, skipped: skipped);
  }
}
