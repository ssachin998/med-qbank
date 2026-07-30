import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';

import '../domain/json_zip_models.dart';

class JsonZipReader {
  Future<File?> pickZip() async {
    final result = await FilePicker.platform
        .pickFiles(type: FileType.custom, allowedExtensions: const ['zip']);
    final path = result?.files.single.path;
    return path == null ? null : File(path);
  }

  Future<JsonZipPackage> read(File zipFile) async {
    final archive =
        ZipDecoder().decodeBytes(await zipFile.readAsBytes(), verify: true);
    final files = <String, ArchiveFile>{
      for (final file in archive.files.where((file) => file.isFile))
        file.name.replaceAll('\\', '/'): file,
    };
    // Accept both a ZIP rooted at subjects/... and a common wrapper folder
    // such as qbank_output_v2/subjects/....
    final chaptersPath = files.keys
        .where((path) =>
            RegExp(r'(?:^|/)subjects/[^/]+/chapters\.json$').hasMatch(path))
        .firstOrNull;
    final questionsPath = files.keys
        .where((path) =>
            RegExp(r'(?:^|/)subjects/[^/]+/questions\.jsonl$').hasMatch(path))
        .firstOrNull;
    if (chaptersPath == null || questionsPath == null) {
      throw const FormatException(
          'ZIP must contain subjects/<subject>/chapters.json and subjects/<subject>/questions.jsonl, optionally inside one root folder.');
    }
    final segments = chaptersPath.split('/');
    final subjectSegment = segments.indexOf('subjects');
    final subject = segments[subjectSegment + 1];
    final rootPrefix = subjectSegment == 0
        ? ''
        : '${segments.take(subjectSegment).join('/')}/';
    final chaptersJson = jsonDecode(_text(files[chaptersPath]!));
    if (chaptersJson is! List) {
      throw const FormatException('chapters.json must be a JSON array.');
    }
    final chapters = chaptersJson.map((raw) {
      final value = Map<String, dynamic>.from(raw as Map);
      return JsonZipChapter(
          id: value['chapter_id'] as String,
          subject: value['subject'] as String? ?? subject,
          number: (value['chapter_no'] as num?)?.toInt() ?? 0,
          title: value['chapter_title'] as String);
    }).toList(growable: false);
    final questions = <JsonZipQuestion>[];
    final warnings = <String>[];
    for (final line
        in const LineSplitter().convert(_text(files[questionsPath]!))) {
      if (line.trim().isEmpty) continue;
      try {
        questions
            .add(_question(Map<String, dynamic>.from(jsonDecode(line) as Map)));
      } catch (error) {
        warnings.add('Malformed question JSONL record: $error');
      }
    }
    final images = <String, List<int>>{};
    final imagePrefix = '${rootPrefix}assets/questions/';
    for (final entry in files.entries) {
      if (entry.key.startsWith(imagePrefix)) {
        images[entry.key.substring(imagePrefix.length)] = _bytes(entry.value);
      }
    }
    final referenced = questions
        .expand(
            (question) => question.images.map((image) => image.relativePath))
        .toSet();
    final report = JsonZipImportReport(
        questionsFound: questions.length,
        validQuestions: questions.where((question) => question.isValid).length,
        imagesFound: images.length,
        unclaimedImages:
            images.keys.where((path) => !referenced.contains(path)).length,
        warnings: warnings);
    return JsonZipPackage(
        sourceName: zipFile.uri.pathSegments.last,
        subject: subject,
        chapters: chapters,
        questions: questions,
        images: images,
        report: report);
  }

  JsonZipQuestion _question(Map<String, dynamic> value) {
    final id = value['id'] as String;
    final question = Map<String, dynamic>.from(value['question'] as Map);
    final solution =
        Map<String, dynamic>.from(value['solution'] as Map? ?? const {});
    final options = (value['options'] as List? ?? const []).map((raw) {
      final option = Map<String, dynamic>.from(raw as Map);
      return JsonZipOption(
          id: option['id'] as String,
          text: option['text'] as String? ?? '',
          images: _images(option['images'], 'option'));
    }).toList(growable: false);
    final allImages = <JsonZipImage>[
      ..._images(question['images'], 'question'),
      ...options.expand((option) => option.images),
      ..._images(solution['images'], 'solution')
    ];
    final tables = (solution['tables'] as List? ?? const [])
        .map((table) => jsonEncode(table))
        .toList(growable: false);
    final match = RegExp(r'-(\d+)$').firstMatch(id);
    return JsonZipQuestion(
        id: id,
        subject: value['subject'] as String,
        chapterId: value['chapter_id'] as String,
        number: match == null ? 0 : int.parse(match.group(1)!),
        stem: question['text'] as String? ?? '',
        options: options,
        correctOptions:
            (value['correct_options'] as List? ?? const []).cast<String>(),
        explanation: solution['text'] as String? ?? '',
        images: allImages,
        tables: tables,
        tags: (value['tags'] as List? ?? const []).cast<String>());
  }

  List<JsonZipImage> _images(Object? raw, String role) =>
      (raw as List? ?? const []).map((image) {
        final value = Map<String, dynamic>.from(image as Map);
        return JsonZipImage(role: role, relativePath: value['file'] as String);
      }).toList(growable: false);
  String _text(ArchiveFile file) =>
      utf8.decode(_bytes(file), allowMalformed: false);
  List<int> _bytes(ArchiveFile file) => (file.content as List).cast<int>();
}

extension FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
