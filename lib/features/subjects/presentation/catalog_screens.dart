import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../domain/catalog_records.dart';

final subjectsProvider = FutureProvider.autoDispose<List<SubjectRecord>>(
  (ref) => ref.watch(catalogRepositoryProvider).subjects(),
);
final modulesProvider =
    FutureProvider.autoDispose.family<List<ModuleRecord>, String>(
  (ref, subjectId) => ref.watch(catalogRepositoryProvider).modules(subjectId),
);
final topicsProvider =
    FutureProvider.autoDispose.family<List<TopicRecord>, String>(
  (ref, moduleId) => ref.watch(catalogRepositoryProvider).topics(moduleId),
);

class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: SafeArea(
          child: ref.watch(subjectsProvider).when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) =>
                    const Center(child: Text('Subjects could not be loaded.')),
                data: (subjects) => ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text('Subjects',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text(
                        'Your imported subjects appear here immediately.'),
                    const SizedBox(height: 16),
                    if (subjects.isEmpty)
                      const _EmptyCatalog(
                          message:
                              'Import a PDF from Profile to create your first subject.')
                    else
                      for (final subject in subjects)
                        _SubjectCard(subject: subject),
                  ],
                ),
              ),
        ),
      );
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject});
  final SubjectRecord subject;
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          onTap: () => context.go('/subjects/${subject.id}'),
          leading: const CircleAvatar(child: Icon(Icons.menu_book_rounded)),
          title: Text(subject.name,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(value: subject.completion)),
          trailing: Text('${(subject.completion * 100).round()}%'),
        ),
      );
}

class ModulesScreen extends ConsumerWidget {
  const ModulesScreen({required this.subjectId, super.key});
  final String subjectId;
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _CatalogList<ModuleRecord>(
        title: 'Modules',
        value: ref.watch(modulesProvider(subjectId)),
        itemBuilder: (module) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            onTap: () =>
                context.go('/subjects/$subjectId/modules/${module.id}'),
            title: Text(module.name,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: LinearProgressIndicator(value: module.completion),
            trailing: Text('${module.questions}'),
          ),
        ),
      );
}

class TopicsScreen extends ConsumerWidget {
  const TopicsScreen({required this.moduleId, super.key});
  final String moduleId;
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _CatalogList<TopicRecord>(
        title: 'Topics',
        value: ref.watch(topicsProvider(moduleId)),
        itemBuilder: (topic) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(topic.name,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                  '${topic.questions} questions · ${topic.accuracy.round()}% accuracy · ${topic.bookmarks} bookmarks'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: FilledButton(
                        onPressed: () =>
                            context.push('/session/practice/${topic.id}'),
                        child: const Text('Practice'))),
                const SizedBox(width: 8),
                Expanded(
                    child: OutlinedButton(
                        onPressed: () =>
                            context.push('/session/test/${topic.id}'),
                        child: const Text('Test'))),
              ]),
            ]),
          ),
        ),
      );
}

class _CatalogList<T> extends StatelessWidget {
  const _CatalogList(
      {required this.title, required this.value, required this.itemBuilder});
  final String title;
  final AsyncValue<List<T>> value;
  final Widget Function(T item) itemBuilder;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: value.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) =>
                const Center(child: Text('Content could not be loaded.')),
            data: (items) => ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(title,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                if (items.isEmpty)
                  const _EmptyCatalog(
                      message: 'No imported content is available here yet.')
                else
                  for (final item in items) itemBuilder(item),
              ],
            ),
          ),
        ),
      );
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Center(child: Text(message, textAlign: TextAlign.center)),
      );
}
