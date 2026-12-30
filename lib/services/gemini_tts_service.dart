import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/app_settings.dart';

class GeminiTtsService {
  Future<String> synthesizeToFile({
    required String text,
    required AppSettings settings,
  }) async {
    final apiKey = settings.geminiApiKey.trim();
    if (apiKey.isEmpty) {
      throw Exception('Gemini API key is empty');
    }

    final langStyle = settings.defaultLanguage == AppLanguage.hindi
        ? 'clear natural Hindi pronunciation'
        : 'clear natural English pronunciation';

    final speedStyle = settings.speechSpeed <= 0.8
        ? 'spoken slowly and deliberately'
        : (settings.speechSpeed >= 1.2
            ? 'spoken briskly and clearly'
            : 'spoken at a natural conversational pace');

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/${settings.geminiTtsModel}:generateContent',
    );

    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: jsonEncode({
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {
                    'text': text,
                    'speechMetadata': {
                      'style': 'Pronounce with $langStyle, $speedStyle.',
                    },
                  }
                ],
              }
            ],
            'generationConfig': {
              'responseModalities': ['AUDIO'],
              'speechConfig': {
                'voiceConfig': {
                  'voice': settings.geminiVoice,
                },
              },
            },
          }),
        )
        .timeout(const Duration(seconds: 20));

    final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = jsonBody['error']?['message'] ?? 'HTTP ${response.statusCode}';
      throw Exception('Gemini TTS error: $msg');
    }

    final candidates = jsonBody['candidates'] as List<dynamic>?;
    final parts = candidates?.firstOrNull?['content']?['parts'] as List<dynamic>?;
    Map<String, dynamic>? inlineData;

    if (parts != null) {
      for (final p in parts) {
        if (p is Map<String, dynamic> && p['inlineData'] != null) {
          inlineData = p['inlineData'] as Map<String, dynamic>;
          break;
        }
      }
    }

    if (inlineData == null || inlineData['data'] == null) {
      throw Exception('Gemini returned no audio data');
    }

    final base64Audio = inlineData['data'] as String;
    final mimeType = (inlineData['mimeType'] as String? ?? 'audio/wav').toLowerCase();
    final rawBytes = base64Decode(base64Audio);

    final Uint8List finalBytes =
        (mimeType.contains('l16') || mimeType.contains('pcm'))
            ? _wrapPcmWithWavHeader(rawBytes, 24000)
            : rawBytes;

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/noxlens_gemini_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    await file.writeAsBytes(finalBytes, flush: true);
    return file.path;
  }

  Uint8List _wrapPcmWithWavHeader(Uint8List pcmBytes, int sampleRate) {
    final pcmLength = pcmBytes.length;
    final byteData = ByteData(44 + pcmLength);

    void writeAscii(int offset, String str) {
      for (int i = 0; i < str.length; i++) {
        byteData.setUint8(offset + i, str.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    byteData.setUint32(4, 36 + pcmLength, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    byteData.setUint32(16, 16, Endian.little);
    byteData.setUint16(20, 1, Endian.little);
    byteData.setUint16(22, 1, Endian.little);
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * 2, Endian.little);
    byteData.setUint16(32, 2, Endian.little);
    byteData.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    byteData.setUint32(40, pcmLength, Endian.little);

    final result = byteData.buffer.asUint8List();
    result.setRange(44, 44 + pcmLength, pcmBytes);
    return result;
  }
}
