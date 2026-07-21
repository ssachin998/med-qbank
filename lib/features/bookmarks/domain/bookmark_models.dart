class BookmarkFolder {
  const BookmarkFolder(
      {required this.id,
      required this.name,
      this.colorValue,
      required this.count});
  final String id;
  final String name;
  final int? colorValue;
  final int count;
}

class BookmarkQuestion {
  const BookmarkQuestion(
      {required this.bookmarkId,
      required this.questionId,
      required this.stem,
      required this.topicName,
      required this.folderName,
      required this.createdAt});
  final String bookmarkId;
  final String questionId;
  final String stem;
  final String topicName;
  final String folderName;
  final DateTime createdAt;
}
