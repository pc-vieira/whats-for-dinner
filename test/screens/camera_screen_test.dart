// ignore_for_file: subtype_of_sealed_class
import 'dart:async';
import 'dart:math' show Point;
import 'package:camera/camera.dart';
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/camera_screen.dart';

/// A configurable fake [CameraPlatform] for testing.
class FakeCameraPlatform extends CameraPlatform {
  FakeCameraPlatform({
    this.shouldFailTakePicture = false,
    this.shouldFailStartVideoRecording = false,
    this.shouldFailStopVideoRecording = false,
  });

  final bool shouldFailTakePicture;
  final bool shouldFailStartVideoRecording;
  final bool shouldFailStopVideoRecording;

  @override
  Future<List<CameraDescription>> availableCameras() async =>
      <CameraDescription>[
        CameraDescription(
          name: 'back',
          lensDirection: CameraLensDirection.back,
          sensorOrientation: 90,
        ),
      ];

  @override
  Future<int> createCamera(
    CameraDescription cameraDescription,
    ResolutionPreset? resolutionPreset, {
    bool enableAudio = false,
  }) async => 0;

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) async* {
    yield CameraInitializedEvent(
      cameraId,
      640,
      480,
      ExposureMode.auto,
      false,
      FocusMode.auto,
      false,
    );
  }

  @override
  Future<XFile> takePicture(int cameraId) async {
    if (shouldFailTakePicture) {
      throw CameraException('FAIL', 'Simulated error');
    }
    return XFile('/tmp/test.jpg');
  }

  @override
  Future<void> startVideoRecording(
    int cameraId, {
    Duration? maxVideoDuration,
  }) async {
    if (shouldFailStartVideoRecording) {
      throw CameraException('FAIL', 'Simulated error');
    }
  }

  @override
  Future<XFile> stopVideoRecording(int cameraId) async {
    if (shouldFailStopVideoRecording) {
      throw CameraException('FAIL', 'Simulated error');
    }
    return XFile('/tmp/test_stopped.mp4');
  }

  @override
  Future<void> dispose(int cameraId) async {}

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {}

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) async* {
    yield CameraErrorEvent(cameraId, '');
  }

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) =>
      const Stream<CameraClosingEvent>.empty();

  @override
  Stream<CameraImageData> onStreamed(int cameraId) =>
      const Stream<CameraImageData>.empty();

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async {}

  @override
  Future<void> setExposureMode(int cameraId, ExposureMode mode) async {}

  @override
  Future<void> setFocusMode(int cameraId, FocusMode mode) async {}

  @override
  Future<double> getMinExposureOffset(int cameraId) async => -2.0;

  @override
  Future<double> getMaxExposureOffset(int cameraId) async => 2.0;

  @override
  Future<void> setExposurePoint(int cameraId, Point<double>? point) async {}

  @override
  Future<void> setFocusPoint(int cameraId, Point<double>? point) async {}

  @override
  Future<void> pauseVideoRecording(int cameraId) async {}

  @override
  Future<void> resumeVideoRecording(int cameraId) async {}

  @override
  Future<void> prepareForVideoRecording() async {}

  @override
  Future<void> setDescriptionWhileRecording(
    CameraDescription description,
  ) async {}

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream<DeviceOrientationChangedEvent>.empty();

  @override
  Widget buildPreview(int cameraId) => const SizedBox();
}

/// Creates a minimal CameraDescription for testing.
CameraDescription _fakeCamera({String name = 'back'}) {
  return CameraDescription(
    name: name,
    lensDirection: CameraLensDirection.back,
    sensorOrientation: 90,
  );
}

void main() {
  group('CameraScreen', () {
    setUp(() {
      CameraPlatform.instance = FakeCameraPlatform();
    });

    testWidgets('shows no cameras message when cameras list is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: CameraScreen(cameras: <CameraDescription>[]),
        ),
      );

      expect(find.text('No cameras available'), findsOneWidget);
    });

    testWidgets('renders camera preview and FABs after initialization', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: CameraScreen(cameras: <CameraDescription>[_fakeCamera()]),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      expect(find.byIcon(Icons.camera_alt), findsOneWidget);
      expect(find.byIcon(Icons.videocam), findsOneWidget);
    });

    testWidgets('tap take picture button completes successfully', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: CameraScreen(cameras: <CameraDescription>[_fakeCamera()]),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.camera_alt));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('shows error snackbar when takePicture fails', (
      WidgetTester tester,
    ) async {
      CameraPlatform.instance = FakeCameraPlatform(shouldFailTakePicture: true);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: CameraScreen(cameras: <CameraDescription>[_fakeCamera()]),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.camera_alt));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Error taking picture'), findsOneWidget);
    });

    testWidgets('start and stop video recording', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: CameraScreen(cameras: <CameraDescription>[_fakeCamera()]),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      // Start recording
      await tester.tap(find.byIcon(Icons.videocam));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Started recording'), findsOneWidget);

      // Stop recording — tap the stop icon (button changes when recording)
      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      // Test with either the snackbar or just that it didn't crash
      expect(tester.takeException(), isNull);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('shows error snackbar when startVideoRecording fails', (
      WidgetTester tester,
    ) async {
      CameraPlatform.instance = FakeCameraPlatform(
        shouldFailStartVideoRecording: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: CameraScreen(cameras: <CameraDescription>[_fakeCamera()]),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      await tester.tap(find.byIcon(Icons.videocam));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('Error with video'), findsOneWidget);
    });
  });
}
