enum AiVoiceProvider {
  auto,
  gemini,
  elevenLabs,
  sarvam,
}

enum AppLanguage {
  english,
  hindi,
}

class AppSettings {
  final AppLanguage defaultLanguage;
  final AiVoiceProvider activeProvider;
  final double speechSpeed;

  // Google Gemini Settings
  final String geminiApiKey;
  final String geminiTtsModel;
  final String geminiVisionModel;
  final String geminiVoice;

  // ElevenLabs Settings
  final String elevenLabsApiKey;
  final String elevenLabsVoiceId;
  final String elevenLabsModel;

  // Sarvam AI Settings
  final String sarvamApiKey;
  final String sarvamModel;
  final String sarvamSpeaker;

  const AppSettings({
    this.defaultLanguage = AppLanguage.english,
    this.activeProvider = AiVoiceProvider.auto,
    this.speechSpeed = 1.0,
    this.geminiApiKey = '',
    this.geminiTtsModel = 'gemini-3.8-flash-tts',
    this.geminiVisionModel = 'gemini-3.8-flash',
    this.geminiVoice = 'Kore',
    this.elevenLabsApiKey = '',
    this.elevenLabsVoiceId = 'JBFqnCBsd6RMkjVDRZzb',
    this.elevenLabsModel = 'eleven_flash_v2_5',
    this.sarvamApiKey = '',
    this.sarvamModel = 'bulbul:v4-flash',
    this.sarvamSpeaker = 'simran_en_customer',
  });

  bool get hasAnyApiKey =>
      geminiApiKey.trim().isNotEmpty ||
      elevenLabsApiKey.trim().isNotEmpty ||
      sarvamApiKey.trim().isNotEmpty;

  AppSettings copyWith({
    AppLanguage? defaultLanguage,
    AiVoiceProvider? activeProvider,
    double? speechSpeed,
    String? geminiApiKey,
    String? geminiTtsModel,
    String? geminiVisionModel,
    String? geminiVoice,
    String? elevenLabsApiKey,
    String? elevenLabsVoiceId,
    String? elevenLabsModel,
    String? sarvamApiKey,
    String? sarvamModel,
    String? sarvamSpeaker,
  }) {
    return AppSettings(
      defaultLanguage: defaultLanguage ?? this.defaultLanguage,
      activeProvider: activeProvider ?? this.activeProvider,
      speechSpeed: speechSpeed ?? this.speechSpeed,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      geminiTtsModel: geminiTtsModel ?? this.geminiTtsModel,
      geminiVisionModel: geminiVisionModel ?? this.geminiVisionModel,
      geminiVoice: geminiVoice ?? this.geminiVoice,
      elevenLabsApiKey: elevenLabsApiKey ?? this.elevenLabsApiKey,
      elevenLabsVoiceId: elevenLabsVoiceId ?? this.elevenLabsVoiceId,
      elevenLabsModel: elevenLabsModel ?? this.elevenLabsModel,
      sarvamApiKey: sarvamApiKey ?? this.sarvamApiKey,
      sarvamModel: sarvamModel ?? this.sarvamModel,
      sarvamSpeaker: sarvamSpeaker ?? this.sarvamSpeaker,
    );
  }
}
