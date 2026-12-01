import 'package:speech_to_text/speech_to_text.dart';

/// Speech to text for the chat microphone (behind a setting). Faked in tests.
abstract class SpeechInput {
  /// False when the phone has no speech service or the farmer refused the microphone.
  Future<bool> start({required void Function(String words, bool done) onResult});
  Future<void> stop();
}

class DeviceSpeechInput implements SpeechInput {
  final _speech = SpeechToText();
  bool _ready = false;

  @override
  Future<bool> start({required void Function(String words, bool done) onResult}) async {
    _ready = _ready || await _speech.initialize();
    if (!_ready) return false;
    await _speech.listen(
      onResult: (r) => onResult(r.recognizedWords, r.finalResult),
      listenOptions: SpeechListenOptions(partialResults: true, cancelOnError: true),
    );
    return true;
  }

  @override
  Future<void> stop() => _speech.stop();
}
