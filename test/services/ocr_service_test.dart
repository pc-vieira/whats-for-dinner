import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:whats_for_dinner/services/ocr_service.dart';

// ── Mocks ─────────────────────────────────────────────────────────────
class MockTextRecognizer extends Mock implements TextRecognizer {}
class MockRecognizedText extends Mock implements RecognizedText {}
class MockTextBlock extends Mock implements TextBlock {}
class MockTextLine extends Mock implements TextLine {}

void main() {
  late OcrService ocrService;
  late MockTextRecognizer mockRecognizer;

  setUpAll(() {
    registerFallbackValue(InputImage.fromFilePath('test.jpg'));
  });

  setUp(() {
    mockRecognizer = MockTextRecognizer();
    ocrService = OcrService(recognizer: mockRecognizer);
  });

  group('OcrService - Successful Extraction', () {
    test('should extract a single line of text', () async {
      final mockText = MockRecognizedText();
      final mockBlock = MockTextBlock();
      final mockLine = MockTextLine();

      when(() => mockLine.text).thenReturn('Milk');
      when(() => mockBlock.lines).thenReturn([mockLine]);
      when(() => mockText.blocks).thenReturn([mockBlock]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results, ['Milk']);
    });

    test('should extract multiple lines from multiple blocks', () async {
      final mockText = MockRecognizedText();
      final block1 = MockTextBlock();
      final block2 = MockTextBlock();
      final line1 = MockTextLine();
      final line2 = MockTextLine();

      when(() => line1.text).thenReturn('Bread');
      when(() => line2.text).thenReturn('Butter');
      when(() => block1.lines).thenReturn([line1]);
      when(() => block2.lines).thenReturn([line2]);
      when(() => mockText.blocks).thenReturn([block1, block2]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results, ['Bread', 'Butter']);
    });

    test('should trim leading and trailing whitespace from lines', () async {
      final mockText = MockRecognizedText();
      final mockBlock = MockTextBlock();
      final mockLine = MockTextLine();

      when(() => mockLine.text).thenReturn('   Spaced Item   ');
      when(() => mockBlock.lines).thenReturn([mockLine]);
      when(() => mockText.blocks).thenReturn([mockBlock]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results[0], 'Spaced Item');
    });

    test('should ignore lines that are only whitespace', () async {
      final mockText = MockRecognizedText();
      final mockBlock = MockTextBlock();
      final line1 = MockTextLine();
      final line2 = MockTextLine(); // The empty one

      when(() => line1.text).thenReturn('Actual Item');
      when(() => line2.text).thenReturn('   ');
      when(() => mockBlock.lines).thenReturn([line1, line2]);
      when(() => mockText.blocks).thenReturn([mockBlock]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results.length, 1);
      expect(results[0], 'Actual Item');
    });

    test('should preserve accented Portuguese characters', () async {
      final mockText = MockRecognizedText();
      final mockBlock = MockTextBlock();
      final mockLine = MockTextLine();

      when(() => mockLine.text).thenReturn('Maçã e Café');
      when(() => mockBlock.lines).thenReturn([mockLine]);
      when(() => mockText.blocks).thenReturn([mockBlock]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results[0], 'Maçã e Café');
    });

    test('should preserve emojis found by OCR', () async {
      final mockText = MockRecognizedText();
      final mockBlock = MockTextBlock();
      final mockLine = MockTextLine();

      when(() => mockLine.text).thenReturn('🍎 Fruit');
      when(() => mockBlock.lines).thenReturn([mockLine]);
      when(() => mockText.blocks).thenReturn([mockBlock]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results[0], '🍎 Fruit');
    });

    test('should preserve special characters like \$ and &', () async {
      final mockText = MockRecognizedText();
      final mockBlock = MockTextBlock();
      final mockLine = MockTextLine();

      when(() => mockLine.text).thenReturn('Coke & Fries - \$5');
      when(() => mockBlock.lines).thenReturn([mockLine]);
      when(() => mockText.blocks).thenReturn([mockBlock]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results[0], 'Coke & Fries - \$5');
    });
  });

  group('OcrService - Edge Cases & Errors', () {
    test('should return empty list when no blocks exist', () async {
      final mockText = MockRecognizedText();
      when(() => mockText.blocks).thenReturn([]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results, isEmpty);
    });

    test('should return empty list when blocks exist but have no lines', () async {
      final mockText = MockRecognizedText();
      final mockBlock = MockTextBlock();
      when(() => mockBlock.lines).thenReturn([]);
      when(() => mockText.blocks).thenReturn([mockBlock]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results, isEmpty);
    });

    test('should catch generic exceptions and return empty list', () async {
      when(() => mockRecognizer.processImage(any())).thenThrow(Exception('Crash'));

      final results = await ocrService.extractLines('test.jpg');
      expect(results, isEmpty);
    });

    test('should catch platform-specific errors gracefully', () async {
      // Simulate a low-level engine error
      when(() => mockRecognizer.processImage(any()))
          .thenThrow(ArgumentError('Invalid Image format'));

      final results = await ocrService.extractLines('test.jpg');
      expect(results, isEmpty);
    });

    test('should handle repeated calls to extractLines', () async {
      final mockText = MockRecognizedText();
      when(() => mockText.blocks).thenReturn([]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      await ocrService.extractLines('test1.jpg');
      await ocrService.extractLines('test2.jpg');

      verify(() => mockRecognizer.processImage(any())).called(2);
    });

    test('should handle extremely large results with many blocks', () async {
      final mockText = MockRecognizedText();
      final manyBlocks = List.generate(50, (i) {
        final b = MockTextBlock();
        final l = MockTextLine();
        when(() => l.text).thenReturn('Item $i');
        when(() => b.lines).thenReturn([l]);
        return b;
      });

      when(() => mockText.blocks).thenReturn(manyBlocks);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('large.jpg');
      expect(results.length, 50);
      expect(results.first, 'Item 0');
      expect(results.last, 'Item 49');
    });

    test('should handle null-like empty strings in lines', () async {
      final mockText = MockRecognizedText();
      final mockBlock = MockTextBlock();
      final mockLine = MockTextLine();

      when(() => mockLine.text).thenReturn('');
      when(() => mockBlock.lines).thenReturn([mockLine]);
      when(() => mockText.blocks).thenReturn([mockBlock]);
      when(() => mockRecognizer.processImage(any())).thenAnswer((_) async => mockText);

      final results = await ocrService.extractLines('test.jpg');
      expect(results, isEmpty);
    });

    test('close() should call dispose on the underlying recognizer', () async {
      when(() => mockRecognizer.close()).thenAnswer((_) async => {});
      
      await ocrService.close();

      verify(() => mockRecognizer.close()).called(1);
    });
  });
}
