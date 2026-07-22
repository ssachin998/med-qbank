import 'dart:io';

import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

abstract class OcrGateway {
  Future<String> recognizePdf(String path);
}

/// Android host contract for scanned PDFs. The host implementation should render
/// each page with PdfRenderer and feed images to an on-device OCR engine.
class NativeOcrGateway implements OcrGateway {
  static const _channel = MethodChannel('com.medqbank/importer');
  @override
  Future<String> recognizePdf(String path) async {
    try {
      return await _channel.invokeMethod<String>('ocrPdf', {'path': path}) ??
          '';
    } on MissingPluginException {
      throw const OcrUnavailableException();
    }
  }
}

class OcrUnavailableException implements Exception {
  const OcrUnavailableException();
}

class PdfExtractionGateway {
  PdfExtractionGateway({OcrGateway? ocr}) : _ocr = ocr ?? NativeOcrGateway();
  final OcrGateway _ocr;

  Future<PdfTextPayload> extract(String path) async {
    final bytes = await File(path).readAsBytes();
    final document = PdfDocument(inputBytes: bytes);
    try {
      // Layout extraction preserves line boundaries around question headers,
      // options, answer keys, and solution blocks. The default reading-order
      // mode can concatenate `Question` and its number on Android PDFs.
      final text = PdfTextExtractor(document).extractText(layoutText: true);
      // A real text layer normally has far more than just page headers.
      if (_meaningfulCharacters(text) >= 80) {
        return PdfTextPayload(text: text, usedOcr: false);
      }
    } finally {
      document.dispose();
    }
    final ocrText = await _ocr.recognizePdf(path);
    if (_meaningfulCharacters(ocrText) < 20) {
      throw const FormatException('No readable text was found in this PDF.');
    }
    return PdfTextPayload(text: ocrText, usedOcr: true);
  }

  int _meaningfulCharacters(String value) =>
      value.replaceAll(RegExp(r'\s'), '').length;
}

class PdfTextPayload {
  const PdfTextPayload({required this.text, required this.usedOcr});
  final String text;
  final bool usedOcr;
}
