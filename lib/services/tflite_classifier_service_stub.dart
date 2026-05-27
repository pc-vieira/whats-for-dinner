/// Stub implementation of [TfliteClassifierService] for web.
/// Web does not support `dart:ffi`, which `tflite_flutter` requires.
/// This stub always returns a neutral probability (0.5).
class TfliteClassifierService {
  TfliteClassifierService();

  bool get isAvailable => false;

  Future<void> load() async {}

  void close() {}

  double predict(String text) => 0.5;
}
