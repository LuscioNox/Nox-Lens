import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/app_settings.dart';

class SarvamTtsService {
  Future<String> synthesizeToFile({
    required String text,
    required AppSettings settings,
  }) async {
    final apiKey = settings.sarvamApiKey.trim();
    if (apiKey.isEmpty) {
      throw Exception('Sarvam API key is empty');
    }

    final targetLang =
        settings.defaultLanguage == AppLanguage.hindi ? 'hi-IN' : 'en-IN';

    final uri = Uri.parse('https://api.sarvam.ai/text-to-speech');

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'api-subscription-key': apiKey,
          },
          body: jsonEncode({
            'text': text,
            'target_language_code': targetLang,
            'model': settings.sarvamModel,
            'speaker': settings.sarvamSpeaker,
            'pace': settings.speechSpeed.clamp(0.5, 2.0),
            'speech_sample_rate': 24000,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = jsonBody['message'] ?? jsonBody['detail'] ?? 'HTTP ${response.statusCode}';
      throw Exception('Sarvam TTS error: $msg');
    }

    final audios = jsonBody['audios'] as List<dynamic>?;
    if (audios == null || audios.isEmpty) {
      throw Exception('Sarvam returned no audio');
    }

    final bytes = base64Decode(audios.first as String);
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/noxlens_sarvam_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
