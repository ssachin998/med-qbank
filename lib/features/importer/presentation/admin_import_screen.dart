import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../subjects/presentation/catalog_screens.dart';
import '../data/import_repository.dart';
import '../data/pdf_extraction_gateway.dart';
import '../domain/import_models.dart';

class AdminImportScreen extends ConsumerStatefulWidget {
  const AdminImportScreen({super.key});
  @override
  ConsumerState<AdminImportScreen> createState() => _AdminImportScreenState();
}

class _AdminImportScreenState extends ConsumerState<AdminImportScreen> {
  bool includeTheory = false;
  bool busy = false;
  String? jobId;
  ImportExtraction? extraction;
  List<QuestionImportDraft> drafts = [];
  final subject = TextEditingController(text: 'Imported Content');
  @override
  void dispose() {
    subject.dispose();
    super.dispose();
  }

  Future<void> selectPdf() async {
    setState(() => busy = true);
    try {
      final result = await ref
          .read(importServiceProvider)
          .chooseAndExtract(includeTheory: includeTheory);
      if (result == null) return;
      final id = await ref
          .read(importRepositoryProvider)
          .stage(extraction: result, includeTheory: includeTheory);
      if (!mounted) return;
      setState(() {
        extraction = result;
        jobId = id;
        drafts = result.drafts;
      });
    } on OcrUnavailableException {
      _message(
          'This scanned PDF needs the Android OCR adapter. Add the native OCR implementation described in the README.');
    } on FormatException catch (error) {
      _message(error.message);
    } on ImportDatabaseException catch (error) {
      _message(error.toString());
    } catch (error, stackTrace) {
      debugPrint('PDF import failed: $error\n$stackTrace');
      _message(
          'PDF extraction failed (${error.runtimeType}). Please retry; the importer will use its fallback reader automatically.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> edit(QuestionImportDraft draft) async {
    final stem = TextEditingController(text: draft.stem);
    final module = TextEditingController(text: draft.moduleName);
    final topic = TextEditingController(text: draft.topicName);
    final answer = TextEditingController(text: draft.correctKey);
    final explanation = TextEditingController(text: draft.explanation);
    final changed = await showDialog<QuestionImportDraft>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text('Question ${draft.ordinal}'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: module,
                      decoration: const InputDecoration(labelText: 'Module')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: topic,
                      decoration: const InputDecoration(labelText: 'Topic')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: stem,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Question')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: answer,
                      maxLength: 1,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                          labelText: 'Correct option key')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: explanation,
                      maxLines: 4,
                      decoration:
                          const InputDecoration(labelText: 'Explanation'))
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(
                          context,
                          draft.copyWith(
                              moduleName: module.text,
                              topicName: topic.text,
                              stem: stem.text,
                              correctKey: answer.text.toUpperCase(),
                              explanation: explanation.text)),
                      child: const Text('Save'))
                ]));
    stem.dispose();
    module.dispose();
    topic.dispose();
    answer.dispose();
    explanation.dispose();
    if (changed == null || jobId == null) return;
    await ref.read(importRepositoryProvider).updateDraft(jobId!, changed);
    if (mounted) {
      setState(() => drafts = [
            for (final item in drafts)
              if (item.id == changed.id) changed else item
          ]);
    }
  }

  Future<void> commit() async {
    if (jobId == null) return;
    final valid =
        drafts.where((draft) => draft.include && draft.isValid).length;
    if (valid == 0) {
      _message(
          'Correct at least one draft with two options and an answer key before importing.');
      return;
    }
    setState(() => busy = true);
    try {
      final total = await ref.read(importRepositoryProvider).commit(jobId!,
          subjectName: subject.text.trim().isEmpty
              ? 'Imported Content'
              : subject.text.trim());
      if (!mounted) return;
      _message('$total questions saved to your offline QBank.');
      setState(() {
        jobId = null;
        extraction = null;
        drafts = [];
      });
      ref.invalidate(subjectsProvider);
      if (mounted) context.go('/subjects');
    } on ImportDatabaseException catch (error) {
      _message(error.toString());
    } catch (error, stackTrace) {
      debugPrint('Question save failed: $error\n$stackTrace');
      _message('Could not save the imported questions: $error');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = drafts.where((item) => item.include && item.isValid).length;
    return Scaffold(
        appBar: AppBar(title: const Text('Admin PDF importer')),
        body: busy
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                    Text('Import your own content',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    const Text(
                        'Extract questions locally, review every draft, then save only the content you own.'),
                    const SizedBox(height: 22),
                    if (extraction == null) ...[
                      const _Step(
                          number: '1',
                          title: 'Choose a PDF',
                          description:
                              'Selectable-text PDFs are extracted on-device. Scanned PDFs use the optional offline OCR adapter.'),
                      SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Include theory pages'),
                          subtitle: const Text(
                              'Keep non-question text for manual review'),
                          value: includeTheory,
                          onChanged: (value) =>
                              setState(() => includeTheory = value)),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                          onPressed: selectPdf,
                          icon: const Icon(Icons.upload_file_rounded),
                          label: const Text('Select PDF'))
                    ] else ...[
                      _Step(
                          number: '2',
                          title: 'Review extracted drafts',
                          description:
                              '${extraction!.fileName} · ${extraction!.usedOcr ? 'OCR' : 'text extraction'} · ${drafts.length} drafts detected'),
                      TextField(
                          controller: subject,
                          decoration: const InputDecoration(
                              labelText: 'Subject for this import')),
                      const SizedBox(height: 14),
                      _ImportSummary(total: drafts.length, valid: valid),
                      ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: const Text('Parser diagnostics'),
                          children: [
                            for (final entry in extraction!.diagnostics)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(entry,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall)))
                          ]),
                      const SizedBox(height: 12),
                      ...drafts.map((draft) => _DraftCard(
                          draft: draft,
                          onEdit: () => edit(draft),
                          onInclude: (value) async {
                            final changed = draft.copyWith(include: value);
                            await ref
                                .read(importRepositoryProvider)
                                .updateDraft(jobId!, changed);
                            if (mounted) {
                              setState(() => drafts = [
                                    for (final item in drafts)
                                      if (item.id == draft.id) changed else item
                                  ]);
                            }
                          })),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                          onPressed: commit,
                          icon: const Icon(Icons.save_rounded),
                          label: Text('Save $valid valid questions'))
                    ]
                  ]));
  }
}

class _Step extends StatelessWidget {
  const _Step(
      {required this.number, required this.title, required this.description});
  final String number, title, description;
  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(child: Text(number)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 4),
          Text(description)
        ]))
      ]);
}

class _ImportSummary extends StatelessWidget {
  const _ImportSummary({required this.total, required this.valid});
  final int total, valid;
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(child: Text('$total drafts detected')),
            Text('$valid ready',
                style: const TextStyle(fontWeight: FontWeight.w800))
          ])));
}

class _DraftCard extends StatelessWidget {
  const _DraftCard(
      {required this.draft, required this.onEdit, required this.onInclude});
  final QuestionImportDraft draft;
  final VoidCallback onEdit;
  final ValueChanged<bool> onInclude;
  @override
  Widget build(BuildContext context) => Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
          padding: const EdgeInsets.all(12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Switch(value: draft.include, onChanged: onInclude),
              Expanded(
                  child: Text('Question ${draft.ordinal}',
                      style: const TextStyle(fontWeight: FontWeight.w800))),
              IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Correct draft')
            ]),
            Text(draft.stem, maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              _Tag(draft.moduleName ?? 'No module'),
              _Tag(draft.topicName ?? 'No topic'),
              _Tag(draft.isValid ? 'Ready' : 'Needs answer/options',
                  good: draft.isValid)
            ]),
            if (draft.explanation?.isNotEmpty ?? false) ...[
              const SizedBox(height: 7),
              Text('Explanation detected',
                  style: Theme.of(context).textTheme.bodySmall)
            ]
          ])));
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.good = false});
  final String text;
  final bool good;
  @override
  Widget build(BuildContext context) => Chip(
      label: Text(text, style: const TextStyle(fontSize: 11)),
      visualDensity: VisualDensity.compact,
      backgroundColor: good ? const Color(0xFF27865B).withOpacity(.12) : null);
}
