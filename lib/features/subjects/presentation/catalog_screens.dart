import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/models/catalog.dart';
import '../../../shared/widgets/ui_components.dart';

class SubjectsScreen extends StatelessWidget {
  const SubjectsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(20), children: [
        Text('Subjects',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        for (final subject in sampleSubjects) _SubjectCard(subject: subject)
      ]);
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject});
  final SubjectSummary subject;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
          onTap: () => context.go('/subjects/${subject.id}'),
          leading: CircleAvatar(
              backgroundColor: subject.color.withOpacity(.15),
              foregroundColor: subject.color,
              child: const Icon(Icons.menu_book_rounded)),
          title: Text(subject.name,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ProgressLine(
                  value: subject.completion / 100, color: subject.color)),
          trailing: Text('${subject.completion}%')));
}

class ModulesScreen extends StatelessWidget {
  const ModulesScreen({required this.subjectId, super.key});
  final String subjectId;
  @override
  Widget build(BuildContext context) {
    final subject = sampleSubjects.firstWhere((item) => item.id == subjectId,
        orElse: () => sampleSubjects.first);
    final modules = subject.id == 'microbiology'
        ? microbiologyModules
        : const <CatalogItem>[];
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(subject.name,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      if (modules.isEmpty)
        const _EmptyCatalog(
            message: 'No modules have been imported for this subject yet.')
      else
        for (final module in modules)
          _ModuleCard(
              item: module,
              onTap: () => context.go(
                  '/subjects/$subjectId/modules/${module.name == 'Blood & lymphoreticular' ? 'blood' : 'coming-soon'}'))
    ]);
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.item, required this.onTap});
  final CatalogItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final value = item.questions == 0 ? 0.0 : item.completed / item.questions;
    return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
            onTap: onTap,
            title: Text(item.name,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ProgressLine(
                    value: value,
                    color: Theme.of(context).colorScheme.primary)),
            trailing: Text('${item.questions}')));
  }
}

class TopicsScreen extends StatelessWidget {
  const TopicsScreen({required this.moduleId, super.key});
  final String moduleId;
  @override
  Widget build(BuildContext context) {
    final topics = moduleId == 'blood' ? bloodTopics : const <CatalogItem>[];
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(moduleId == 'blood' ? 'Blood & lymphoreticular' : 'Module',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      if (topics.isEmpty)
        const _EmptyCatalog(
            message: 'Topics will appear here after PDF import.')
      else
        for (final topic in topics) _TopicCard(item: topic)
    ]);
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.item});
  final CatalogItem item;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
                '${item.questions} questions · ${item.minutes} min · ${item.accuracy}% accuracy'),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: FilledButton(
                      onPressed: () => context.push('/session/practice/blood'),
                      child: const Text('Practice'))),
              const SizedBox(width: 8),
              Expanded(
                  child: OutlinedButton(
                      onPressed: () => context.push('/session/test/blood'),
                      child: const Text('Test')))
            ])
          ])));
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.only(top: 60),
          child: Text(message, textAlign: TextAlign.center)));
}
