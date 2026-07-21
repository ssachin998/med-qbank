import '../../../core/database/app_database.dart';
import '../domain/search_result.dart';

class SearchRepository {
  SearchRepository(this._database);
  final AppDatabase _database;

  Future<List<QuestionSearchResult>> search(String query,
      {SearchFilter filter = SearchFilter.all}) async {
    if (query.trim().isEmpty) return const [];
    final tokens = query
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9]+'))
        .where((token) => token.isNotEmpty);
    final ftsQuery = tokens.map((token) => '$token*').join(' AND ');
    if (ftsQuery.isEmpty) return const [];
    final where = <String>[
      'q.is_active = 1',
      '(question_search MATCH ? OR t.name LIKE ? OR m.name LIKE ? OR s.name LIKE ?)'
    ];
    final like = '%${query.trim()}%';
    final values = <Object?>[ftsQuery, like, like, like];
    switch (filter) {
      case SearchFilter.correct:
        where.add(
            'EXISTS (SELECT 1 FROM attempts a WHERE a.question_id = q.id AND a.is_correct = 1)');
        break;
      case SearchFilter.incorrect:
        where.add(
            'EXISTS (SELECT 1 FROM attempts a WHERE a.question_id = q.id AND a.is_correct = 0)');
        break;
      case SearchFilter.skipped:
        where.add(
            'EXISTS (SELECT 1 FROM attempts a WHERE a.question_id = q.id AND a.is_correct IS NULL)');
        break;
      case SearchFilter.bookmarked:
        where.add(
            'EXISTS (SELECT 1 FROM bookmarks b WHERE b.question_id = q.id)');
        break;
      case SearchFilter.flagged:
        where.add(
            'EXISTS (SELECT 1 FROM question_flags f WHERE f.question_id = q.id)');
        break;
      case SearchFilter.recent:
        where.add(
            'EXISTS (SELECT 1 FROM attempts a WHERE a.question_id = q.id AND a.attempted_at >= ?)');
        values.add(DateTime.now()
            .subtract(const Duration(days: 7))
            .millisecondsSinceEpoch);
        break;
      case SearchFilter.easy:
        where.add('q.difficulty = 1');
        break;
      case SearchFilter.medium:
        where.add('q.difficulty = 2');
        break;
      case SearchFilter.hard:
        where.add('q.difficulty = 3');
        break;
      case SearchFilter.all:
        break;
    }
    final rows = await _database.db.rawQuery('''
      SELECT q.id, q.stem, q.difficulty, t.name AS topic_name, m.name AS module_name, s.name AS subject_name
      FROM question_search
      JOIN questions q ON q.id = question_search.question_id
      LEFT JOIN topics t ON t.id = q.topic_id
      LEFT JOIN modules m ON m.id = t.module_id
      LEFT JOIN subjects s ON s.id = m.subject_id
      WHERE ${where.join(' AND ')}
      ORDER BY q.updated_at DESC LIMIT 100
    ''', values);
    return rows
        .map((row) => QuestionSearchResult(
              questionId: row['id']! as String,
              stem: row['stem']! as String,
              difficulty: row['difficulty']! as int,
              topicName: (row['topic_name'] as String?) ?? 'Uncategorized',
              moduleName: (row['module_name'] as String?) ?? '',
              subjectName: (row['subject_name'] as String?) ?? '',
            ))
        .toList(growable: false);
  }
}
