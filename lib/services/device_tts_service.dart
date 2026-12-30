import 'package:flutter_tts/flutter_tts.dart';
import '../models/app_settings.dart';

class DeviceTtsService {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    await _tts.awaitSpeakCompletion(true);
    _initialized = true;
  }

  Future<void> speak({
    required String text,
    required AppSettings settings,
  }) async {
    await _ensureInit();
    final lang = settings.defaultLanguage == AppLanguage.hindi
        ? 'hi-IN'
        : 'en-US';
    await _tts.setLanguage(lang);
    await _tts.setSpeechRate((settings.speechSpeed * 0.5).clamp(0.25, 1.0));
    await _tts.setPitch(1.0);
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
  }
}
