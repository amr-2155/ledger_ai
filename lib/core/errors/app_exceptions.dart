/// Base class for all app-level exceptions.
class AppException implements Exception {
  const AppException(this.message, {this.cause});

  /// Human readable message.
  final String message;

  /// The underlying error, when available.
  final Object? cause;

  @override
  String toString() => message;
}

/// Thrown when the Gemini API key is not configured.
class GeminiKeyMissingException extends AppException {
  const GeminiKeyMissingException()
      : super('The Gemini API key is missing. Add it in Settings.');
}

/// Thrown when the Gemini API request fails or returns unusable data.
class GeminiException extends AppException {
  const GeminiException(super.message, {super.cause});
}

/// Thrown when an image can not be read for OCR.
class OcrException extends AppException {
  const OcrException(super.message, {super.cause});
}

/// Thrown when the platform does not support the requested capability.
class UnsupportedPlatformException extends AppException {
  const UnsupportedPlatformException(String capability)
      : super('$capability is not supported on this platform.');
}

/// Thrown when a backup file is malformed.
class BackupException extends AppException {
  const BackupException(super.message, {super.cause});
}

/// Thrown when the export could not be generated.
class ExportException extends AppException {
  const ExportException(super.message, {super.cause});
}
