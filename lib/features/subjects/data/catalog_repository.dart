import '../../../core/database/app_database.dart';
import '../domain/catalog_records.dart';

class CatalogRepository {
  CatalogRepository(this._database);
  final AppDatabase _database;

  Future<List<SubjectRecord>> subjects() async =>
      (await _database.db.rawQuery('''
    SELECT s.id, s.name, COUNT(DISTINCT q.id) AS questions,
      COUNT(DISTINCT CASE WHEN a.is_correct IS NOT NULL THEN q.id END) AS completed,
      COUNT(DISTINCT CASE WHEN a.is_correct = 1 THEN q.id END) AS correct
    FROM subjects s LEFT JOIN modules m ON m.subject_id=s.id
    LEFT JOIN topics t ON t.module_id=m.id LEFT JOIN questions q ON q.topic_id=t.id
    LEFT JOIN attempts a ON a.question_id=q.id
    GROUP BY s.id ORDER BY s.sort_order, s.name COLLATE NOCASE
  '''))
          .map((row) => SubjectRecord(
              id: row['id']! as String,
              name: row['name']! as String,
              questions: row['questions']! as int,
              completed: row['completed']! as int,
              correct: row['correct']! as int))
          .toList(growable: false);

  Future<List<ModuleRecord>> modules(String subjectId) async =>
      (await _database.db.rawQuery('''
    SELECT m.id, m.name, COUNT(DISTINCT q.id) AS questions,
      COUNT(DISTINCT CASE WHEN a.is_correct IS NOT NULL THEN q.id END) AS completed,
      COUNT(DISTINCT CASE WHEN a.is_correct = 1 THEN q.id END) AS correct
    FROM modules m LEFT JOIN topics t ON t.module_id=m.id LEFT JOIN questions q ON q.topic_id=t.id
    LEFT JOIN attempts a ON a.question_id=q.id WHERE m.subject_id=?
    GROUP BY m.id ORDER BY m.sort_order, m.name COLLATE NOCASE
  ''', [subjectId]))
          .map((row) => ModuleRecord(
              id: row['id']! as String,
              name: row['name']! as String,
              questions: row['questions']! as int,
              completed: row['completed']! as int,
              correct: row['correct']! as int))
          .toList(growable: false);

  Future<List<TopicRecord>> topics(String moduleId) async =>
      (await _database.db.rawQuery('''
    SELECT t.id, t.name, COUNT(DISTINCT q.id) AS questions,
      COUNT(DISTINCT CASE WHEN a.is_correct IS NOT NULL THEN q.id END) AS completed,
      COUNT(DISTINCT CASE WHEN a.is_correct = 1 THEN q.id END) AS correct,
      COUNT(DISTINCT b.id) AS bookmarks
    FROM topics t LEFT JOIN questions q ON q.topic_id=t.id LEFT JOIN attempts a ON a.question_id=q.id
    LEFT JOIN bookmarks b ON b.question_id=q.id WHERE t.module_id=?
    GROUP BY t.id ORDER BY t.sort_order, t.name COLLATE NOCASE
  ''', [moduleId]))
          .map((row) => TopicRecord(
              id: row['id']! as String,
              name: row['name']! as String,
              questions: row['questions']! as int,
              completed: row['completed']! as int,
              correct: row['correct']! as int,
              bookmarks: row['bookmarks']! as int))
          .toList(growable: false);
}
