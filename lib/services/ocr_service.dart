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
  final TextRecognizer _recognizer;

  /// Creates an [OcrService]. You can optionally provide a [recognizer]
  /// for unit testing (mocking).
  OcrService({TextRecognizer? recognizer})
      : _recognizer = recognizer ??
            TextRecognizer(script: TextRecognitionScript.latin);

  /// Processes the image at [imagePath] and returns every non-empty
  /// text line found, preserving reading order.
  Future<List<String>> extractLines(String imagePath) async {
    try {
      if (kIsWeb) {
        return []; // ML Kit Text Recognition does not support Web yet
      }
      final inputImage = InputImage.fromFile(File(imagePath));
      final recognizedText = await _recognizer.processImage(inputImage);

      final lines = <String>[];
      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          final text = line.text.trim();
          if (text.isNotEmpty) {
            lines.add(text);
          }
        }
      }
      return lines;
    } catch (e) {
      debugPrint('OcrService error: $e');
      return [];
    }
  }

  /// Releases the ML Kit recognizer. Call this when the service is
  /// no longer needed to free native resources.
  Future<void> close() async {
    await _recognizer.close();
  }
}
