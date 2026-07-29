import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/json_zip_models.dart';

class JsonZipImportRepository {
  JsonZipImportRepository(this._database);
  final AppDatabase _database;
  static const _uuid = Uuid();

  Future<JsonZipImportResult> importPackage(JsonZipPackage package) async {
    final invalid =
        package.questions.where((question) => !question.isValid).toList();
    final missingImages = package.questions
        .expand((question) => question.images)
        .where((image) => !package.images.containsKey(image.relativePath))
        .toList();
    if (invalid.isNotEmpty || missingImages.isNotEmpty) {
      throw JsonZipImportException(
          'Validation failed: ${invalid.length} invalid questions and ${missingImages.length} missing image references. Nothing was imported.');
    }
    final mediaRoot = Directory(p.join(
        (await getApplicationDocumentsDirectory()).path,
        'qbank_media',
        _safeName(package.sourceName)));
    await mediaRoot.create(recursive: true);
    final copied = <String, String>{};
    for (final entry in package.images.entries) {
      final destination = File(p.join(mediaRoot.path, entry.key));
      await destination.parent.create(recursive: true);
      await destination.writeAsBytes(entry.value, flush: true);
      copied[entry.key] = destination.path;
    }
    try {
      return await _database.db.transaction((txn) async {
        final now = DateTime.now().millisecondsSinceEpoch;
        final documentId = _uuid.v4();
        await txn.insert('imported_documents', {
          'id': documentId,
          'file_name': package.sourceName,
          'file_path': 'json-zip://${package.sourceName}',
          'status': 'importing',
          'created_at': now
        });
        final subjectId = await _findOrCreate(
            txn, 'subjects', 'name', package.subject, {
          'id': _uuid.v4(),
          'name': package.subject,
          'sort_order': 0,
          'created_at': now
        });
        final chapters = {
          for (final chapter in package.chapters) chapter.id: chapter
        };
        var imported = 0;
        for (final question in package.questions) {
          final chapter = chapters[question.chapterId];
          if (chapter == null) {
            throw JsonZipImportException(
                'Question ${question.id} refers to missing chapter ${question.chapterId}.');
          }
          final moduleId = await _findOrCreate(
              txn,
              'modules',
              'name',
              chapter.title,
              {
                'id': _uuid.v4(),
                'subject_id': subjectId,
                'name': chapter.title,
                'sort_order': chapter.number,
                'created_at': now
              },
              extraWhere: 'subject_id = ?',
              extraArgs: [subjectId]);
          final topicId = await _findOrCreate(
              txn,
              'topics',
              'name',
              'Chapter Questions',
              {
                'id': _uuid.v4(),
                'module_id': moduleId,
                'name': 'Chapter Questions',
                'sort_order': 0,
                'estimated_minutes': 0,
                'created_at': now
              },
              extraWhere: 'module_id = ?',
              extraArgs: [moduleId]);
          final existing = await txn.query('questions',
              columns: ['id'],
              where: 'id = ?',
              whereArgs: [question.id],
              limit: 1);
          if (existing.isNotEmpty) continue;
          final questionId = question.id;
          final primaryImage = question.images
              .where((image) => image.role == 'question')
              .map((image) => copied[image.relativePath])
              .whereType<String>()
              .firstOrNull;
          await txn.insert('questions', {
            'id': questionId,
            'topic_id': topicId,
            'stem': question.stem,
            'explanation': question.explanation,
            'reference_text': question.tags.join(', '),
            'difficulty': 2,
            'image_path': primaryImage,
            'source_document_id': documentId,
            'created_at': now,
            'updated_at': now
          });
          for (var index = 0; index < question.options.length; index++) {
            final option = question.options[index];
            final primaryOptionImage = option.images
                .map((image) => copied[image.relativePath])
                .whereType<String>()
                .firstOrNull;
            await txn.insert('question_options', {
              'id': _uuid.v4(),
              'question_id': questionId,
              'option_key': option.id,
              'option_text': option.text,
              'image_path': primaryOptionImage,
              'is_correct': question.correctOptions.contains(option.id) ? 1 : 0,
              'sort_order': index
            });
          }
          for (var index = 0; index < question.images.length; index++) {
            final image = question.images[index];
            final localPath = copied[image.relativePath]!;
            await txn.insert('question_media', {
              'id': _uuid.v4(),
              'question_id': questionId,
              'role': image.role,
              'local_path': localPath,
              'source_path': image.relativePath,
              'sort_order': index
            });
          }
          for (var index = 0; index < question.tables.length; index++) {
            await txn.insert('question_tables', {
              'id': _uuid.v4(),
              'question_id': questionId,
              'table_json': question.tables[index],
              'sort_order': index
            });
          }
          imported++;
        }
        await txn.update(
            'imported_documents',
            {
              'status': 'imported',
              'imported_at': DateTime.now().millisecondsSinceEpoch
            },
            where: 'id = ?',
            whereArgs: [documentId]);
        return JsonZipImportResult(
            imported: imported,
            skippedDuplicates: package.questions.length - imported,
            copiedImages: copied.length,
            unclaimedImages: package.report.unclaimedImages,
            warnings: package.report.warnings);
      });
    } catch (_) {
      await mediaRoot.delete(recursive: true);
      rethrow;
    }
  }

  Future<String> _findOrCreate(Transaction txn, String table, String column,
      String value, Map<String, Object?> row,
      {String? extraWhere, List<Object?> extraArgs = const []}) async {
    final where = '$column = ?${extraWhere == null ? '' : ' AND $extraWhere'}';
    final rows = await txn.query(table,
        columns: ['id'],
        where: where,
        whereArgs: [value, ...extraArgs],
        limit: 1);
    if (rows.isNotEmpty) return rows.first['id']! as String;
    await txn.insert(table, row);
    return row['id']! as String;
  }

  String _safeName(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
}

class JsonZipImportResult {
  const JsonZipImportResult(
      {required this.imported,
      required this.skippedDuplicates,
      required this.copiedImages,
      required this.unclaimedImages,
      required this.warnings});
  final int imported, skippedDuplicates, copiedImages, unclaimedImages;
  final List<String> warnings;
}

class JsonZipImportException implements Exception {
  const JsonZipImportException(this.message);
  final String message;
  @override
  String toString() => message;
}

extension FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
