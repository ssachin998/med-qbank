import 'package:flutter_test/flutter_test.dart';
import 'package:med_qbank/features/importer/data/question_text_parser.dart';

void main() {
  group('QuestionTextParser', () {
    test('extracts a complete question, answer key, and explanation', () {
      const source = '''MODULE: Microbiology
TOPIC: Bacteria
1. Which item is a test question?
A. First option
B. Second option
C. Third option
D. Fourth option
Answer: B
Explanation: This is locally supplied explanatory text.
Reference: My notes
''';
      final drafts = QuestionTextParser().parse(source, includeTheory: false);
      expect(drafts, hasLength(1));
      expect(drafts.single.moduleName, 'Microbiology');
      expect(drafts.single.topicName, 'Bacteria');
      expect(drafts.single.correctKey, 'B');
      expect(drafts.single.options, hasLength(4));
      expect(drafts.single.isValid, isTrue);
    });

    test('keeps incomplete drafts only when theory review is enabled', () {
      const source = '1. A statement without options';
      expect(QuestionTextParser().parse(source, includeTheory: false), isEmpty);
      expect(QuestionTextParser().parse(source, includeTheory: true),
          hasLength(1));
    });
  });
}
