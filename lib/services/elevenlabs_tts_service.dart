import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/app_settings.dart';

class ElevenLabsTtsService {
  Future<String> synthesizeToFile({
    required String text,
    required AppSettings settings,
  }) async {
    final apiKey = settings.elevenLabsApiKey.trim();
    if (apiKey.isEmpty) {
      throw Exception('ElevenLabs API key is empty');
    }

    final voiceId = settings.elevenLabsVoiceId.trim().isEmpty
        ? 'JBFqnCBsd6RMkjVDRZzb'
        : settings.elevenLabsVoiceId.trim();

    final uri = Uri.parse(
      'https://api.elevenlabs.io/v1/text-to-speech/$voiceId',
    );

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'audio/mpeg',
            'xi-api-key': apiKey,
          },
          body: jsonEncode({
            'text': text,
            'model_id': settings.elevenLabsModel,
            'voice_settings': {
              'stability': 0.5,
              'similarity_boost': 0.75,
              'speed': settings.speechSpeed.clamp(0.7, 1.2),
            },
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('ElevenLabs error: HTTP ${response.statusCode}');
    }

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/noxlens_eleven_${DateTime.now().millisecondsSinceEpoch}.mp3',
    );
    await file.writeAsBytes(response.bodyBytes, flush: true);
    return file.path;
  }
}
