import 'dart:convert';
import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/import_models.dart';

class ImportDatabaseException implements Exception {
  const ImportDatabaseException(
      {required this.operation, required this.sql, required this.cause});
  final String operation;
  final String sql;
  final Object cause;
  @override
  String toString() =>
      'SQLite import failure during $operation. SQL: $sql. Database error: $cause';
}

class ImportRepository {
  ImportRepository(this._database);
  final AppDatabase _database;
  static const _uuid = Uuid();

  Future<String> stage(
      {required ImportExtraction extraction,
      required bool includeTheory}) async {
    final documentId = _uuid.v4();
    final jobId = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = _database.db.batch();
    batch.insert('imported_documents', {
      'id': documentId,
      'file_name': extraction.fileName,
      'file_path': extraction.filePath,
      'status': 'review',
      'created_at': now
    });
    batch.insert('import_jobs', {
      'id': jobId,
      'document_id': documentId,
      'status': 'review',
      'include_theory': includeTheory ? 1 : 0,
      'used_ocr': extraction.usedOcr ? 1 : 0,
      'created_at': now
    });
    for (final draft in extraction.drafts) {
      batch.insert('import_drafts', _draftRow(draft, jobId));
    }
    try {
      await batch.commit(noResult: true);
      return jobId;
    } catch (error, stackTrace) {
      const sql =
          'INSERT INTO import_drafts (id, job_id, ordinal, module_name, topic_name, stem, options_json, correct_key, explanation, reference_text, confidence, include_in_import) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)';
      developer.log('Import staging failed. SQL: $sql',
          name: 'MedQBank.Import', error: error, stackTrace: stackTrace);
      throw ImportDatabaseException(
          operation: 'stage import drafts', sql: sql, cause: error);
    }
  }

  Future<List<QuestionImportDraft>> drafts(String jobId) async {
    final rows = await _database.db.query('import_drafts',
        where: 'job_id = ?', whereArgs: [jobId], orderBy: 'ordinal');
    return rows.map(_fromRow).toList(growable: false);
  }

  Future<void> updateDraft(String jobId, QuestionImportDraft draft) =>
      _database.db.update('import_drafts', _draftRow(draft, jobId),
          where: 'id = ?', whereArgs: [draft.id]);
  Map<String, Object?> _draftRow(QuestionImportDraft draft, String jobId) => {
        'id': draft.id,
        'job_id': jobId,
        'ordinal': draft.ordinal,
        'module_name': draft.moduleName,
        'topic_name': draft.topicName,
        'stem': draft.stem,
        'options_json':
            jsonEncode(draft.options.map((option) => option.toJson()).toList()),
        'correct_key': draft.correctKey,
        'explanation': draft.explanation,
        'reference_text': draft.reference,
        'confidence': draft.confidence,
        'include_in_import': draft.include ? 1 : 0
      };
  QuestionImportDraft _fromRow(Map<String, Object?> row) {
    final optionData = (jsonDecode(row['options_json']! as String) as List)
        .cast<Map<String, dynamic>>();
    return QuestionImportDraft(
        id: row['id']! as String,
        ordinal: row['ordinal']! as int,
        moduleName: row['module_name'] as String?,
        topicName: row['topic_name'] as String?,
        stem: row['stem']! as String,
        options: optionData
            .map((item) => ImportOptionDraft.fromJson(item))
            .toList(growable: false),
        correctKey: row['correct_key'] as String?,
        explanation: row['explanation'] as String?,
        reference: row['reference_text'] as String?,
        confidence: (row['confidence']! as num).toDouble(),
        include: (row['include_in_import']! as int) == 1);
  }

  Future<int> commit(String jobId, {required String subjectName}) async {
    try {
      return await _database.db.transaction((txn) async {
        final job = (await txn.query('import_jobs',
                where: 'id = ?', whereArgs: [jobId], limit: 1))
            .first;
        final documentId = job['document_id']! as String;
        final selected = (await txn.query('import_drafts',
                where: 'job_id = ? AND include_in_import = 1',
                whereArgs: [jobId]))
            .map(_fromRow)
            .where((draft) => draft.isValid)
            .toList();
        final subjectId =
            await _findOrCreate(txn, 'subjects', 'name', subjectName, {
          'id': _uuid.v4(),
          'name': subjectName,
          'sort_order': 0,
          'created_at': DateTime.now().millisecondsSinceEpoch
        });
        var imported = 0;
        for (final draft in selected) {
          final moduleName = (draft.moduleName?.trim().isNotEmpty ?? false)
              ? draft.moduleName!.trim()
              : 'Imported module';
          final moduleId = await _findOrCreate(
              txn,
              'modules',
              'name',
              moduleName,
              {
                'id': _uuid.v4(),
                'subject_id': subjectId,
                'name': moduleName,
                'sort_order': 0,
                'created_at': DateTime.now().millisecondsSinceEpoch
              },
              extraWhere: 'subject_id = ?',
              extraArgs: [subjectId]);
          final topicName = (draft.topicName?.trim().isNotEmpty ?? false)
              ? draft.topicName!.trim()
              : 'Uncategorized';
          final topicId = await _findOrCreate(
              txn,
              'topics',
              'name',
              topicName,
              {
                'id': _uuid.v4(),
                'module_id': moduleId,
                'name': topicName,
                'sort_order': 0,
                'estimated_minutes': 0,
                'created_at': DateTime.now().millisecondsSinceEpoch
              },
              extraWhere: 'module_id = ?',
              extraArgs: [moduleId]);
          final questionId = _uuid.v4();
          final now = DateTime.now().millisecondsSinceEpoch;
          await txn.insert('questions', {
            'id': questionId,
            'topic_id': topicId,
            'stem': draft.stem,
            'explanation': draft.explanation,
            'reference_text': draft.reference,
            'difficulty': 2,
            'source_document_id': documentId,
            'created_at': now,
            'updated_at': now
          });
          for (var i = 0; i < draft.options.length; i++) {
            final option = draft.options[i];
            await txn.insert('question_options', {
              'id': _uuid.v4(),
              'question_id': questionId,
              'option_key': option.key,
              'option_text': option.text,
              'is_correct': option.key == draft.correctKey ? 1 : 0,
              'sort_order': i
            });
          }
          imported++;
        }
        await txn.update(
            'import_jobs',
            {
              'status': 'completed',
              'completed_at': DateTime.now().millisecondsSinceEpoch
            },
            where: 'id = ?',
            whereArgs: [jobId]);
        await txn.update(
            'imported_documents',
            {
              'status': 'imported',
              'imported_at': DateTime.now().millisecondsSinceEpoch
            },
            where: 'id = ?',
            whereArgs: [documentId]);
        return imported;
      });
    } catch (error, stackTrace) {
      const sql =
          'Transactional insert into subjects/modules/topics/questions/question_options';
      developer.log('Import commit failed. SQL operation: $sql',
          name: 'MedQBank.Import', error: error, stackTrace: stackTrace);
      throw ImportDatabaseException(
          operation: 'save imported questions', sql: sql, cause: error);
    }
  }

  Future<String> _findOrCreate(Transaction txn, String table, String column,
      String value, Map<String, Object?> row,
      {String? extraWhere, List<Object?> extraArgs = const []}) async {
    final where = '$column = ?${extraWhere == null ? '' : ' AND $extraWhere'}';
    final found = await txn.query(table,
        columns: ['id'],
        where: where,
        whereArgs: [value, ...extraArgs],
        limit: 1);
    if (found.isNotEmpty) return found.first['id']! as String;
    await txn.insert(table, row);
    return row['id']! as String;
  }
}
