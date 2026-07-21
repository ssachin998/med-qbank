class QuestionSearchResult {
  const QuestionSearchResult(
      {required this.questionId,
      required this.stem,
      required this.topicName,
      required this.moduleName,
      required this.subjectName,
      required this.difficulty});
  final String questionId;
  final String stem;
  final String topicName;
  final String moduleName;
  final String subjectName;
  final int difficulty;
}

enum SearchFilter {
  all,
  correct,
  incorrect,
  skipped,
  bookmarked,
  flagged,
  recent,
  easy,
  medium,
  hard
}
