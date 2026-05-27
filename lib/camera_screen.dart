import 'dart:convert';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../services/app_localizations.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, required this.cameras});
  final List<CameraDescription> cameras;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  late CameraController _controller;
  Future<void>? _initializeControllerFuture;
  bool _isRecording = false;

  @override
  void initState() {
    super.initState();
    // Initialize the camera controller
    if (widget.cameras.isNotEmpty) {
      _controller = CameraController(
        widget.cameras.first, // Use the first available camera (usually rear)
        ResolutionPreset.high,
        enableAudio: true, // Audio enabled for video recording
      );
      _initializeControllerFuture = _controller.initialize();
    }
  }

  @override
  void dispose() {
    if (widget.cameras.isNotEmpty) {
      _controller.dispose();
    }
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_initializeControllerFuture == null) return;
    try {
      await _initializeControllerFuture;
      final XFile image = await _controller.takePicture();

      if (!mounted) return;

      if (kIsWeb) {
        // On web, XFile.path is just a filename — convert to a data URL
        final Uint8List bytes = await image.readAsBytes();
        if (!mounted) return;
        final String base64Str = base64Encode(bytes);
        final String dataUrl = 'data:image/png;base64,$base64Str';
        Navigator.of(context).pop(dataUrl);
      } else {
        // On native, the file path works directly
        Navigator.of(context).pop(image.path);
      }
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error taking picture: $e')));
    }
  }

  Future<void> _toggleVideoRecording() async {
    if (_initializeControllerFuture == null) return;
    try {
      if (_isRecording) {
        final XFile file = await _controller.stopVideoRecording();
        setState(() {
          _isRecording = false;
        });
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Video saved to ${file.path}')));
      } else {
        await _controller.startVideoRecording();
        setState(() {
          _isRecording = true;
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Started recording video...')),
        );
      }
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error with video recording: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cameras.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('camera'))),
        body: Center(child: Text(context.tr('noCamerasAvailable'))),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('camera'))),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            // If the Future is complete, display the preview.
            return Stack(
              children: <Widget>[
                Positioned.fill(child: CameraPreview(_controller)),
                if (_isRecording)
                  Positioned(
                    top: 20,
                    right: 20,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      width: 20,
                      height: 20,
                    ),
                  ),
              ],
            );
          } else {
            // Otherwise, display a loading indicator.
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: <Widget>[
          FloatingActionButton(
            heroTag: 'btn_photo',
            onPressed: _isRecording ? null : _takePicture,
            tooltip: context.tr('takePhoto'),
            backgroundColor: _isRecording ? Colors.grey : null,
            child: const Icon(Icons.camera_alt),
          ),
          FloatingActionButton(
            heroTag: 'btn_video',
            onPressed: _toggleVideoRecording,
            tooltip: _isRecording
                ? context.tr('stopRecording')
                : context.tr('startRecording'),
            backgroundColor: _isRecording ? Colors.red : null,
            child: Icon(_isRecording ? Icons.stop : Icons.videocam),
          ),
        ],
      ),
    );
  }
}
