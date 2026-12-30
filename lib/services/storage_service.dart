import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';

class StorageService {
  static const _kHistory = 'noxlens_history';
  static const _kDefaultLang = 'noxlens_default_lang';
  static const _kActiveProvider = 'noxlens_active_provider';
  static const _kSpeed = 'noxlens_speed';

  static const _kGeminiKey = 'noxlens_gemini_key';
  static const _kGeminiTtsModel = 'noxlens_gemini_tts_model';
  static const _kGeminiVisionModel = 'noxlens_gemini_vision_model';
  static const _kGeminiVoice = 'noxlens_gemini_voice';

  static const _kElevenKey = 'noxlens_eleven_key';
  static const _kElevenVoiceId = 'noxlens_eleven_voice';
  static const _kElevenModel = 'noxlens_eleven_model';

  static const _kSarvamKey = 'noxlens_sarvam_key';
  static const _kSarvamModel = 'noxlens_sarvam_model';
  static const _kSarvamSpeaker = 'noxlens_sarvam_speaker';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    final langIndex = prefs.getInt(_kDefaultLang) ?? 0;
    final providerIndex = prefs.getInt(_kActiveProvider) ?? 0;

    return AppSettings(
      defaultLanguage: AppLanguage.values[
          langIndex.clamp(0, AppLanguage.values.length - 1)],
      activeProvider: AiVoiceProvider.values[
          providerIndex.clamp(0, AiVoiceProvider.values.length - 1)],
      speechSpeed: prefs.getDouble(_kSpeed) ?? 1.0,
      geminiApiKey: prefs.getString(_kGeminiKey) ?? '',
      geminiTtsModel:
          prefs.getString(_kGeminiTtsModel) ?? 'gemini-3.8-flash-tts',
      geminiVisionModel:
          prefs.getString(_kGeminiVisionModel) ?? 'gemini-3.8-flash',
      geminiVoice: prefs.getString(_kGeminiVoice) ?? 'Kore',
      elevenLabsApiKey: prefs.getString(_kElevenKey) ?? '',
      elevenLabsVoiceId:
          prefs.getString(_kElevenVoiceId) ?? 'JBFqnCBsd6RMkjVDRZzb',
      elevenLabsModel:
          prefs.getString(_kElevenModel) ?? 'eleven_flash_v2_5',
      sarvamApiKey: prefs.getString(_kSarvamKey) ?? '',
      sarvamModel: prefs.getString(_kSarvamModel) ?? 'bulbul:v4-flash',
      sarvamSpeaker:
          prefs.getString(_kSarvamSpeaker) ?? 'simran_en_customer',
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kDefaultLang, settings.defaultLanguage.index);
    await prefs.setInt(_kActiveProvider, settings.activeProvider.index);
    await prefs.setDouble(_kSpeed, settings.speechSpeed);

    await prefs.setString(_kGeminiKey, settings.geminiApiKey);
    await prefs.setString(_kGeminiTtsModel, settings.geminiTtsModel);
    await prefs.setString(_kGeminiVisionModel, settings.geminiVisionModel);
    await prefs.setString(_kGeminiVoice, settings.geminiVoice);

    await prefs.setString(_kElevenKey, settings.elevenLabsApiKey);
    await prefs.setString(_kElevenVoiceId, settings.elevenLabsVoiceId);
    await prefs.setString(_kElevenModel, settings.elevenLabsModel);

    await prefs.setString(_kSarvamKey, settings.sarvamApiKey);
    await prefs.setString(_kSarvamModel, settings.sarvamModel);
    await prefs.setString(_kSarvamSpeaker, settings.sarvamSpeaker);
  }

  Future<List<String>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kHistory) ?? [];
  }

  Future<List<String>> addHistoryWord(String word) async {
    final trimmed = word.trim();
    if (trimmed.isEmpty) return loadHistory();

    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kHistory) ?? [];
    list.removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase());
    list.insert(0, trimmed);
    if (list.length > 50) {
      list.removeRange(50, list.length);
    }
    await prefs.setStringList(_kHistory, list);
    return list;
  }

  Future<List<String>> removeHistoryWord(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kHistory) ?? [];
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
      await prefs.setStringList(_kHistory, list);
    }
    return list;
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHistory);
  }
}
