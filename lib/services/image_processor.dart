import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart'; // exports XFile

/// Data structure for cropping parameters passed to the isolate.
class CropParams {
  CropParams({
    required this.path,
    required this.relX,
    required this.relY,
    required this.relW,
    required this.relH,
  });
  final String path;
  final double relX;
  final double relY;
  final double relW;
  final double relH;
}

/// Service to handle heavy image processing off the main thread.
class ImageProcessor {
  /// Crops an image using relative coordinates [0..1] and returns the path to the cropped file.
  ///
  /// This runs in a background isolate to maintain UI responsiveness and manage memory
  /// more effectively on older devices.
  Future<String> cropImage(
    String path,
    double relX,
    double relY,
    double relW,
    double relH,
  ) async {
    final CropParams params = CropParams(
      path: path,
      relX: relX,
      relY: relY,
      relW: relW,
      relH: relH,
    );

    return await compute(_executeCrop, params);
  }

  /// Internal isolate function for cropping.
  static Future<String> _executeCrop(CropParams params) async {
    final XFile xFile = XFile(params.path);
    final Uint8List bytes = await xFile.readAsBytes();

    img.Image? image = img.decodeImage(bytes);
    if (image == null) return params.path;

    // Handle orientation and crop
    image = img.bakeOrientation(image);

    final int x = (params.relX * image.width).toInt();
    final int y = (params.relY * image.height).toInt();
    final int w = (params.relW * image.width).toInt();
    final int h = (params.relH * image.height).toInt();

    final img.Image cropped = img.copyCrop(
      image,
      x: x,
      y: y,
      width: w,
      height: h,
    );

    // Memory clean up
    image = null;

    // Fix Filename Bug: Handle any extension correctly
    final String originalName = params.path.split('/').last.split('\\').last;
    final int dotIndex = originalName.lastIndexOf('.');

    String newName;
    if (dotIndex != -1) {
      final String nameWithoutExt = originalName.substring(0, dotIndex);
      final String ext = originalName.substring(dotIndex);
      newName = '${nameWithoutExt}_cropped$ext';
    } else {
      newName = '${originalName}_cropped';
    }

    final Uint8List croppedBytes = Uint8List.fromList(img.encodeJpg(cropped));

    if (kIsWeb) {
      // On web, we return the original path to avoid crashing native File calls.
      return params.path;
    } else {
      // Mobile/Desktop: save to temporary directory
      // Using '/' as a fallback for separator logic if somehow Platform isn't available
      final String separator = Platform.pathSeparator;
      final int lastSeparator = params.path.lastIndexOf(separator);

      String croppedPath;
      if (lastSeparator != -1) {
        final String dir = params.path.substring(0, lastSeparator);
        croppedPath = '$dir$separator$newName';
      } else {
        croppedPath = newName; // Fallback to current dir
      }

      await File(croppedPath).writeAsBytes(croppedBytes);
      return croppedPath;
    }
  }
}
