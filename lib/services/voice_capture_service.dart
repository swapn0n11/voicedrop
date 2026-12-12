import 'dart:async';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

abstract class VoiceCaptureService {
  Future<bool> initialize({
    required void Function(String message) onError,
    required void Function(String status) onStatus,
  });

  Future<void> startListening({
    required void Function(String words, bool isFinal) onResult,
    required void Function(double normalizedLevel) onSoundLevel,
  });

  Future<void> stopListening();
  Future<void> cancelListening();
  bool get isListening;
}

class DeviceVoiceCaptureService implements VoiceCaptureService {
  DeviceVoiceCaptureService({SpeechToText? speech})
      : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  void Function(String message)? _onError;
  void Function(String status)? _onStatus;

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<bool> initialize({
    required void Function(String message) onError,
    required void Function(String status) onStatus,
  }) async {
    _onError = onError;
    _onStatus = onStatus;
    if (_initialized) return true;

    try {
      _initialized = await _speech.initialize(
        onError: _handleError,
        onStatus: _handleStatus,
      );
      return _initialized;
    } catch (_) {
      return false;
    }
  }

  void _handleError(SpeechRecognitionError error) {
    _onError?.call(error.errorMsg);
  }

  void _handleStatus(String status) {
    _onStatus?.call(status);
  }

  @override
  Future<void> startListening({
    required void Function(String words, bool isFinal) onResult,
    required void Function(double normalizedLevel) onSoundLevel,
  }) async {
    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      onSoundLevelChange: (double level) {
        // speech_to_text typically reports dB roughly between -2 and 10+ on Android/iOS.
        final normalized = ((level + 2.0) / 12.0).clamp(0.08, 1.0);
        onSoundLevel(normalized);
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  @override
  Future<void> cancelListening() async {
    if (_speech.isListening) {
      await _speech.cancel();
    }
  }
}
