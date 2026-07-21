import '../../../core/database/app_database.dart';
import '../domain/revision_item.dart';

/// Builds durable revision queues from user behaviour. A question can retain a
/// separate schedule per source, so a bookmark never erases a wrong-answer cue.
class RevisionRepository {
  RevisionRepository(this._database);
  final AppDatabase _database;

  Future<void> refreshAutomaticQueues() async {
    final due = DateTime.now().millisecondsSinceEpoch;
    final batch = _database.db.batch();
    batch.execute(
        '''INSERT OR IGNORE INTO revision_items(id, question_id, source, due_at)
      SELECT lower(hex(randomblob(16))), a.question_id, 'wrong', ? FROM attempts a
      WHERE a.is_correct = 0 GROUP BY a.question_id''', [due]);
    batch.execute(
        '''INSERT OR IGNORE INTO revision_items(id, question_id, source, due_at)
      SELECT lower(hex(randomblob(16))), question_id, 'flagged', ? FROM question_flags''',
        [due]);
    batch.execute(
        '''INSERT OR IGNORE INTO revision_items(id, question_id, source, due_at)
      SELECT lower(hex(randomblob(16))), question_id, 'bookmarked', ? FROM bookmarks''',
        [due]);
    await batch.commit(noResult: true);
  }

  Future<List<RevisionQuestion>> dueQuestions({int? limit}) async {
    await refreshAutomaticQueues();
    final rows = await _database.db.rawQuery('''
      SELECT r.id, r.question_id, r.source, r.due_at, q.stem, t.name AS topic_name
      FROM revision_items r JOIN questions q ON q.id = r.question_id
      LEFT JOIN topics t ON t.id = q.topic_id
      WHERE r.due_at <= ? ORDER BY r.due_at ASC
      ${limit == null ? '' : 'LIMIT $limit'}
    ''', [DateTime.now().millisecondsSinceEpoch]);
    return rows
        .map((row) => RevisionQuestion(
              id: row['id']! as String,
              questionId: row['question_id']! as String,
              stem: row['stem']! as String,
              source: row['source']! as String,
              topicName: (row['topic_name'] as String?) ?? 'Uncategorized',
              dueAt: DateTime.fromMillisecondsSinceEpoch(row['due_at']! as int),
            ))
        .toList(growable: false);
  }

  Future<void> markReviewed(String revisionItemId,
      {bool correct = true}) async {
    final rows = await _database.db.query('revision_items',
        where: 'id = ?', whereArgs: [revisionItemId], limit: 1);
    if (rows.isEmpty) return;
    final current = rows.first;
    final repetitions = (current['repetitions']! as int) + (correct ? 1 : 0);
    final nextInterval = correct ? [1, 3, 7, 30][repetitions.clamp(0, 3)] : 1;
    final now = DateTime.now();
    await _database.db.update(
        'revision_items',
        {
          'repetitions': repetitions,
          'interval_days': nextInterval,
          'last_reviewed_at': now.millisecondsSinceEpoch,
          'due_at':
              now.add(Duration(days: nextInterval)).millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [revisionItemId]);
  }
}
