import 'package:image_picker/image_picker.dart';

abstract class CameraService {
  Future<String?> takePhoto();
  Future<String?> pickFromGallery();
}

class RealCameraService implements CameraService {
  RealCameraService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<String?> takePhoto() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    return photo?.path;
  }

  @override
  Future<String?> pickFromGallery() async {
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    return photo?.path;
  }
}
