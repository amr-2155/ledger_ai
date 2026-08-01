import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/errors/app_exceptions.dart';

/// Wraps the platform speech recognition engine.
///
/// The service manages the shared [SpeechToText] instance and exposes a
/// simple start / stop contract. Partial results are streamed to the UI so
/// the user sees their sentence live while talking.
class SpeechService {
  final SpeechToText _speech = SpeechToText();

  /// Whether a recognition session is active.
  bool get isListening => _speech.isListening;

  /// Whether the platform has speech recognition support.
  bool get isAvailable => _speech.isAvailable;

  /// Requests the microphone permission and initializes the engine.
  ///
  /// Returns true when recognition is ready to use.
  Future<bool> initialize() async {
    if (kIsWeb) return false;
    final status = await Permission.microphone.request();
    if (!status.isGranted) return false;
    return _speech.initialize();
  }

  /// Starts listening for speech.
  ///
  /// [onResult] is invoked continuously with partial results. The session is
  /// considered finished when a result arrives with `isFinal` set.
  Future<void> start({
    required void Function(String text, bool isFinal) onResult,
    String locale = 'en',
  }) async {
    if (!_speech.isAvailable) {
      throw const UnsupportedPlatformException('Speech recognition');
    }
    await _speech.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        localeId: locale,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  /// Stops listening and returns the final recognized words.
  Future<String> stop() async {
    await _speech.stop();
    return _speech.lastRecognizedWords;
  }

  /// Cancels the current session without producing a result.
  Future<void> cancel() => _speech.cancel();
}
