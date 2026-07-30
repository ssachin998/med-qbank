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

/// Uses the PDF text layer only when its Unicode mapping is healthy. Some PDFs
/// display English glyphs visually but expose private/control-code glyph IDs;
/// those must be rendered and read by on-device OCR instead of UTF-8-decoded.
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
        debugPrint('PDF layout extraction failed: $error\n$stackTrace');
      }
      if (!_isUsableText(text)) {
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
    if (_isUsableText(text)) return PdfTextPayload(text: text, usedOcr: false);

    debugPrint(
        'PDF text layer is missing or has an invalid Unicode map; using on-device OCR.');
    final ocrText = await _ocr.recognizePdf(path);
    if (_meaningfulCharacters(ocrText) < 20) {
      throw const FormatException('No readable text was found in this PDF.');
    }
    return PdfTextPayload(text: ocrText, usedOcr: true);
  }

  bool _isUsableText(String value) {
    final meaningful = _meaningfulCharacters(value);
    if (meaningful < 80) return false;
    final corrupted = value.runes
        .where((rune) =>
            rune == 0xfffd ||
            (rune < 32 && rune != 9 && rune != 10 && rune != 13))
        .length;
    // PDF font CMaps that return control glyph IDs cannot be repaired by
    // decoding bytes differently; reject them before staging any question.
    return corrupted / value.runes.length <= 0.005;
  }

  int _meaningfulCharacters(String value) =>
      value.replaceAll(RegExp(r'\s'), '').length;
}

class PdfTextPayload {
  const PdfTextPayload({required this.text, required this.usedOcr});
  final String text;
  final bool usedOcr;
}
