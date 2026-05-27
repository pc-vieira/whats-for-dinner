import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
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

  group('ImageProcessor', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('image_processor_test');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('cropImage crops a valid image and saves it to a new file', () async {
      // Create a 100x100 PNG image using package:image v4 syntax
      final img.Image testImage = img.Image(width: 100, height: 100);
      final Uint8List pngBytes = Uint8List.fromList(img.encodePng(testImage));

      final File file = File('${tempDir.path}/original.png')
        ..writeAsBytesSync(pngBytes);

      final ImageProcessor processor = ImageProcessor();
      // Crop 50% from the center
      final String croppedPath = await processor.cropImage(
        file.path,
        0.25,
        0.25,
        0.5,
        0.5,
      );

      expect(croppedPath, isNot(file.path));
      expect(croppedPath.contains('_cropped'), isTrue);

      final File croppedFile = File(croppedPath);
      expect(croppedFile.existsSync(), isTrue);

      final Uint8List croppedBytes = croppedFile.readAsBytesSync();
      final img.Image? decoded = img.decodeImage(croppedBytes);
      expect(decoded, isNotNull);
      expect(decoded!.width, 50);
      expect(decoded.height, 50);
    });

    test(
      'cropImage returns original path if decoding fails (invalid image data)',
      () async {
        final File emptyFile = File('${tempDir.path}/empty.png')
          ..writeAsBytesSync(<int>[1, 2, 3, 4, 5, 6, 7, 8]);

        final ImageProcessor processor = ImageProcessor();
        final String croppedPath = await processor.cropImage(
          emptyFile.path,
          0.0,
          0.0,
          1.0,
          1.0,
        );

        expect(croppedPath, emptyFile.path);
      },
    );
  });
}
