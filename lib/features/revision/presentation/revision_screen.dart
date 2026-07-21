import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../questions/presentation/question_session_controller.dart';
import '../../questions/presentation/question_session_screen.dart';
import '../domain/revision_item.dart';

final dueRevisionProvider = FutureProvider.autoDispose<List<RevisionQuestion>>(
    (ref) => ref.watch(revisionRepositoryProvider).dueQuestions());

class RevisionScreen extends ConsumerWidget {
  const RevisionScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(dueRevisionProvider)
      .when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) =>
            const Center(child: Text('Revision queue could not be loaded.')),
        data: (items) => _RevisionBody(
            items: items,
            onRefresh: () => ref.invalidate(dueRevisionProvider),
            onReview: (id) async {
              await ref.read(revisionRepositoryProvider).markReviewed(id);
              ref.invalidate(dueRevisionProvider);
            }),
      );
}

class _RevisionBody extends StatelessWidget {
  const _RevisionBody(
      {required this.items, required this.onRefresh, required this.onReview});
  final List<RevisionQuestion> items;
  final VoidCallback onRefresh;
  final Future<void> Function(String) onReview;
  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
        Text('Revision',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('A smart queue from wrong answers, flags, and bookmarks.'),
        const SizedBox(height: 24),
        Card(
            child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('DUE TODAY',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, letterSpacing: 1)),
                      const SizedBox(height: 10),
                      Text('${items.length} questions',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(items.isEmpty
                          ? 'You are all caught up. New mistakes and bookmarks will appear here automatically.'
                          : 'Review in a focused practice session; explanations are shown immediately.'),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                          onPressed: items.isEmpty
                              ? null
                              : () => Navigator.of(context)
                                  .push(MaterialPageRoute<void>(
                                      builder: (_) => QuestionSessionScreen(
                                          topicId: 'revision',
                                          questionIds: items
                                              .map((item) => item.questionId)
                                              .toList(),
                                          mode: SessionMode.practice)))
                                  .then((_) => onRefresh()),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Start revision'))
                    ]))),
        const SizedBox(height: 26),
        Text('Queue preview',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (items.isEmpty)
          const _EmptyQueue()
        else
          ...items
              .take(20)
              .map((item) => _RevisionRow(item: item, onReview: onReview))
      ]);
}

class _RevisionRow extends StatelessWidget {
  const _RevisionRow({required this.item, required this.onReview});
  final RevisionQuestion item;
  final Future<void> Function(String) onReview;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
          leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: const Icon(Icons.restart_alt_rounded)),
          title: Text(item.stem,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${item.topicName} · ${item.source}'),
          trailing: IconButton(
              icon: const Icon(Icons.check_rounded),
              tooltip: 'Mark reviewed',
              onPressed: () => onReview(item.id))));
}

class _EmptyQueue extends StatelessWidget {
  const _EmptyQueue();
  @override
  Widget build(BuildContext context) => const Card(
      child: Padding(
          padding: EdgeInsets.all(18),
          child: Text(
              'Nothing is due yet. Bookmark, flag, or answer imported questions incorrectly to create revision items.')));
}
