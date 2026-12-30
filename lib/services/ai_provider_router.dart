import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import '../models/app_settings.dart';
import 'device_tts_service.dart';
import 'elevenlabs_tts_service.dart';
import 'gemini_tts_service.dart';
import 'sarvam_tts_service.dart';

class SpeakResult {
  final String engineUsed;
  final bool usedFallback;
  final String? notice;

  const SpeakResult({
    required this.engineUsed,
    this.usedFallback = false,
    this.notice,
  });
}

class AiProviderRouter {
  final GeminiTtsService _gemini = GeminiTtsService();
  final ElevenLabsTtsService _elevenLabs = ElevenLabsTtsService();
  final SarvamTtsService _sarvam = SarvamTtsService();
  final DeviceTtsService _deviceTts = DeviceTtsService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  StreamSubscription<void>? _completeSub;
  String? _lastTempFile;

  Future<SpeakResult> speak({
    required String text,
    required AppSettings settings,
    required void Function(bool isSpeaking) onSpeakingChanged,
  }) async {
    await stop();

    final providersToTry = _buildProviderOrder(settings);
    String? lastError;

    for (final provider in providersToTry) {
      try {
        String filePath;
        String label;

        switch (provider) {
          case AiVoiceProvider.gemini:
            filePath = await _gemini.synthesizeToFile(
              text: text,
              settings: settings,
            );
            label = 'Gemini AI';
            break;
          case AiVoiceProvider.sarvam:
            filePath = await _sarvam.synthesizeToFile(
              text: text,
              settings: settings,
            );
            label = 'Sarvam AI';
            break;
          case AiVoiceProvider.elevenLabs:
            filePath = await _elevenLabs.synthesizeToFile(
              text: text,
              settings: settings,
            );
            label = 'ElevenLabs AI';
            break;
          case AiVoiceProvider.auto:
            continue;
        }

        _lastTempFile = filePath;
        onSpeakingChanged(true);

        _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
          onSpeakingChanged(false);
          _cleanupTempFile();
        });

        await _audioPlayer.play(DeviceFileSource(filePath));
        return SpeakResult(engineUsed: label);
      } catch (e) {
        lastError = e.toString().replaceFirst('Exception: ', '');
      }
    }

    // Offline / Fallback Device TTS
    onSpeakingChanged(true);
    try {
      await _deviceTts.speak(text: text, settings: settings);
    } finally {
      onSpeakingChanged(false);
    }

    return SpeakResult(
      engineUsed: 'Offline Voice',
      usedFallback: true,
      notice: lastError != null
          ? 'API issue ($lastError) — switched to Offline Voice'
          : (settings.hasAnyApiKey
              ? 'Switched to Offline Voice'
              : null),
    );
  }

  List<AiVoiceProvider> _buildProviderOrder(AppSettings settings) {
    final hasGemini = settings.geminiApiKey.trim().isNotEmpty;
    final hasSarvam = settings.sarvamApiKey.trim().isNotEmpty;
    final hasEleven = settings.elevenLabsApiKey.trim().isNotEmpty;

    if (settings.activeProvider == AiVoiceProvider.auto) {
      final list = <AiVoiceProvider>[];
      if (hasGemini) list.add(AiVoiceProvider.gemini);
      if (hasSarvam) list.add(AiVoiceProvider.sarvam);
      if (hasEleven) list.add(AiVoiceProvider.elevenLabs);
      return list;
    }

    switch (settings.activeProvider) {
      case AiVoiceProvider.gemini:
        return hasGemini ? [AiVoiceProvider.gemini] : [];
      case AiVoiceProvider.sarvam:
        return hasSarvam ? [AiVoiceProvider.sarvam] : [];
      case AiVoiceProvider.elevenLabs:
        return hasEleven ? [AiVoiceProvider.elevenLabs] : [];
      case AiVoiceProvider.auto:
        return [];
    }
  }

  Future<void> stop() async {
    await _completeSub?.cancel();
    _completeSub = null;
    await _audioPlayer.stop();
    await _deviceTts.stop();
    _cleanupTempFile();
  }

  void _cleanupTempFile() {
    if (_lastTempFile != null) {
      final file = File(_lastTempFile!);
      if (file.existsSync()) {
        try {
          file.deleteSync();
        } catch (_) {}
      }
      _lastTempFile = null;
    }
  }

  void dispose() {
    _completeSub?.cancel();
    _audioPlayer.dispose();
  }
}
