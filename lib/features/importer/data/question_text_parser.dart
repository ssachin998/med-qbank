import 'package:uuid/uuid.dart';

import '../domain/import_models.dart';

/// Conservative, explainable parser for common exam-PDF layouts. It never
/// invents an answer: drafts without a detected key remain invalid for review.
class QuestionTextParser {
  static const _uuid = Uuid();
  static final _question = RegExp(r'^\s*(\d{1,5})[\.)\-:]\s+(.+)$');
  static final _option = RegExp(r'^\s*\(?([A-Ea-e])\)?[\.)\-:]\s+(.+)$');
  static final _answer = RegExp(
      r'^\s*(?:ans(?:wer)?|correct\s*(?:answer)?|key)\s*[:\-]?\s*\(?([A-Ea-e])\)?\b',
      caseSensitive: false);
  static final _explanation = RegExp(
      r'^\s*(?:explanation|discussion|rationale)\s*[:\-]?\s*(.*)$',
      caseSensitive: false);
  static final _reference =
      RegExp(r'^\s*(?:reference|ref)\s*[:\-]?\s*(.*)$', caseSensitive: false);

  List<QuestionImportDraft> parse(String text, {required bool includeTheory}) {
    final drafts = <_MutableDraft>[];
    _MutableDraft? current;
    var module = 'Imported content';
    var topic = 'Uncategorized';
    var mode = _ParseMode.stem;
    for (final rawLine in text.replaceAll('\r', '').split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final questionMatch = _question.firstMatch(line);
      if (questionMatch != null) {
        if (current != null) drafts.add(current);
        current = _MutableDraft(
            ordinal: int.parse(questionMatch.group(1)!),
            stem: questionMatch.group(2)!,
            module: module,
            topic: topic);
        mode = _ParseMode.stem;
        continue;
      }
      if (current == null) {
        final heading = _heading(line);
        if (heading != null) {
          module = heading.$1 ?? module;
          topic = heading.$2 ?? topic;
        }
        continue;
      }
      final optionMatch = _option.firstMatch(line);
      if (optionMatch != null) {
        current.options.add(ImportOptionDraft(
            key: optionMatch.group(1)!.toUpperCase(),
            text: optionMatch.group(2)!));
        mode = _ParseMode.option;
        continue;
      }
      final answerMatch = _answer.firstMatch(line);
      if (answerMatch != null) {
        current.correctKey = answerMatch.group(1)!.toUpperCase();
        mode = _ParseMode.answer;
        continue;
      }
      final explanationMatch = _explanation.firstMatch(line);
      if (explanationMatch != null) {
        current.explanation.write(explanationMatch.group(1) ?? '');
        mode = _ParseMode.explanation;
        continue;
      }
      final referenceMatch = _reference.firstMatch(line);
      if (referenceMatch != null) {
        current.reference.write(referenceMatch.group(1) ?? '');
        mode = _ParseMode.reference;
        continue;
      }
      switch (mode) {
        case _ParseMode.stem:
          current.stem.write(' $line');
          break;
        case _ParseMode.option:
          if (current.options.isNotEmpty) {
            final last = current.options.removeLast();
            current.options.add(
                ImportOptionDraft(key: last.key, text: '${last.text} $line'));
          }
          break;
        case _ParseMode.explanation:
          current.explanation.write(' $line');
          break;
        case _ParseMode.reference:
          current.reference.write(' $line');
          break;
        case _ParseMode.answer:
          break;
      }
    }
    if (current != null) drafts.add(current);
    return drafts
        .map((draft) => draft.freeze())
        .where((draft) => includeTheory || draft.options.length >= 2)
        .toList(growable: false);
  }

  /// Headings may be supplied as `Module: ...`, `Topic: ...`, or all-caps text.
  (String?, String?)? _heading(String line) {
    final labeled =
        RegExp(r'^(module|topic|subject)\s*[:\-]\s*(.+)$', caseSensitive: false)
            .firstMatch(line);
    if (labeled != null) {
      return labeled.group(1)!.toLowerCase() == 'topic'
          ? (null, labeled.group(2)!.trim())
          : (labeled.group(2)!.trim(), null);
    }
    final upper = line.length <= 80 &&
        line.length > 2 &&
        line == line.toUpperCase() &&
        RegExp(r'^[A-Z0-9 &/\-]+$').hasMatch(line);
    return upper ? (null, _titleCase(line)) : null;
  }

  String _titleCase(String input) => input
      .toLowerCase()
      .split(' ')
      .map((word) =>
          word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

enum _ParseMode { stem, option, answer, explanation, reference }

class _MutableDraft {
  _MutableDraft(
      {required this.ordinal,
      required String stem,
      required this.module,
      required this.topic})
      : stem = StringBuffer(stem);
  final int ordinal;
  final String module, topic;
  final StringBuffer stem;
  final List<ImportOptionDraft> options = [];
  String? correctKey;
  final StringBuffer explanation = StringBuffer();
  final StringBuffer reference = StringBuffer();
  QuestionImportDraft freeze() {
    final answer = correctKey;
    final valid = options.length >= 2 &&
        answer != null &&
        options.any((option) => option.key == answer);
    return QuestionImportDraft(
        id: QuestionTextParser._uuid.v4(),
        ordinal: ordinal,
        moduleName: module,
        topicName: topic,
        stem: stem.toString().trim(),
        options: List.unmodifiable(options),
        correctKey: answer,
        explanation: explanation.toString().trim().isEmpty
            ? null
            : explanation.toString().trim(),
        reference: reference.toString().trim().isEmpty
            ? null
            : reference.toString().trim(),
        confidence: valid
            ? .9
            : options.length >= 2
                ? .55
                : .25);
  }
}
