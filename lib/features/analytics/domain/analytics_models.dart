class StudyAnalytics {
  const StudyAnalytics(
      {required this.solved,
      required this.correct,
      required this.totalSeconds,
      required this.averageScore,
      required this.subjects,
      required this.dailyActivity});
  final int solved;
  final int correct;
  final int totalSeconds;
  final double averageScore;
  final List<AccuracyBreakdown> subjects;
  final List<DailyActivity> dailyActivity;
  double get accuracy => solved == 0 ? 0 : correct * 100 / solved;
}

class AccuracyBreakdown {
  const AccuracyBreakdown(
      {required this.name, required this.attempted, required this.correct});
  final String name;
  final int attempted;
  final int correct;
  double get accuracy => attempted == 0 ? 0 : correct * 100 / attempted;
}

class DailyActivity {
  const DailyActivity({required this.day, required this.questions});
  final DateTime day;
  final int questions;
}
