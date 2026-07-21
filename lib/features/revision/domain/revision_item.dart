class RevisionQuestion {
  const RevisionQuestion(
      {required this.id,
      required this.questionId,
      required this.stem,
      required this.topicName,
      required this.source,
      required this.dueAt});
  final String id;
  final String questionId;
  final String stem;
  final String topicName;
  final String source;
  final DateTime dueAt;
}
