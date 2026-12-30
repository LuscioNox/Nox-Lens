import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/app_settings.dart';

class TranslationService {
  Future<String> translate({
    required String text,
    required AppLanguage targetLanguage,
    required AppSettings settings,
  }) async {
    final targetName =
        targetLanguage == AppLanguage.hindi ? 'Hindi' : 'English';

    // 1. Try Gemini Vision/Text API if available
    if (settings.geminiApiKey.trim().isNotEmpty) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/${settings.geminiVisionModel}:generateContent',
      );

      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': settings.geminiApiKey.trim(),
            },
            body: jsonEncode({
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {
                      'text':
                          'Translate the following text to natural $targetName. Return only the translated text with no extra explanation:\n\n$text',
                    }
                  ],
                }
              ],
            }),
          )
          .timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final out = data['candidates']?[0]?['content']?['parts']?[0]?['text'];
        if (out is String && out.trim().isNotEmpty) {
          return out.trim();
        }
      }
    }

    // 2. Try Sarvam Translate API if available
    if (settings.sarvamApiKey.trim().isNotEmpty) {
      final uri = Uri.parse('https://api.sarvam.ai/translate');
      final targetCode =
          targetLanguage == AppLanguage.hindi ? 'hi-IN' : 'en-IN';
      final sourceCode =
          targetLanguage == AppLanguage.hindi ? 'en-IN' : 'hi-IN';

      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'api-subscription-key': settings.sarvamApiKey.trim(),
            },
            body: jsonEncode({
              'input': text,
              'source_language_code': sourceCode,
              'target_language_code': targetCode,
              'model': 'mayura:v1',
            }),
          )
          .timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final out = data['translated_text'];
        if (out is String && out.trim().isNotEmpty) {
          return out.trim();
        }
      }
    }

    throw Exception(
      'Add a Gemini or Sarvam API key in Menu -> API Settings to translate.',
    );
  }
}
