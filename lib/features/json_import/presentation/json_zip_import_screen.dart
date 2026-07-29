import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../subjects/presentation/catalog_screens.dart';
import '../data/json_zip_import_repository.dart';
import '../domain/json_zip_models.dart';

class JsonZipImportScreen extends ConsumerStatefulWidget {
  const JsonZipImportScreen({super.key});
  @override
  ConsumerState<JsonZipImportScreen> createState() =>
      _JsonZipImportScreenState();
}

class _JsonZipImportScreenState extends ConsumerState<JsonZipImportScreen> {
  JsonZipPackage? package;
  bool loading = false;
  Future<void> choose() async {
    setState(() => loading = true);
    try {
      final file = await ref.read(jsonZipReaderProvider).pickZip();
      if (file == null) return;
      final parsed = await ref.read(jsonZipReaderProvider).read(file);
      if (!mounted) return;
      setState(() => package = parsed);
    } catch (error, stack) {
      debugPrint('JSON ZIP read failed: $error\n$stack');
      _message('ZIP validation failed: $error');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> import() async {
    final source = package;
    if (source == null) return;
    setState(() => loading = true);
    try {
      final result =
          await ref.read(jsonZipImportRepositoryProvider).importPackage(source);
      if (!mounted) return;
      ref.invalidate(subjectsProvider);
      _message(
          '${result.imported} questions and ${result.copiedImages} images imported. ${result.skippedDuplicates} duplicates skipped.');
      context.go('/subjects');
    } on JsonZipImportException catch (error) {
      _message(error.message);
    } catch (error, stack) {
      debugPrint('JSON ZIP import failed: $error\n$stack');
      _message('Database import failed: $error');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _message(String value) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(value)));
  @override
  Widget build(BuildContext context) {
    final source = package;
    return Scaffold(
        appBar: AppBar(title: const Text('JSON ZIP importer')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(20), children: [
                Text('Import structured QBank ZIP',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text(
                    'Imports subjects, chapters, JSONL questions, answers, explanations, images, and tables without PDF extraction.'),
                const SizedBox(height: 20),
                if (source == null)
                  FilledButton.icon(
                      onPressed: choose,
                      icon: const Icon(Icons.folder_zip_rounded),
                      label: const Text('Select JSON ZIP'))
                else ...[
                  _ReportCard(
                      report: source.report,
                      subject: source.subject,
                      chapters: source.chapters.length),
                  const SizedBox(height: 14),
                  if (source.report.warnings.isNotEmpty)
                    ExpansionTile(
                        title: const Text('Validation warnings'),
                        children: [
                          for (final warning in source.report.warnings)
                            ListTile(title: Text(warning))
                        ]),
                  FilledButton.icon(
                      onPressed: source.report.validQuestions ==
                              source.report.questionsFound
                          ? import
                          : null,
                      icon: const Icon(Icons.save_rounded),
                      label: Text(
                          'Import ${source.report.validQuestions} valid questions')),
                  TextButton(
                      onPressed: () => setState(() => package = null),
                      child: const Text('Choose another ZIP'))
                ]
              ]));
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard(
      {required this.report, required this.subject, required this.chapters});
  final JsonZipImportReport report;
  final String subject;
  final int chapters;
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Pre-import validation',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text('Subject: $subject · Chapters: $chapters'),
            Text(
                'Questions: ${report.questionsFound} found · ${report.validQuestions} valid'),
            Text(
                'Images: ${report.imagesFound} found · ${report.unclaimedImages} unclaimed')
          ])));
}
