class JsonZipChapter {
  const JsonZipChapter(
      {required this.id,
      required this.subject,
      required this.number,
      required this.title});
  final String id, subject, title;
  final int number;
}

class JsonZipImage {
  const JsonZipImage({required this.role, required this.relativePath});
  final String role;
  final String relativePath;
}

class JsonZipQuestion {
  const JsonZipQuestion(
      {required this.id,
      required this.subject,
      required this.chapterId,
      required this.number,
      required this.stem,
      required this.options,
      required this.correctOptions,
      required this.explanation,
      required this.images,
      required this.tables,
      required this.tags});
  final String id, subject, chapterId, stem, explanation;
  final int number;
  final List<JsonZipOption> options;
  final List<String> correctOptions, tables, tags;
  final List<JsonZipImage> images;
  bool get isValid =>
      id.isNotEmpty &&
      stem.trim().isNotEmpty &&
      options.length >= 2 &&
      correctOptions.isNotEmpty &&
      correctOptions
          .every((key) => options.any((option) => option.id == key)) &&
      explanation.trim().isNotEmpty;
}

class JsonZipOption {
  const JsonZipOption(
      {required this.id, required this.text, required this.images});
  final String id, text;
  final List<JsonZipImage> images;
}

class JsonZipPackage {
  const JsonZipPackage(
      {required this.sourceName,
      required this.subject,
      required this.chapters,
      required this.questions,
      required this.images,
      required this.report});
  final String sourceName, subject;
  final List<JsonZipChapter> chapters;
  final List<JsonZipQuestion> questions;
  final Map<String, List<int>> images;
  final JsonZipImportReport report;
}

class JsonZipImportReport {
  const JsonZipImportReport(
      {required this.questionsFound,
      required this.validQuestions,
      required this.imagesFound,
      required this.unclaimedImages,
      required this.warnings});
  final int questionsFound, validQuestions, imagesFound, unclaimedImages;
  final List<String> warnings;
}
