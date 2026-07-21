import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../domain/import_models.dart';
import 'pdf_extraction_gateway.dart';
import 'question_text_parser.dart';

class ImportService {
  ImportService({PdfExtractionGateway? pdfGateway, QuestionTextParser? parser})
      : _pdfGateway = pdfGateway ?? PdfExtractionGateway(),
        _parser = parser ?? QuestionTextParser();
  final PdfExtractionGateway _pdfGateway;
  final QuestionTextParser _parser;

  Future<ImportExtraction?> chooseAndExtract(
      {required bool includeTheory}) async {
    final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: false);
    final path = result?.files.single.path;
    if (path == null) return null;
    final payload = await _pdfGateway.extract(path);
    final drafts = _parser.parse(payload.text, includeTheory: includeTheory);
    return ImportExtraction(
        fileName: File(path).uri.pathSegments.last,
        filePath: path,
        usedOcr: payload.usedOcr,
        drafts: drafts,
        rawText: payload.text);
  }
}
