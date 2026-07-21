import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../domain/question.dart';
import 'question_session_controller.dart';

class QuestionSessionScreen extends ConsumerWidget {
  const QuestionSessionScreen({required this.topicId, required this.mode, this.questionIds, super.key});
  final String topicId;
  final SessionMode mode;
  final List<String>? questionIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = QuestionSessionConfig(topicId: topicId, mode: mode, questionIds: questionIds);
    final state = ref.watch(questionSessionProvider(config));
    final controller = ref.read(questionSessionProvider(config).notifier);
    if (state.isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (state.error != null) return Scaffold(body: Center(child: Text(state.error!)));
    if (state.questions.isEmpty) return _NoQuestions(mode: mode, onBack: context.pop);
    final question = state.current!;
    final selected = state.responses[question.id]?.selectedOptionId;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: context.pop),
        title: Text(mode == SessionMode.practice ? 'Practice' : 'Test'),
        actions: [
          if (mode == SessionMode.test) IconButton(onPressed: () => _showPalette(context, state, controller), icon: const Icon(Icons.grid_view_rounded), tooltip: 'Question palette'),
          IconButton(onPressed: () async { await ref.read(bookmarkRepositoryProvider).toggleFavorite(question.id); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bookmark updated in Favorites.'))); }, icon: const Icon(Icons.bookmark_add_outlined), tooltip: 'Add or remove Favorite'),
          IconButton(onPressed: () async { await ref.read(bookmarkRepositoryProvider).toggleFlag(question.id); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Question flag updated.'))); }, icon: const Icon(Icons.flag_outlined), tooltip: 'Flag for review'),
        ],
      ),
      body: SafeArea(child: Column(children: [
        _SessionHeader(state: state, mode: mode),
        Expanded(child: GestureDetector(
          onHorizontalDragEnd: (details) { if (details.primaryVelocity == null) return; if (details.primaryVelocity! < -250) controller.next(); if (details.primaryVelocity! > 250) controller.previous(); },
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
            Text(question.stem, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, height: 1.35)),
            const SizedBox(height: 24),
            ...question.options.map((option) => _OptionTile(option: option, selectedOptionId: selected, reveal: mode == SessionMode.practice && state.submittedCurrent, onTap: () => controller.choose(option.id))),
            if (mode == SessionMode.practice && state.submittedCurrent) _Explanation(question: question, selectedOptionId: selected),
          ]),
        )),
        _SessionActions(state: state, mode: mode, controller: controller, onFinish: () async { final result = await controller.finish(); if (context.mounted) context.go('/results', extra: result); }),
      ])),
    );
  }

  void _showPalette(BuildContext context, QuestionSessionState state, QuestionSessionController controller) {
    showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (sheetContext) => Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Question palette', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)), const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, children: List.generate(state.questions.length, (index) { final answered = state.responses.containsKey(state.questions[index].id); return InkWell(onTap: () { controller.moveTo(index); Navigator.pop(sheetContext); }, borderRadius: BorderRadius.circular(10), child: Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(color: index == state.index ? Theme.of(context).colorScheme.primary : answered ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)), child: Text('${index + 1}', style: TextStyle(color: index == state.index ? Theme.of(context).colorScheme.onPrimary : null, fontWeight: FontWeight.w700)))); }),
    ])));
  }
}

class _SessionHeader extends StatelessWidget { const _SessionHeader({required this.state, required this.mode}); final QuestionSessionState state; final SessionMode mode;
 @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 8), child: Column(children: [Row(children: [Text('Question ${state.index + 1} of ${state.questions.length}', style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(), Icon(Icons.timer_outlined, size: 18, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 4), Text(_formatTime(state.elapsedSeconds), style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]))]), const SizedBox(height: 10), LinearProgressIndicator(value: (state.index + 1) / state.questions.length, borderRadius: BorderRadius.circular(10))]));
 String _formatTime(int seconds) => '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}'; }

class _OptionTile extends StatelessWidget { const _OptionTile({required this.option, required this.selectedOptionId, required this.reveal, required this.onTap}); final QuestionOption option; final String? selectedOptionId; final bool reveal; final VoidCallback onTap;
 @override Widget build(BuildContext context) { final selected = option.id == selectedOptionId; final correct = reveal && option.isCorrect; final incorrect = reveal && selected && !option.isCorrect; final color = correct ? const Color(0xFF27865B) : incorrect ? const Color(0xFFC65345) : selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outline; return Padding(padding: const EdgeInsets.only(bottom: 12), child: InkWell(onTap: reveal ? null : onTap, borderRadius: BorderRadius.circular(16), child: Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(border: Border.all(color: color, width: selected || correct ? 2 : 1), borderRadius: BorderRadius.circular(16), color: (correct || incorrect) ? color.withOpacity(.09) : null), child: Row(children: [CircleAvatar(radius: 14, backgroundColor: color.withOpacity(selected || correct || incorrect ? 1 : .12), foregroundColor: selected || correct || incorrect ? Colors.white : color, child: Text(option.key, style: const TextStyle(fontWeight: FontWeight.w800))), const SizedBox(width: 12), Expanded(child: Text(option.text, style: const TextStyle(height: 1.25)))])))); }
}

class _Explanation extends StatelessWidget { const _Explanation({required this.question, required this.selectedOptionId}); final QuestionDetail question; final String? selectedOptionId;
 @override Widget build(BuildContext context) { final correct = question.correctOption; final passed = selectedOptionId == correct?.id; return Card(color: (passed ? const Color(0xFF27865B) : const Color(0xFFC65345)).withOpacity(.1), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(passed ? 'Correct' : 'Review this one', style: TextStyle(fontWeight: FontWeight.w800, color: passed ? const Color(0xFF27865B) : const Color(0xFFC65345))), const SizedBox(height: 8), Text('Correct answer: ${correct?.key ?? '—'}'), if (question.explanation?.trim().isNotEmpty ?? false) ...[const SizedBox(height: 12), Text(question.explanation!)], if (question.reference?.trim().isNotEmpty ?? false) ...[const SizedBox(height: 12), Text(question.reference!, style: Theme.of(context).textTheme.bodySmall)] ]))); }
}

class _SessionActions extends StatelessWidget { const _SessionActions({required this.state, required this.mode, required this.controller, required this.onFinish}); final QuestionSessionState state; final SessionMode mode; final QuestionSessionController controller; final Future<void> Function() onFinish;
 @override Widget build(BuildContext context) { final last = state.index == state.questions.length - 1; return Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 16), child: Row(children: [IconButton(onPressed: state.index == 0 ? null : controller.previous, icon: const Icon(Icons.arrow_back_rounded)), const SizedBox(width: 8), Expanded(child: FilledButton(onPressed: state.isFinishing ? null : () async { if (mode == SessionMode.practice && !state.submittedCurrent) { await controller.submitCurrent(); return; } if (last) { await onFinish(); } else { if (mode == SessionMode.test) await controller.submitCurrent(); controller.next(); } }, child: Text(mode == SessionMode.practice && !state.submittedCurrent ? 'Submit answer' : last ? 'Finish ${mode == SessionMode.test ? 'test' : 'practice'}' : 'Next question'))), if (mode == SessionMode.test) ...[const SizedBox(width: 8), IconButton(onPressed: state.isFinishing ? null : () async => onFinish(), icon: const Icon(Icons.check_circle_outline_rounded), tooltip: 'Submit test')]])); }
}

class _NoQuestions extends StatelessWidget { const _NoQuestions({required this.mode, required this.onBack}); final SessionMode mode; final VoidCallback onBack;
 @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.quiz_outlined, size: 56, color: Theme.of(context).colorScheme.primary), const SizedBox(height: 16), Text('No questions available yet', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)), const SizedBox(height: 8), const Text('Import your own PDF content in the Admin importer to begin studying this topic.', textAlign: TextAlign.center), const SizedBox(height: 20), FilledButton(onPressed: onBack, child: const Text('Back to topics'))])))); }
}
