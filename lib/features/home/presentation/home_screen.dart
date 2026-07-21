import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/models/catalog.dart';
import '../../../shared/widgets/ui_components.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 32), children: [
        Row(children: [
          Expanded(
              child: Text('Good evening, Doctor',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800))),
          IconButton(
              onPressed: () => context.push('/search'),
              icon: const Icon(Icons.search_rounded),
              tooltip: 'Search'),
          IconButton(
              onPressed: () => context.push('/bookmarks'),
              icon: const Icon(Icons.bookmark_outline_rounded),
              tooltip: 'Bookmarks')
        ]),
        const SizedBox(height: 4),
        Text('Build consistency, one question at a time.',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 24),
        _ContinueCard(onTap: () => context.push('/session/practice/blood')),
        const SizedBox(height: 26),
        const SectionTitle('Today at a glance'),
        GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 1.45,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: const [
              MetricCard(
                  label: 'Questions solved',
                  value: '24',
                  icon: Icons.task_alt_rounded),
              MetricCard(
                  label: 'Accuracy',
                  value: '78%',
                  icon: Icons.track_changes_rounded,
                  tint: Color(0xFF358A77)),
              MetricCard(
                  label: 'Study time',
                  value: '42 min',
                  icon: Icons.timer_outlined,
                  tint: Color(0xFFC87920)),
              MetricCard(
                  label: 'Current streak',
                  value: '6 days',
                  icon: Icons.local_fire_department_outlined,
                  tint: Color(0xFFC65345)),
            ]),
        const SizedBox(height: 26),
        SectionTitle('Today’s revision',
            action: TextButton(
                onPressed: () => context.go('/revision'),
                child: const Text('View all'))),
        Card(
            child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: const Icon(Icons.restart_alt_rounded)),
                title: const Text('18 questions due today',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Text('9 wrong answers · 6 bookmarks · 3 flagged')),
                trailing: FilledButton(
                    onPressed: () => context.go('/revision'),
                    child: const Text('Start')))),
        const SizedBox(height: 26),
        SectionTitle('Subject progress',
            action: TextButton(
                onPressed: () => context.go('/subjects'),
                child: const Text('All subjects'))),
        ...sampleSubjects.take(3).map((subject) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SubjectProgress(subject: subject))),
      ]);
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
      color: Theme.of(context).colorScheme.primary,
      child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CONTINUE LEARNING',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimary
                                .withOpacity(.72),
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            letterSpacing: 1)),
                    const SizedBox(height: 9),
                    Text('Microbiology · Blood',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimary,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text('Staphylococcus  •  18 questions remaining',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimary
                                .withOpacity(.8))),
                    const SizedBox(height: 18),
                    Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                                backgroundColor:
                                    Theme.of(context).colorScheme.onPrimary,
                                foregroundColor:
                                    Theme.of(context).colorScheme.primary),
                            onPressed: onTap,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Resume'))),
                  ]))));
}

class _SubjectProgress extends StatelessWidget {
  const _SubjectProgress({required this.subject});
  final SubjectSummary subject;
  @override
  Widget build(BuildContext context) => Card(
      child: InkWell(
          onTap: () => context.go('/subjects/${subject.id}'),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(children: [
                  CircleAvatar(
                      backgroundColor: subject.color.withOpacity(.15),
                      foregroundColor: subject.color,
                      child: const Icon(Icons.menu_book_rounded)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(subject.name,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text('${subject.completion}%')
                ]),
                const SizedBox(height: 14),
                ProgressLine(
                    value: subject.completion / 100, color: subject.color),
                const SizedBox(height: 9),
                Row(children: [
                  Text(
                      '${subject.completed}/${subject.questionCount} completed',
                      style: Theme.of(context).textTheme.bodySmall),
                  const Spacer(),
                  Text('${subject.accuracy}% accuracy',
                      style: Theme.of(context).textTheme.bodySmall)
                ])
              ]))));
}
