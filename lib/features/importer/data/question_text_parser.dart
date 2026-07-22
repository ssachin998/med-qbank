import 'package:uuid/uuid.dart';

import '../domain/import_models.dart';

/// Parses repeated PDF blocks of:
/// Chapter → Question X: → a)/b)/… → Answer Key → Detailed Explanations.
/// Answers and explanations are linked by their printed question number.
class QuestionTextParser {
  static const _uuid = Uuid();
  static final _questionHeader = RegExp(
      r'^\s*question\s*(\d{1,6})\s*(?::|\.|\)|\-)?\s*(.*)$',
      caseSensitive: false);
  static final _numberedQuestion =
      RegExp(r'^\s*(\d{1,6})\s*(?:[:.)\-])\s*(.*)$');
  static final _option = RegExp(r'^\s*\(?([a-z])\)?\s*(?:[.)]|:|\-)\s*(.*)$',
      caseSensitive: false);
  static final _solutionHeader = RegExp(
      r'^\s*(?:solution|explanation|detailed\s*explanation)\s*(?:to|for)?\s*question\s*(\d{1,6})\s*[:.)\-]?\s*(.*)$',
      caseSensitive: false);

  List<QuestionImportDraft> parse(String text, {required bool includeTheory}) =>
      parseWithDiagnostics(text, includeTheory: includeTheory).drafts;

  ParseOutput parseWithDiagnostics(String text, {required bool includeTheory}) {
    final lines = _normalise(text);
    final diagnostics = <String>[
      'Input: ${text.length} characters, ${lines.length} normalized lines.'
    ];
    final parsed = _parseAllSections(lines);
    final drafts = <QuestionImportDraft>[];
    for (final question in parsed.questions) {
      final answer =
          parsed.answers[_questionKey(question.blockId, question.number)];
      final explanation =
          parsed.explanations[_questionKey(question.blockId, question.number)];
      final valid = answer != null &&
          question.options.any((option) => option.key == answer);
      drafts.add(QuestionImportDraft(
        id: _uuid.v4(),
        ordinal: question.number,
        moduleName: question.chapter,
        topicName: question.chapter,
        stem: question.stem.toString().trim(),
        options: List.unmodifiable(question.options),
        correctKey: answer,
        explanation:
            explanation?.trim().isEmpty ?? true ? null : explanation!.trim(),
        confidence: valid
            ? .98
            : question.options.length >= 2
                ? .65
                : .25,
      ));
    }
    final visible = includeTheory
        ? drafts
        : drafts
            .where((draft) => draft.options.length >= 2)
            .toList(growable: false);
    final ready = visible.where((draft) => draft.isValid).length;
    diagnostics.add(
        'Detected ${parsed.questions.length} question headers, ${parsed.answers.length} answer-key rows, ${parsed.explanations.length} detailed explanations; $ready drafts are ready.');
    if (parsed.questions.isEmpty) {
      diagnostics.add('No question headers matched. Expected: "Question 1:".');
    }
    if (parsed.answerKeySections == 0) {
      diagnostics.add('No Answer Key heading matched.');
    }
    if (parsed.explanationSections == 0) {
      diagnostics.add('No Detailed Explanations heading matched.');
    }
    return ParseOutput(drafts: visible, diagnostics: diagnostics);
  }

  _ParsedDocument _parseAllSections(List<String> lines) {
    final result = _ParsedDocument();
    var phase = _Phase.preamble;
    var chapter = 'Imported content';
    var blockId = 0;
    _QuestionBuffer? currentQuestion;
    int? currentSolutionNumber;
    int? currentSolutionBlockId;
    StringBuffer? currentSolution;

    void saveQuestion() {
      if (currentQuestion != null) result.questions.add(currentQuestion!);
      currentQuestion = null;
    }

    void saveSolution() {
      if (currentSolutionNumber != null &&
          currentSolution != null &&
          currentSolutionBlockId != null) {
        result.explanations[
                _questionKey(currentSolutionBlockId!, currentSolutionNumber!)] =
            currentSolution.toString().trim();
      }
      currentSolutionNumber = null;
      currentSolutionBlockId = null;
      currentSolution = null;
    }

    for (final line in lines) {
      if (RegExp(r'^answer\s*key\b', caseSensitive: false).hasMatch(line)) {
        saveQuestion();
        saveSolution();
        phase = _Phase.answers;
        result.answerKeySections++;
        continue;
      }
      if (RegExp(r'^detailed\s*explanations?\b', caseSensitive: false)
          .hasMatch(line)) {
        saveQuestion();
        saveSolution();
        phase = _Phase.explanations;
        result.explanationSections++;
        continue;
      }
      final solution = _solutionHeader.firstMatch(line);
      if (phase == _Phase.explanations && solution != null) {
        saveSolution();
        currentSolutionNumber = int.parse(solution.group(1)!);
        currentSolutionBlockId = blockId;
        currentSolution = StringBuffer(solution.group(2) ?? '');
        continue;
      }
      final header = _questionHeader.firstMatch(line) ??
          (phase != _Phase.answers && phase != _Phase.explanations
              ? _numberedQuestion.firstMatch(line)
              : null);
      if (header != null) {
        final startsNewBlock =
            phase == _Phase.answers || phase == _Phase.explanations;
        saveQuestion();
        saveSolution();
        if (startsNewBlock) {
          blockId++;
        }
        phase = _Phase.questions;
        currentQuestion = _QuestionBuffer(
            blockId: blockId,
            number: int.parse(header.group(1)!),
            chapter: chapter,
            firstText: header.group(2) ?? '');
        continue;
      }
      if (phase == _Phase.answers) {
        // Reading-order extraction may compress `1 d 2 c` into `1d2c`.
        // Map every number/option pair rather than only the first table cell.
        for (final answer
            in RegExp(r'(\d{1,6})\s*([a-e])', caseSensitive: false)
                .allMatches(line)) {
          result.answers[_questionKey(blockId, int.parse(answer.group(1)!))] =
              answer.group(2)!.toUpperCase();
        }
        continue;
      }
      if (phase == _Phase.explanations) {
        if (_looksLikeChapter(line)) chapter = _cleanChapter(line);
        currentSolution?.write(' $line');
        continue;
      }
      if (currentQuestion == null) {
        if (_looksLikeChapter(line)) chapter = _cleanChapter(line);
        continue;
      }
      final option = _option.firstMatch(line);
      if (option != null) {
        currentQuestion!.options.add(ImportOptionDraft(
            key: option.group(1)!.toUpperCase(),
            text: option.group(2)!.trim()));
        currentQuestion!.inOptions = true;
      } else if (currentQuestion!.inOptions &&
          currentQuestion!.options.isNotEmpty) {
        final previous = currentQuestion!.options.removeLast();
        currentQuestion!.options.add(ImportOptionDraft(
            key: previous.key, text: '${previous.text} $line'.trim()));
      } else {
        currentQuestion!.stem.write(' $line');
      }
    }
    saveQuestion();
    saveSolution();
    return result;
  }

  String _questionKey(int blockId, int questionNumber) =>
      '$blockId:$questionNumber';

  /// Repairs compact reading-order text such as `Question1:` and `AnswerKey`.
  /// This is used only if a PDF backend has collapsed visual line boundaries.
  String _restoreStructuralTokens(String text) {
    var value = text;
    value = value.replaceAllMapped(
      RegExp(r'solution\s*to\s*question\s*(\d{1,6})\s*:', caseSensitive: false),
      (match) => '\n@@solution@@${match.group(1)}:\n',
    );
    value = value.replaceAllMapped(
      RegExp(r'question\s*(\d{1,6})\s*:', caseSensitive: false),
      (match) => '\nQuestion ${match.group(1)}:\n',
    );
    // Fallback reading-order extraction can collapse `a)b)c)d)` into one run.
    value = value.replaceAllMapped(
      RegExp(r'([a-e])\)', caseSensitive: false),
      (match) => '\n${match.group(1)}) ',
    );
    value = value.replaceAll(
        RegExp(r'answer\s*key', caseSensitive: false), '\nAnswer Key\n');
    // Restrict this repair to the title-case section heading so ordinary
    // explanation prose is never split into a fake section.
    value = value.replaceAll(
        RegExp(r'Detailed\s*Explanations?'), '\nDetailed Explanations\n');
    value = value.replaceAllMapped(
      RegExp(r'@@solution@@(\d{1,6}):', caseSensitive: false),
      (match) => 'Solution to Question ${match.group(1)}:',
    );
    return value;
  }

  List<String> _normalise(String text) => _restoreStructuralTokens(text)
      .replaceAll(RegExp('[\u200B-\u200D\uFEFF]'), '')
      .replaceAll('\r', '')
      .split('\n')
      .map((line) =>
          line.replaceAll('\t', ' ').replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((line) =>
          line.isNotEmpty &&
          !RegExp(r'^sold by @', caseSensitive: false).hasMatch(line) &&
          !RegExp(r'^\d{1,4}$').hasMatch(line))
      .toList(growable: false);
  bool _looksLikeChapter(String line) =>
      line.length >= 3 &&
      line.length <= 140 &&
      !line.contains('?') &&
      RegExp(r'[A-Za-z]').hasMatch(line) &&
      !RegExp(r'^(question|solution|answer|detailed)', caseSensitive: false)
          .hasMatch(line) &&
      !RegExp(r'^[a-z]\)', caseSensitive: false).hasMatch(line);
  String _cleanChapter(String value) =>
      value.replaceFirst(RegExp(r'^\d+\s+'), '').trim();
}

enum _Phase { preamble, questions, answers, explanations }

class ParseOutput {
  const ParseOutput({required this.drafts, required this.diagnostics});
  final List<QuestionImportDraft> drafts;
  final List<String> diagnostics;
}

class _ParsedDocument {
  final List<_QuestionBuffer> questions = [];
  final Map<String, String> answers = {};
  final Map<String, String> explanations = {};
  int answerKeySections = 0;
  int explanationSections = 0;
}

class _QuestionBuffer {
  _QuestionBuffer(
      {required this.blockId,
      required this.number,
      required this.chapter,
      required String firstText})
      : stem = StringBuffer(firstText);
  final int blockId;
  final int number;
  final String chapter;
  final StringBuffer stem;
  final List<ImportOptionDraft> options = [];
  bool inOptions = false;
}
