class QuestionOption {
  const QuestionOption({
    required this.id,
    required this.key,
    required this.text,
    required this.isCorrect,
    this.imagePath,
  });

  final String id;
  final String key;
  final String text;
  final bool isCorrect;
  final String? imagePath;
}

class QuestionTable {
  const QuestionTable({required this.rawJson, required this.markdown});
  final String rawJson;
  final String markdown;
}

class QuestionDetail {
  const QuestionDetail({
    required this.id,
    required this.topicId,
    required this.stem,
    required this.options,
    required this.difficulty,
    this.tables = const [],
    this.solutionImagePaths = const [],
    this.explanation,
    this.reference,
    this.imagePath,
  });

  final String id;
  final String topicId;
  final String stem;
  final List<QuestionOption> options;
  final int difficulty;
  final List<QuestionTable> tables;
  final List<String> solutionImagePaths;
  final String? explanation;
  final String? reference;
  final String? imagePath;

  QuestionOption? get correctOption {
    for (final option in options) {
      if (option.isCorrect) return option;
    }
    return null;
  }
}

class QuestionResponse {
  const QuestionResponse({
    required this.questionId,
    required this.selectedOptionId,
    required this.isCorrect,
    required this.elapsedSeconds,
  });

  final String questionId;
  final String? selectedOptionId;
  final bool? isCorrect;
  final int elapsedSeconds;
}
