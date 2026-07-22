import 'package:flutter_test/flutter_test.dart';
import 'package:med_qbank/features/importer/data/question_text_parser.dart';

void main() {
  group('QuestionTextParser', () {
    test(
        'links Question X headers, lowercase options, answer key and explanations',
        () {
      const source = '''Psychiatry
Question 1:
What is the first question?
a) First option
b) Second option
c) Third option
d) Fourth option
Question 2:
What is the second question?
a) Alpha
b) Beta
c) Gamma
d) Delta
Answer Key
Question No. Correct Option
1 d
2 b
Detailed Explanations
Solution to Question 1:
The detailed explanation for question one.
Solution to Question 2:
The detailed explanation for question two.
''';
      final result = QuestionTextParser()
          .parseWithDiagnostics(source, includeTheory: false);
      expect(result.drafts, hasLength(2));
      expect(result.drafts[0].ordinal, 1);
      expect(result.drafts[0].moduleName, 'Psychiatry');
      expect(result.drafts[0].stem, 'What is the first question?');
      expect(result.drafts[0].options.map((option) => option.key),
          ['A', 'B', 'C', 'D']);
      expect(result.drafts[0].correctKey, 'D');
      expect(result.drafts[0].explanation,
          contains('detailed explanation for question one'));
      expect(result.drafts[1].correctKey, 'B');
      expect(result.drafts.every((draft) => draft.isValid), isTrue);
      expect(result.diagnostics.join(' '),
          contains('Detected 2 question headers'));
    });

    test('continues questions and options across source-page boundaries', () {
      const source = '''Chapter One
Question 101:
Question text continues
on the next extracted PDF page.
a) First answer
continued option text
b) Second answer
Answer Key
101 a
Detailed Explanations
Solution to Question 101:
Explanation continues
across pages.
''';
      final drafts = QuestionTextParser().parse(source, includeTheory: false);
      expect(drafts, hasLength(1));
      expect(drafts.single.stem,
          contains('continues on the next extracted PDF page'));
      expect(
          drafts.single.options.first.text, contains('continued option text'));
      expect(drafts.single.correctKey, 'A');
      expect(drafts.single.explanation, contains('continues across pages'));
    });

    test('scopes repeated question numbers to their own answer-key block', () {
      const source = '''Chapter One
Question 1: First question
a) Correct in chapter one
b) Incorrect
Answer Key
1 a
Detailed Explanations
Solution to Question 1: First explanation
Chapter Two
Question 1: Second question
a) Incorrect
b) Correct in chapter two
Answer Key
1 b
Detailed Explanations
Solution to Question 1: Second explanation
''';
      final drafts = QuestionTextParser().parse(source, includeTheory: false);
      expect(drafts, hasLength(2));
      expect(drafts[0].correctKey, 'A');
      expect(drafts[0].explanation, contains('First explanation'));
      expect(drafts[1].correctKey, 'B');
      expect(drafts[1].explanation, contains('Second explanation'));
    });

    test('keeps incomplete drafts only for theory/manual review', () {
      const source = 'Question 1: A statement without options';
      expect(QuestionTextParser().parse(source, includeTheory: false), isEmpty);
      expect(QuestionTextParser().parse(source, includeTheory: true),
          hasLength(1));
    });
  });
}
