import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../domain/inference/inference_models.dart';
import '../domain/inference/model_interfaces.dart';

/// On-device Latin OCR adapter. Android's Latin model is bundled with ML Kit.
/// The recognized text is useful offline; confidence is only provided where
/// the native platform exposes it (currently Android).
class MobileOcrEngine implements OcrEngine {
  MobileOcrEngine({TextRecognizer? recognizer})
    : _recognizer =
          recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;
  bool _closed = false;

  @override
  // Android bundles ML Kit's Latin model. iOS currently needs
  // LatinOCRResources.bundle wired into the Runner target, which is not part
  // of this repository yet; don't advertise readiness there.
  bool get isReady => !_closed && Platform.isAndroid;

  @override
  String get modelVersion => 'google-ml-kit-text-recognition-v2-latin';

  @override
  Future<OcrObservation> recognize(PreparedImage image) async {
    if (!isReady) throw UnsupportedError('OCR hanya tersedia di Android/iOS.');
    final directory = await getTemporaryDirectory();
    final file = File(
      '${directory.path}${Platform.pathSeparator}${const Uuid().v4()}.png',
    );
    try {
      await file.writeAsBytes(image.bytes, flush: true);
      final result = await _recognizer.processImage(
        InputImage.fromFilePath(file.path),
      );
      final confidences = result.blocks
          .expand((block) => block.lines)
          .map((line) => line.confidence)
          .whereType<double>()
          .where(
            (confidence) =>
                confidence.isFinite && confidence >= 0 && confidence <= 1,
          )
          .toList();
      final confidence = confidences.isEmpty
          ? null
          : confidences.reduce((sum, value) => sum + value) /
                confidences.length;
      return OcrObservation(rawText: result.text, confidence: confidence);
    } finally {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException catch (error) {
        debugPrint('Could not remove temporary OCR image: $error');
      }
    }
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _recognizer.close();
  }
}
