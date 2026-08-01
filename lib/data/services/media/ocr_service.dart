import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../../core/errors/app_exceptions.dart';

/// Extracts raw text from receipt images using Google ML Kit.
///
/// Supports Android and iOS. On other platforms an
/// [UnsupportedPlatformException] is thrown.
class OcrService {
  OcrService({TextRecognitionScript script = TextRecognitionScript.latin})
      : _recognizer = TextRecognizer(script: script);

  final TextRecognizer _recognizer;

  /// Recognizes text in the image at [imagePath] and returns it.
  Future<String> recognizeText(String imagePath) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      throw const UnsupportedPlatformException('Receipt scanning');
    }
    try {
      final input = InputImage.fromFilePath(imagePath);
      final result = await _recognizer.processImage(input);
      final text = result.text.trim();
      if (text.isEmpty) {
        throw const OcrException('No text was found in the image.');
      }
      return text;
    } on OcrException {
      rethrow;
    } on Exception catch (error) {
      throw OcrException('Could not read the receipt image.', cause: error);
    }
  }

  /// Releases the underlying native recognizer.
  void dispose() {
    _recognizer.close();
  }
}
