import 'dart:io';

import 'package:image_picker/image_picker.dart';

import '../../../core/errors/app_exceptions.dart';

/// Picks receipt images from the device gallery or the built-in camera UI.
class MediaService {
  MediaService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Picks a single image from the gallery.
  Future<String> pickFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
      maxWidth: 2600,
      maxHeight: 2600,
    );
    if (file == null) throw const AppException('No image selected.');
    return file.path;
  }

  /// Captures a receipt photo using the platform camera app.
  Future<String> captureWithSystemCamera() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
      maxWidth: 2600,
      maxHeight: 2600,
    );
    if (file == null) throw const AppException('Capture cancelled.');
    return file.path;
  }

  /// Whether a temporary file exists at [path].
  static bool exists(String path) => File(path).existsSync();
}
