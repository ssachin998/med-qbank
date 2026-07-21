import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../domain/analytics_models.dart';

final analyticsProvider = FutureProvider.autoDispose<StudyAnalytics>(
    (ref) => ref.watch(analyticsRepositoryProvider).load());

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(analyticsProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) =>
                const Center(child: Text('Analytics could not be loaded.')),
            data: (data) => _AnalyticsBody(data: data),
          );
}

class _AnalyticsBody extends StatelessWidget {
  const _AnalyticsBody({required this.data});
  final StudyAnalytics data;
  @override
  Widget build(BuildContext context) {
    final weak = data.subjects.isEmpty ? null : data.subjects.first;
    final strong = data.subjects.isEmpty
        ? null
        : data.subjects.reduce((a, b) => a.accuracy > b.accuracy ? a : b);
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text('Analytics',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Private insights calculated entirely on this device.'),
          const SizedBox(height: 24),
          GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 1.45,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _Metric(
                    'Overall accuracy',
                    '${data.accuracy.toStringAsFixed(0)}%',
                    Icons.track_changes_rounded),
                _Metric('Questions solved', '${data.solved}',
                    Icons.task_alt_rounded),
                _Metric('Study time', _time(data.totalSeconds),
                    Icons.timer_outlined),
                _Metric(
                    'Average score',
                    '${data.averageScore.toStringAsFixed(0)}%',
                    Icons.insights_rounded)
              ]),
          const SizedBox(height: 26),
          Text('Last 28 days',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                      height: 150, child: _Heatmap(days: data.dailyActivity)))),
          const SizedBox(height: 26),
          Text('Subject accuracy',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          if (data.subjects.isEmpty)
            const _EmptyAnalytics()
          else
            ...data.subjects.map((subject) => _SubjectRow(subject: subject)),
          const SizedBox(height: 18),
          if (strong != null)
            _Insight(
                'Strongest subject',
                strong.name,
                '${strong.accuracy.toStringAsFixed(0)}% accuracy',
                const Color(0xFF27865B)),
          if (weak != null) ...[
            const SizedBox(height: 10),
            _Insight(
                'Needs revision',
                weak.name,
                '${weak.accuracy.toStringAsFixed(0)}% accuracy',
                const Color(0xFFC65345))
          ]
        ]);
  }

  String _time(int seconds) => '${seconds ~/ 3600}h ${(seconds % 3600) ~/ 60}m';
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.icon);
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
            const Spacer(),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            Text(label, style: Theme.of(context).textTheme.bodySmall)
          ])));
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days});
  final List<DailyActivity> days;
  @override
  Widget build(BuildContext context) {
    final max = days.fold(
        1, (max, item) => item.questions > max ? item.questions : max);
    return GridView.count(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        physics: const NeverScrollableScrollPhysics(),
        children: days.map((day) {
          final strength = day.questions / max;
          return Tooltip(
              message:
                  '${day.day.day}/${day.day.month}: ${day.questions} questions',
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withOpacity(
                          day.questions == 0 ? .08 : .18 + .72 * strength),
                      borderRadius: BorderRadius.circular(4))));
        }).toList());
  }
}

class _SubjectRow extends StatelessWidget {
  const _SubjectRow({required this.subject});
  final AccuracyBreakdown subject;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            Row(children: [
              Expanded(
                  child: Text(subject.name,
                      style: const TextStyle(fontWeight: FontWeight.w700))),
              Text('${subject.accuracy.toStringAsFixed(0)}%')
            ]),
            const SizedBox(height: 9),
            LinearProgressIndicator(
                value: subject.accuracy / 100,
                borderRadius: BorderRadius.circular(9)),
            const SizedBox(height: 5),
            Align(
                alignment: Alignment.centerLeft,
                child: Text('${subject.attempted} attempted',
                    style: Theme.of(context).textTheme.bodySmall))
          ])));
}

class _Insight extends StatelessWidget {
  const _Insight(this.label, this.title, this.detail, this.color);
  final String label, title, detail;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(
      child: ListTile(
          leading: CircleAvatar(
              backgroundColor: color.withOpacity(.12),
              child: Icon(Icons.insights_rounded, color: color)),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('$label · $detail')));
}

class _EmptyAnalytics extends StatelessWidget {
  const _EmptyAnalytics();
  @override
  Widget build(BuildContext context) => const Card(
      child: Padding(
          padding: EdgeInsets.all(18),
          child: Text(
              'Complete imported questions to see accuracy, time, heatmap, and strengths here.')));
}
