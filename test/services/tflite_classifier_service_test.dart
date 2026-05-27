import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:whats_for_dinner/services/tflite_classifier_service.dart';
import 'package:whats_for_dinner/services/receipt_parser_service.dart';
import 'package:whats_for_dinner/models/scanned_item.dart';

class FakeInterpreter extends Mock implements Interpreter {
  double mockOutput = 0.5;
  bool isClosed = false;
  List<List<int>>? lastInput;

  @override
  void run(Object input, Object output) {
    if (input is List<dynamic>) {
      lastInput = input
          .map((dynamic e) => (e as List<dynamic>).cast<int>().toList())
          .toList();
    }
    if (output is List<dynamic> &&
        output.isNotEmpty &&
        output[0] is List<dynamic>) {
      final List<dynamic> inner = output[0] as List<dynamic>;
      if (inner.isNotEmpty) {
        inner[0] = mockOutput;
      }
    }
  }

  @override
  void close() {
    isClosed = true;
  }
}

void main() {
  group('TfliteClassifierService', () {
    late FakeInterpreter interpreter;
    late TfliteClassifierService service;

    setUp(() {
      interpreter = FakeInterpreter();
      service = TfliteClassifierService(interpreter: interpreter);
    });

    test('should initialize with injected interpreter', () {
      expect(service.isAvailable, isTrue);
    });

    test('should close the interpreter when closed', () {
      service.close();
      expect(interpreter.isClosed, isTrue);
      expect(service.isAvailable, isFalse);
    });

    test('predict should encode text and run interpreter', () {
      interpreter.mockOutput = 0.85;
      final double result = service.predict('Milk');

      expect(result, closeTo(0.85, 1e-5));
      expect(interpreter.lastInput, isNotNull);
      expect(interpreter.lastInput!.length, 1);
      expect(interpreter.lastInput![0].length, 64);

      // 'm' is at index 13 in the char list, which maps to index + 1 = 14
      // Let's verify 'm' is 14:
      // chars: ' abcdefghijklmnopqrstuvwxyz...'
      // index of 'm' is 13 (0-based: space is 0, a=1, b=2, c=3, d=4, e=5, f=6, g=7, h=8, i=9, j=10, k=11, l=12, m=13)
      // _charToIndex returns index + 1 = 14.
      expect(interpreter.lastInput![0][0], 14);
      // 'i' is index 9 -> 10
      expect(interpreter.lastInput![0][1], 10);
      // 'l' is index 12 -> 13
      expect(interpreter.lastInput![0][2], 13);
      // 'k' is index 11 -> 12
      expect(interpreter.lastInput![0][3], 12);

      // The rest of the 64 characters should be padded with 0
      for (int i = 4; i < 64; i++) {
        expect(interpreter.lastInput![0][i], 0);
      }
    });

    test('predict should truncate long text to max length 64', () {
      final String longText = 'a' * 100;
      service.predict(longText);

      expect(interpreter.lastInput![0].length, 64);
      for (int i = 0; i < 64; i++) {
        expect(interpreter.lastInput![0][i], 2); // 'a' is index 1 -> 2
      }
    });

    test('predict should return 0.5 if interpreter is null', () {
      final TfliteClassifierService nullService = TfliteClassifierService();
      expect(nullService.isAvailable, isFalse);
      expect(nullService.predict('Milk'), 0.5);
    });
  });

  group('ReceiptParserService Integration with TfliteClassifierService', () {
    late FakeInterpreter interpreter;
    late TfliteClassifierService tflite;

    setUp(() {
      interpreter = FakeInterpreter();
      tflite = TfliteClassifierService(interpreter: interpreter);
    });

    test('should use TFLite model when Naive Bayes is not confident/empty', () {
      // Set model output high so TFLite confidently says it is food
      interpreter.mockOutput = 0.95;

      final ReceiptParserService parser = ReceiptParserService(tflite: tflite);

      // "Unusual Food" would normally default to General but should pass as food
      // because TFLite output is 0.95 (>= 0.7).
      final List<ScannedItem> items = parser.parse(<String>['Unusual Food']);
      expect(items.length, 1);
      expect(items[0].name, 'Unusual Food');
    });

    test(
      'should filter out item when TFLite model confidently says it is noise',
      () {
        // Set model output low so TFLite confidently says it is NOT food
        interpreter.mockOutput = 0.15;

        final ReceiptParserService parser = ReceiptParserService(
          tflite: tflite,
        );

        // "Unusual Food" is parsed but TFLite outputs 0.15 (<= 0.3), so it is filtered out.
        final List<ScannedItem> items = parser.parse(<String>['Unusual Food']);
        expect(items.isEmpty, isTrue);
      },
    );

    test(
      'should fall through to heuristic when TFLite is uncertain (e.g. 0.5)',
      () {
        // Set model output to 0.5 (uncertain)
        interpreter.mockOutput = 0.5;

        final ReceiptParserService parser = ReceiptParserService(
          tflite: tflite,
        );

        // "Milk" has category match (Dairy) -> heuristic should accept it even if TFLite is uncertain.
        final List<ScannedItem> items = parser.parse(<String>['Milk']);
        expect(items.length, 1);
        expect(items[0].name, 'Milk');
      },
    );
  });
}
