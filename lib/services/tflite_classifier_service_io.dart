import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tflite_flutter/tflite_flutter.dart';

class TfliteClassifierService {
  TfliteClassifierService({Interpreter? interpreter})
    : _interpreter = interpreter,
      _isAvailable = interpreter != null;

  static const int _maxLen = 64;
  static const String _chars =
      ' abcdefghijklmnopqrstuvwxyz'
      'áéíóúàèìòùâêîôû'
      '0123456789'
      '.,:;/&@#%=*+!?-_()';

  Interpreter? _interpreter;
  bool _isAvailable = false;

  bool get isAvailable => _isAvailable;

  Future<void> load() async {
    try {
      final ByteData data = await rootBundle.load('assets/model.tflite');
      final Uint8List bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      _interpreter = Interpreter.fromBuffer(bytes);
      _isAvailable = true;
    } catch (e) {
      _isAvailable = false;
    }
  }

  void close() {
    _interpreter?.close();
    _interpreter = null;
    _isAvailable = false;
  }

  double predict(String text) {
    if (_interpreter == null || !_isAvailable) return 0.5;

    try {
      final List<List<int>> input = <List<int>>[_encodeText(text)];
      final List<List<double>> output = <List<double>>[
        <double>[0.0],
      ];

      _interpreter!.run(input, output);
      return output[0][0];
    } catch (e) {
      debugPrint('[TFLite] predict error for "$text": $e');
      return 0.5;
    }
  }

  List<int> _encodeText(String text) {
    final String lower = text.toLowerCase();
    final List<int> seq = <int>[];
    for (int i = 0; i < lower.length && i < _maxLen; i++) {
      seq.add(_charToIndex(lower[i]));
    }
    while (seq.length < _maxLen) {
      seq.add(0);
    }
    return seq;
  }

  int _charToIndex(String c) {
    final int idx = _chars.indexOf(c);
    return idx + 1;
  }
}
