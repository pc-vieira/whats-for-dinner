import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/services/camera_service.dart';

class MockImagePicker extends Mock implements ImagePicker {}

void main() {
  late RealCameraService cameraService;
  late MockImagePicker mockImagePicker;

  setUp(() {
    mockImagePicker = MockImagePicker();
    cameraService = RealCameraService(picker: mockImagePicker);
  });

  group('RealCameraService', () {
    test('takePhoto returns path when photo is taken', () async {
      // Arrange
      const String expectedPath = 'path/to/photo.jpg';
      when(
        () => mockImagePicker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        ),
      ).thenAnswer((_) async => XFile(expectedPath));

      // Act
      final String? result = await cameraService.takePhoto();

      // Assert
      expect(result, expectedPath);
      verify(
        () => mockImagePicker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        ),
      ).called(1);
    });

    test('takePhoto returns null when picking is cancelled', () async {
      // Arrange
      when(
        () => mockImagePicker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        ),
      ).thenAnswer((_) async => null);

      // Act
      final String? result = await cameraService.takePhoto();

      // Assert
      expect(result, isNull);
      verify(
        () => mockImagePicker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        ),
      ).called(1);
    });

    test(
      'pickFromGallery returns path when photo is picked from gallery',
      () async {
        // Arrange
        const String expectedPath = 'path/to/gallery/photo.jpg';
        when(
          () => mockImagePicker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 80,
          ),
        ).thenAnswer((_) async => XFile(expectedPath));

        // Act
        final String? result = await cameraService.pickFromGallery();

        // Assert
        expect(result, expectedPath);
        verify(
          () => mockImagePicker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 80,
          ),
        ).called(1);
      },
    );

    test('pickFromGallery returns null when picking is cancelled', () async {
      // Arrange
      when(
        () => mockImagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 80,
        ),
      ).thenAnswer((_) async => null);

      // Act
      final String? result = await cameraService.pickFromGallery();

      // Assert
      expect(result, isNull);
      verify(
        () => mockImagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 80,
        ),
      ).called(1);
    });
  });
}
