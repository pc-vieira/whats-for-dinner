import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/image_processor.dart';

void main() {
  group('CropParams', () {
    test('stores path and relative coordinates', () {
      final CropParams params = CropParams(
        path: '/tmp/test.jpg',
        relX: 0.1,
        relY: 0.2,
        relW: 0.8,
        relH: 0.6,
      );

      expect(params.path, '/tmp/test.jpg');
      expect(params.relX, 0.1);
      expect(params.relY, 0.2);
      expect(params.relW, 0.8);
      expect(params.relH, 0.6);
    });

    test('handles edge case values', () {
      final CropParams params = CropParams(
        path: '/tmp/test.jpg',
        relX: 0.0,
        relY: 0.0,
        relW: 1.0,
        relH: 1.0,
      );

      expect(params.relX, 0.0);
      expect(params.relY, 0.0);
      expect(params.relW, 1.0);
      expect(params.relH, 1.0);
    });
  });
}
