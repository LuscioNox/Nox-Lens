import 'dart:io';
import 'dart:ui';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import '../models/app_settings.dart';
import '../models/ocr_text_block.dart';

class OcrScanResult {
  final List<OcrTextBlock> blocks;
  final Size imageSize;
  final String normalizedImagePath;

  const OcrScanResult({
    required this.blocks,
    required this.imageSize,
    required this.normalizedImagePath,
  });
}

class OcrService {
  Future<OcrScanResult> scanImage({
    required String imagePath,
    required AppLanguage preferredLanguage,
  }) async {
    // Normalize EXIF orientation so bounding boxes align 1:1 on screen
    final bytes = await File(imagePath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    String workingPath = imagePath;
    Size imageSize = const Size(1080, 1920);

    if (decoded != null) {
      final oriented = img.bakeOrientation(decoded);
      imageSize = Size(oriented.width.toDouble(), oriented.height.toDouble());
      final fixedFile = File('${imagePath}_oriented.jpg');
      await fixedFile.writeAsBytes(img.encodeJpg(oriented, quality: 92));
      workingPath = fixedFile.path;
    }

    final inputImage = InputImage.fromFilePath(workingPath);
    RecognizedText recognized;

    if (preferredLanguage == AppLanguage.hindi) {
      try {
        final devanagari = TextRecognizer(
          script: TextRecognitionScript.devanagiri,
        );
        recognized = await devanagari.processImage(inputImage);
        await devanagari.close();
        if (recognized.blocks.isEmpty) {
          recognized = await _runLatinOcr(inputImage);
        }
      } catch (_) {
        recognized = await _runLatinOcr(inputImage);
      }
    } else {
      recognized = await _runLatinOcr(inputImage);
    }

    final blocks = <OcrTextBlock>[];
    int idCounter = 0;

    for (final block in recognized.blocks) {
      for (final line in block.lines) {
        final clean = line.text.trim();
        if (clean.isEmpty) continue;
        blocks.add(
          OcrTextBlock(
            id: 'line_${idCounter++}',
            text: clean,
            boundingBox: line.boundingBox,
          ),
        );
      }
    }

    return OcrScanResult(
      blocks: blocks,
      imageSize: imageSize,
      normalizedImagePath: workingPath,
    );
  }

  Future<RecognizedText> _runLatinOcr(InputImage inputImage) async {
    final latin = TextRecognizer(script: TextRecognitionScript.latin);
    final result = await latin.processImage(inputImage);
    await latin.close();
    return result;
  }
}
