import '../../../core/database/app_database.dart';
import '../domain/analytics_models.dart';

class AnalyticsRepository {
  AnalyticsRepository(this._database);
  final AppDatabase _database;

  Future<StudyAnalytics> load() async {
    final totals = (await _database.db.rawQuery('''
      SELECT COUNT(*) AS solved,
        COALESCE(SUM(CASE WHEN is_correct = 1 THEN 1 ELSE 0 END), 0) AS correct,
        COALESCE(SUM(elapsed_seconds), 0) AS seconds
      FROM attempts WHERE is_correct IS NOT NULL
    ''')).first;
    final subjects = await _database.db.rawQuery('''
      SELECT s.name, COUNT(a.id) AS attempted,
        COALESCE(SUM(CASE WHEN a.is_correct = 1 THEN 1 ELSE 0 END), 0) AS correct
      FROM subjects s
      JOIN modules m ON m.subject_id = s.id
      JOIN topics t ON t.module_id = m.id
      JOIN questions q ON q.topic_id = t.id
      LEFT JOIN attempts a ON a.question_id = q.id AND a.is_correct IS NOT NULL
      GROUP BY s.id HAVING COUNT(a.id) > 0
      ORDER BY (CAST(COALESCE(SUM(CASE WHEN a.is_correct = 1 THEN 1 ELSE 0 END), 0) AS REAL) / COUNT(a.id)) ASC
    ''');
    final since = DateTime.now().subtract(const Duration(days: 27));
    final activityRows = await _database.db.rawQuery('''
      SELECT date(attempted_at / 1000, 'unixepoch', 'localtime') AS day, COUNT(*) AS count
      FROM attempts WHERE attempted_at >= ? AND is_correct IS NOT NULL
      GROUP BY day
    ''', [since.millisecondsSinceEpoch]);
    final counts = {
      for (final row in activityRows)
        row['day']! as String: row['count']! as int
    };
    final daily = List.generate(28, (i) {
      final day =
          DateTime(since.year, since.month, since.day).add(Duration(days: i));
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      return DailyActivity(day: day, questions: counts[key] ?? 0);
    });
    final solved = totals['solved']! as int;
    final correct = totals['correct']! as int;
    return StudyAnalytics(
      solved: solved,
      correct: correct,
      totalSeconds: totals['seconds']! as int,
      averageScore: solved == 0 ? 0 : correct * 100 / solved,
      subjects: subjects
          .map((row) => AccuracyBreakdown(
              name: row['name']! as String,
              attempted: row['attempted']! as int,
              correct: row['correct']! as int))
          .toList(growable: false),
      dailyActivity: daily,
    );
  }
}
