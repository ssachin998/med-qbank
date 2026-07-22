class ImportOptionDraft {
  const ImportOptionDraft({required this.key, required this.text});
  final String key;
  final String text;
  Map<String, Object?> toJson() => {'key': key, 'text': text};
  factory ImportOptionDraft.fromJson(Map<String, Object?> json) =>
      ImportOptionDraft(
          key: json['key']! as String, text: json['text']! as String);
}

class QuestionImportDraft {
  const QuestionImportDraft(
      {required this.id,
      required this.ordinal,
      required this.stem,
      required this.options,
      this.moduleName,
      this.topicName,
      this.correctKey,
      this.explanation,
      this.reference,
      this.confidence = 0,
      this.include = true});
  final String id;
  final int ordinal;
  final String? moduleName;
  final String? topicName;
  final String stem;
  final List<ImportOptionDraft> options;
  final String? correctKey;
  final String? explanation;
  final String? reference;
  final double confidence;
  final bool include;
  bool get isValid =>
      stem.trim().isNotEmpty &&
      options.length >= 2 &&
      correctKey != null &&
      options.any((option) => option.key == correctKey);
  QuestionImportDraft copyWith(
          {String? moduleName,
          String? topicName,
          String? stem,
          List<ImportOptionDraft>? options,
          String? correctKey,
          String? explanation,
          String? reference,
          double? confidence,
          bool? include}) =>
      QuestionImportDraft(
          id: id,
          ordinal: ordinal,
          moduleName: moduleName ?? this.moduleName,
          topicName: topicName ?? this.topicName,
          stem: stem ?? this.stem,
          options: options ?? this.options,
          correctKey: correctKey ?? this.correctKey,
          explanation: explanation ?? this.explanation,
          reference: reference ?? this.reference,
          confidence: confidence ?? this.confidence,
          include: include ?? this.include);
}

class ImportExtraction {
  const ImportExtraction(
      {required this.fileName,
      required this.filePath,
      required this.usedOcr,
      required this.drafts,
      required this.rawText,
      this.diagnostics = const []});
  final String fileName;
  final String filePath;
  final bool usedOcr;
  final List<QuestionImportDraft> drafts;
  final String rawText;
  final List<String> diagnostics;
}
