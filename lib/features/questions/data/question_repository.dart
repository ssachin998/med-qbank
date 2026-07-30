import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/question.dart';

/// Data boundary for question delivery and attempt persistence. It deliberately
/// returns only content imported by the device owner.
class QuestionRepository {
  QuestionRepository(this._database);
  final AppDatabase _database;
  static const _uuid = Uuid();

  Future<List<QuestionDetail>> questionsForTopic(String topicId) async {
    final rows = await _database.db.query('questions',
        where: 'topic_id = ? AND is_active = 1',
        whereArgs: [topicId],
        orderBy: 'created_at ASC');
    return _withOptions(rows);
  }

  Future<List<QuestionDetail>> questionsByIds(List<String> questionIds) async {
    if (questionIds.isEmpty) return const [];
    // SQLite has a bind-variable limit, so work in chunks for large revision lists.
    final rows = <Map<String, Object?>>[];
    for (final ids in _chunks(questionIds, 900)) {
      final placeholders = List.filled(ids.length, '?').join(',');
      rows.addAll(await _database.db.query('questions',
          where: 'id IN ($placeholders) AND is_active = 1', whereArgs: ids));
    }
    final loaded = await _withOptions(rows);
    final byId = {for (final question in loaded) question.id: question};
    return questionIds
        .map((id) => byId[id])
        .whereType<QuestionDetail>()
        .toList(growable: false);
  }

  /// Avoids an N+1 option query when loading a session with hundreds of items.
  Future<List<QuestionDetail>> _withOptions(
      List<Map<String, Object?>> questionRows) async {
    if (questionRows.isEmpty) return const [];
    final optionsByQuestion = <String, List<QuestionOption>>{};
    final tablesByQuestion = <String, List<QuestionTable>>{};
    final solutionImagesByQuestion = <String, List<String>>{};
    final ids = questionRows.map((row) => row['id']! as String).toList();
    for (final chunk in _chunks(ids, 900)) {
      final placeholders = List.filled(chunk.length, '?').join(',');
      final optionRows = await _database.db.query('question_options',
          where: 'question_id IN ($placeholders)',
          whereArgs: chunk,
          orderBy: 'question_id, sort_order');
      for (final option in optionRows) {
        final questionId = option['question_id']! as String;
        (optionsByQuestion[questionId] ??= []).add(QuestionOption(
            id: option['id']! as String,
            key: option['option_key']! as String,
            text: option['option_text']! as String,
            imagePath: option['image_path'] as String?,
            isCorrect: (option['is_correct']! as int) == 1));
      }
      final tableRows = await _database.db.query('question_tables',
          where: 'question_id IN ($placeholders)',
          whereArgs: chunk,
          orderBy: 'question_id, sort_order');
      for (final table in tableRows) {
        final rawJson = table['table_json']! as String;
        final decoded = jsonDecode(rawJson);
        final markdown = decoded is Map
            ? (decoded['markdown'] as String? ?? rawJson)
            : rawJson;
        final questionId = table['question_id']! as String;
        (tablesByQuestion[questionId] ??= [])
            .add(QuestionTable(rawJson: rawJson, markdown: markdown));
      }
      final mediaRows = await _database.db.query('question_media',
          columns: ['question_id', 'role', 'local_path'],
          where: 'question_id IN ($placeholders) AND role = ?',
          whereArgs: [...chunk, 'solution'],
          orderBy: 'question_id, sort_order');
      for (final media in mediaRows) {
        final questionId = media['question_id']! as String;
        (solutionImagesByQuestion[questionId] ??= [])
            .add(media['local_path']! as String);
      }
    }
    return questionRows
        .map((row) => QuestionDetail(
            id: row['id']! as String,
            topicId: row['topic_id']! as String,
            stem: row['stem']! as String,
            explanation: row['explanation'] as String?,
            reference: row['reference_text'] as String?,
            imagePath: row['image_path'] as String?,
            difficulty: row['difficulty']! as int,
            tables: tablesByQuestion[row['id']! as String] ?? const [],
            solutionImagePaths:
                solutionImagesByQuestion[row['id']! as String] ?? const [],
            options: optionsByQuestion[row['id']! as String] ?? const []))
        .toList(growable: false);
  }

  Iterable<List<T>> _chunks<T>(List<T> source, int size) sync* {
    for (var index = 0; index < source.length; index += size) {
      yield source.sublist(
          index, index + size > source.length ? source.length : index + size);
    }
  }

  Future<String> createTestSession({required int negativeMarkingMilli}) async {
    final id = _uuid.v4();
    await _database.db.insert('test_sessions', {
      'id': id,
      'mode': 'test',
      'started_at': DateTime.now().millisecondsSinceEpoch,
      'negative_marking': negativeMarkingMilli / 1000,
    });
    return id;
  }

  Future<void> saveAttempts({
    required List<QuestionResponse> responses,
    required String mode,
    String? testSessionId,
  }) async {
    if (responses.isEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = _database.db.batch();
    for (final response in responses) {
      batch.insert('attempts', {
        'id': _uuid.v4(),
        'question_id': response.questionId,
        'selected_option_id': response.selectedOptionId,
        'mode': mode,
        'is_correct':
            response.isCorrect == null ? null : (response.isCorrect! ? 1 : 0),
        'elapsed_seconds': response.elapsedSeconds,
        'attempted_at': now,
        'test_session_id': testSessionId,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<void> finishTestSession(String id) => _database.db.update(
        'test_sessions',
        {'finished_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [id],
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
}
