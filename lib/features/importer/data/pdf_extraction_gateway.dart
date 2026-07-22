import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

abstract class OcrGateway {
  Future<String> recognizePdf(String path);
}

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

/// Selectable-PDF extraction with an Android-safe fallback. Some Android PDF
/// fonts reject layout extraction even though their reading-order text is valid.
class PdfExtractionGateway {
  PdfExtractionGateway({OcrGateway? ocr}) : _ocr = ocr ?? NativeOcrGateway();
  final OcrGateway _ocr;

  Future<PdfTextPayload> extract(String path) async {
    final bytes = await File(path).readAsBytes();
    final document = PdfDocument(inputBytes: bytes);
    String text = '';
    try {
      final extractor = PdfTextExtractor(document);
      try {
        text = extractor.extractText(layoutText: true);
      } catch (error, stackTrace) {
        debugPrint(
            'PDF layout extraction failed; falling back to reading order: $error\n$stackTrace');
      }
      if (_meaningfulCharacters(text) < 80) {
        try {
          // TextLine exposes visual lines even when layoutText is unsupported
          // by a device-specific PDF font implementation.
          text =
              extractor.extractTextLines().map((line) => line.text).join('\n');
        } catch (error, stackTrace) {
          debugPrint('PDF line extraction failed: $error\n$stackTrace');
        }
      }
      if (_meaningfulCharacters(text) < 80) {
        try {
          text = extractor.extractText();
        } catch (error, stackTrace) {
          debugPrint(
              'PDF reading-order extraction failed: $error\n$stackTrace');
        }
      }
    } finally {
      document.dispose();
    }
    if (_meaningfulCharacters(text) >= 80) {
      return PdfTextPayload(text: text, usedOcr: false);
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
