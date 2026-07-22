class SubjectRecord {
  const SubjectRecord(
      {required this.id,
      required this.name,
      required this.questions,
      required this.completed,
      required this.correct});
  final String id;
  final String name;
  final int questions;
  final int completed;
  final int correct;
  double get completion => questions == 0 ? 0 : completed / questions;
  double get accuracy => completed == 0 ? 0 : correct * 100 / completed;
}

class ModuleRecord {
  const ModuleRecord(
      {required this.id,
      required this.name,
      required this.questions,
      required this.completed,
      required this.correct});
  final String id;
  final String name;
  final int questions;
  final int completed;
  final int correct;
  double get completion => questions == 0 ? 0 : completed / questions;
  double get accuracy => completed == 0 ? 0 : correct * 100 / completed;
}

class TopicRecord {
  const TopicRecord(
      {required this.id,
      required this.name,
      required this.questions,
      required this.completed,
      required this.correct,
      required this.bookmarks});
  final String id;
  final String name;
  final int questions;
  final int completed;
  final int correct;
  final int bookmarks;
  double get accuracy => completed == 0 ? 0 : correct * 100 / completed;
}
