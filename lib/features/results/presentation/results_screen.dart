import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../questions/presentation/question_session_controller.dart';

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({required this.result, super.key});
  final SessionResult result;

  @override
  Widget build(BuildContext context) {
    final responses = result.responses;
    final correct =
        responses.values.where((item) => item.isCorrect == true).length;
    final incorrect =
        responses.values.where((item) => item.isCorrect == false).length;
    final skipped = result.questions.length - correct - incorrect;
    final attempted = correct + incorrect;
    final accuracy = attempted == 0 ? 0 : correct * 100 / attempted;
    final score = correct - (incorrect * result.negativeMarking);
    final averageSeconds = result.questions.isEmpty
        ? 0
        : result.totalSeconds ~/ result.questions.length;
    return Scaffold(
      appBar: AppBar(
          leading: IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => context.go('/home')),
          title: const Text('Results')),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
                child: Container(
                    width: 128,
                    height: 128,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).colorScheme.primaryContainer),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(score.toStringAsFixed(score % 1 == 0 ? 0 : 2),
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w900)),
                      const Text('score')
                    ]))),
            const SizedBox(height: 16),
            Center(
                child: Text('${accuracy.toStringAsFixed(0)}% accuracy',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800))),
            const SizedBox(height: 6),
            Center(
                child: Text(result.mode == SessionMode.test
                    ? 'Test complete'
                    : 'Practice session complete')),
            const SizedBox(height: 26),
            GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 1.85,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _Metric('Correct', '$correct', const Color(0xFF27865B)),
                  _Metric('Incorrect', '$incorrect', const Color(0xFFC65345)),
                  _Metric('Skipped', '$skipped', const Color(0xFF7A7E83)),
                  _Metric('Avg. time', '${averageSeconds}s',
                      Theme.of(context).colorScheme.primary),
                ]),
            const SizedBox(height: 26),
            Card(
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Session summary',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 12),
                          _SummaryRow(
                              'Questions', '${result.questions.length}'),
                          _SummaryRow('Attempted', '$attempted'),
                          if (result.mode == SessionMode.test &&
                              result.negativeMarking > 0)
                            _SummaryRow('Negative marking',
                                '-${result.negativeMarking} / incorrect'),
                          _SummaryRow(
                              'Time spent', _formatTime(result.totalSeconds))
                        ]))),
            const SizedBox(height: 24),
            FilledButton.icon(
                onPressed: () => context.go('/revision'),
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Retry wrong questions')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
                onPressed: () => context.go('/subjects'),
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('Back to subjects')),
          ]),
    );
  }

  String _formatTime(int seconds) => '${seconds ~/ 60}m ${seconds % 60}s';
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.color);
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 20, color: color)),
            const Spacer(),
            Text(label, style: Theme.of(context).textTheme.bodySmall)
          ])));
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Text(label),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700))
      ]));
}
