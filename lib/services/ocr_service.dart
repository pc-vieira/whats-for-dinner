import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Extracts raw text lines from an image file using Google ML Kit
/// on-device text recognition.
///
/// Usage:
/// ```dart
/// final service = OcrService();
/// final lines = await service.extractLines('/path/to/receipt.jpg');
/// await service.close();
/// ```
class OcrService {
  /// Creates an [OcrService]. You can optionally provide a [recognizer]
  /// for unit testing (mocking).
  OcrService({TextRecognizer? recognizer})
    : _recognizer =
          recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);
  final TextRecognizer _recognizer;

  /// Processes the image at [imagePath] and returns every non-empty
  /// text line found, preserving reading order.
  Future<List<String>> extractLines(String imagePath) async {
    debugPrint('[OcrService] extractLines called with imagePath: $imagePath');
    try {
      if (kIsWeb) {
        debugPrint('[OcrService] extractLines skipped (kIsWeb = true)');
        return <String>[];
      }
      final InputImage inputImage = InputImage.fromFile(File(imagePath));
      final RecognizedText recognizedText = await _recognizer.processImage(
        inputImage,
      );

      final List<String> lines = <String>[];
      for (final TextBlock block in recognizedText.blocks) {
        for (final TextLine line in block.lines) {
          final String text = line.text.trim();
          if (text.isNotEmpty) {
            lines.add(text);
          }
        }
      }
      debugPrint(
        '[OcrService] extractLines found ${lines.length} lines: $lines',
      );
      return lines;
    } catch (e) {
      debugPrint('[OcrService] Error: $e');
      return <String>[];
    }
  }

  /// Releases the ML Kit recognizer. Call this when the service is
  /// no longer needed to free native resources.
  Future<void> close() async {
    await _recognizer.close();
  }
}
