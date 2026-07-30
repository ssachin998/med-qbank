import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../domain/question.dart';
import 'question_session_controller.dart';

class QuestionSessionScreen extends ConsumerWidget {
  const QuestionSessionScreen(
      {required this.topicId, required this.mode, this.questionIds, super.key});
  final String topicId;
  final SessionMode mode;
  final List<String>? questionIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = QuestionSessionConfig(
        topicId: topicId, mode: mode, questionIds: questionIds);
    final state = ref.watch(questionSessionProvider(config));
    final controller = ref.read(questionSessionProvider(config).notifier);
    if (state.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (state.error != null) {
      return Scaffold(body: Center(child: Text(state.error!)));
    }
    if (state.questions.isEmpty) return _NoQuestions(onBack: context.pop);
    final question = state.current!;
    final selected = state.responses[question.id]?.selectedOptionId;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: context.pop, icon: const Icon(Icons.close_rounded)),
        title: Text(mode == SessionMode.practice ? 'Practice' : 'Test'),
        actions: [
          if (mode == SessionMode.test)
            IconButton(
                onPressed: () => _palette(context, state, controller),
                icon: const Icon(Icons.grid_view_rounded)),
          IconButton(
              onPressed: () async {
                await ref
                    .read(bookmarkRepositoryProvider)
                    .toggleFavorite(question.id);
              },
              icon: const Icon(Icons.bookmark_add_outlined)),
          IconButton(
              onPressed: () async {
                await ref
                    .read(bookmarkRepositoryProvider)
                    .toggleFlag(question.id);
              },
              icon: const Icon(Icons.flag_outlined)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(children: [
                Row(children: [
                  Text(
                      'Question ${state.index + 1} of ${state.questions.length}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text(_time(state.elapsedSeconds))
                ]),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                    value: (state.index + 1) / state.questions.length),
              ])),
          Expanded(
              child: GestureDetector(
            onHorizontalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) < -250) controller.next();
              if ((details.primaryVelocity ?? 0) > 250) controller.previous();
            },
            child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                children: [
                  Text(question.stem,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700, height: 1.35)),
                  if (question.imagePath?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 16),
                    _LocalImage(
                        path: question.imagePath!,
                        semanticLabel: 'Question image'),
                  ],
                  const SizedBox(height: 24),
                  for (final option in question.options)
                    _OptionTile(
                        option: option,
                        selectedId: selected,
                        reveal: mode == SessionMode.practice &&
                            state.submittedCurrent,
                        onTap: () => controller.choose(option.id)),
                  if (mode == SessionMode.practice && state.submittedCurrent)
                    _Explanation(question: question, selectedId: selected),
                ]),
          )),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Row(children: [
              IconButton(
                  onPressed: state.index == 0 ? null : controller.previous,
                  icon: const Icon(Icons.arrow_back_rounded)),
              const SizedBox(width: 8),
              Expanded(
                  child: FilledButton(
                      onPressed: state.isFinishing
                          ? null
                          : () async {
                              if (mode == SessionMode.practice &&
                                  !state.submittedCurrent) {
                                await controller.submitCurrent();
                                return;
                              }
                              if (state.index == state.questions.length - 1) {
                                final result = await controller.finish();
                                if (context.mounted) {
                                  context.go('/results', extra: result);
                                }
                                return;
                              }
                              if (mode == SessionMode.test) {
                                await controller.submitCurrent();
                              }
                              controller.next();
                            },
                      child: Text(mode == SessionMode.practice &&
                              !state.submittedCurrent
                          ? 'Submit answer'
                          : state.index == state.questions.length - 1
                              ? 'Finish'
                              : 'Next question'))),
            ]),
          ),
        ]),
      ),
    );
  }

  void _palette(BuildContext context, QuestionSessionState state,
      QuestionSessionController controller) {
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(
                      state.questions.length,
                      (index) => InkWell(
                            onTap: () {
                              controller.moveTo(index);
                              Navigator.pop(sheetContext);
                            },
                            child: CircleAvatar(
                                backgroundColor: index == state.index
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                                child: Text('${index + 1}')),
                          ))),
            ));
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile(
      {required this.option,
      required this.selectedId,
      required this.reveal,
      required this.onTap});
  final QuestionOption option;
  final String? selectedId;
  final bool reveal;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final selected = option.id == selectedId;
    final correct = reveal && option.isCorrect;
    final incorrect = reveal && selected && !option.isCorrect;
    final color = correct
        ? const Color(0xFF27865B)
        : incorrect
            ? const Color(0xFFC65345)
            : selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline;
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
            onTap: reveal ? null : onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                    border: Border.all(color: color),
                    borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  CircleAvatar(
                      radius: 14,
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                      child: Text(option.key)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(option.text),
                        if (option.imagePath?.isNotEmpty ?? false) ...[
                          const SizedBox(height: 10),
                          _LocalImage(
                              path: option.imagePath!,
                              semanticLabel: 'Option ${option.key} image'),
                        ]
                      ]))
                ]))));
  }
}

class _LocalImage extends StatelessWidget {
  const _LocalImage({required this.path, required this.semanticLabel});
  final String path;
  final String semanticLabel;
  @override
  Widget build(BuildContext context) {
    final optionImage = semanticLabel.startsWith('Option');
    return Semantics(
      image: true,
      label: semanticLabel,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: optionImage ? 180 : 300),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: Image.file(File(path),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Center(
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('Image file is unavailable.',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer))))),
      ),
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({required this.question, required this.selectedId});
  final QuestionDetail question;
  final String? selectedId;
  @override
  Widget build(BuildContext context) {
    final correct = question.correctOption;
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(selectedId == correct?.id ? 'Correct' : 'Review this one',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              Text('Correct answer: ${correct?.key ?? '—'}'),
              if (question.explanation?.isNotEmpty ?? false) ...[
                const SizedBox(height: 12),
                _RichExplanation(text: question.explanation!),
              ],
              for (final imagePath in question.solutionImagePaths) ...[
                const SizedBox(height: 12),
                _LocalImage(
                    path: imagePath, semanticLabel: 'Explanation image'),
              ],
              for (final table in question.tables) ...[
                const SizedBox(height: 14),
                _MarkdownTable(markdown: table.markdown),
              ]
            ])));
  }
}

class _RichExplanation extends StatelessWidget {
  const _RichExplanation({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final base =
        Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.55) ??
            const TextStyle(fontSize: 16, height: 1.55);
    final lines = text.replaceAll('\r', '').split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines) ...[
          if (line.trim().isEmpty)
            const SizedBox(height: 12)
          else if (_isBullet(line))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 9, right: 10),
                  child: Icon(Icons.circle,
                      size: 8, color: Theme.of(context).colorScheme.primary),
                ),
                Expanded(
                    child: RichText(
                        text: TextSpan(
                            style: base,
                            children: _spans(_withoutBullet(line), base)))),
              ]),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RichText(
                  text: TextSpan(
                      style: base, children: _spans(line.trim(), base))),
            ),
        ]
      ],
    );
  }

  bool _isBullet(String value) =>
      RegExp(r'^\s*(?:[•●▪◦]|[-*])\s+').hasMatch(value);
  String _withoutBullet(String value) =>
      value.replaceFirst(RegExp(r'^\s*(?:[•●▪◦]|[-*])\s+'), '');

  List<InlineSpan> _spans(String value, TextStyle base) {
    // Supports imported Markdown emphasis and improves medical definition lists
    // such as `Unconscious - ...` without altering the stored source text.
    final label =
        RegExp(r'^([A-Za-z][A-Za-z ]{1,36})\s*[-:]\s+').firstMatch(value);
    final spans = <InlineSpan>[];
    if (label != null) {
      spans.add(TextSpan(
          text: '${label.group(1)!.trim()} ',
          style: base.copyWith(fontWeight: FontWeight.w800)));
      spans.addAll(_markdown(value.substring(label.end), base));
      return spans;
    }
    return _markdown(value, base);
  }

  List<InlineSpan> _markdown(String value, TextStyle base) {
    final spans = <InlineSpan>[];
    final matches = RegExp(r'(\*\*.+?\*\*|__.+?__)').allMatches(value);
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: value.substring(cursor, match.start)));
      }
      final token = match.group(0)!;
      spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: base.copyWith(fontWeight: FontWeight.w800)));
      cursor = match.end;
    }
    if (cursor < value.length) {
      spans.add(TextSpan(text: value.substring(cursor)));
    }
    return spans;
  }
}

class _MarkdownTable extends StatelessWidget {
  const _MarkdownTable({required this.markdown});
  final String markdown;
  @override
  Widget build(BuildContext context) {
    final rows = markdown
        .split('\n')
        .map((line) => line.trim())
        .where((line) =>
            line.isNotEmpty && !RegExp(r'^\|?\s*[:-]+').hasMatch(line))
        .map((line) => line
            .replaceAll(RegExp(r'^\||\|$'), '')
            .split('|')
            .map((cell) => cell.trim())
            .toList())
        .toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    final columns =
        rows.fold(0, (max, row) => row.length > max ? row.length : max);
    for (final row in rows) {
      while (row.length < columns) {
        row.add('');
      }
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Text('Table · swipe sideways to view all columns',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            SizedBox(
              width: constraints.maxWidth,
              child: Scrollbar(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Table(
                    border: TableBorder.all(
                        color: Theme.of(context).colorScheme.outlineVariant),
                    defaultColumnWidth: const IntrinsicColumnWidth(),
                    children: [
                      for (var rowIndex = 0; rowIndex < rows.length; rowIndex++)
                        TableRow(
                          decoration: rowIndex == 0
                              ? BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest)
                              : null,
                          children: [
                            for (final cell in rows[rowIndex])
                              SizedBox(
                                width: 160,
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Text(cell,
                                      softWrap: true,
                                      style: TextStyle(
                                          fontWeight: rowIndex == 0
                                              ? FontWeight.w700
                                              : FontWeight.normal)),
                                ),
                              )
                          ],
                        )
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoQuestions extends StatelessWidget {
  const _NoQuestions({required this.onBack});
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) => Scaffold(
      body: Center(
          child: FilledButton(
              onPressed: onBack, child: const Text('Back to topics'))));
}

String _time(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
