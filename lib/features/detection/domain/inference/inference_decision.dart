import '../../../resin_catalog/domain/resin_type.dart';
import 'inference_models.dart';
import 'inference_result.dart';
import 'resin_code_resolver.dart';

class InferenceThresholds {
  const InferenceThresholds({this.minimumYolo = .55, this.minimumOcr = .60});
  final double minimumYolo;
  final double minimumOcr;
}

class InferenceDecision {
  const InferenceDecision({this.thresholds = const InferenceThresholds()});
  final InferenceThresholds thresholds;

  InferenceResult decide({
    required List<YoloDetection> detections,
    required ResinCodeResolution ocr,
    required double? ocrConfidence,
    required String modelVersion,
  }) {
    if (detections.isEmpty) {
      return InferenceResult(
        status: InferenceStatus.notDetected,
        rawOcrText: ocr.rawText.isEmpty ? null : ocr.rawText,
        ocrConfidence: ocrConfidence,
        modelVersion: modelVersion,
        message: 'Simbol RIC tidak terdeteksi.',
      );
    }
    final yoloConfidence = detections
        .map((d) => d.confidence)
        .reduce((a, b) => a < b ? a : b);
    final yoloCodes = detections
        .map(
          (d) =>
              const DefaultResinCodeResolver().resolve(d.label).candidateCodes,
        )
        .expand((codes) => codes)
        .toSet();
    InferenceResult needsReview(String reason) => InferenceResult(
      status: InferenceStatus.needsReview,
      resinCode: ocr.uniqueCode,
      rawOcrText: ocr.rawText,
      yoloConfidence: yoloConfidence,
      ocrConfidence: ocrConfidence,
      modelVersion: modelVersion,
      message: reason,
    );

    if (detections.length != 1) {
      return needsReview('Lebih dari satu area RIC terdeteksi.');
    }
    if (ocr.isAmbiguous) {
      return needsReview('OCR membaca lebih dari satu kode.');
    }
    if (ocr.uniqueCode == null) {
      return needsReview('Teks pada simbol RIC belum terbaca dengan jelas.');
    }
    if (yoloCodes.length > 1) {
      return needsReview('Kelas YOLO memberi lebih dari satu kode.');
    }
    if (yoloCodes.isNotEmpty && !yoloCodes.contains(ocr.uniqueCode)) {
      return needsReview('Kelas YOLO dan teks OCR tidak sesuai.');
    }
    if (yoloConfidence < thresholds.minimumYolo ||
        ocrConfidence == null ||
        ocrConfidence < thresholds.minimumOcr) {
      return needsReview(
        'Confidence model berada di bawah ambang yang ditentukan.',
      );
    }

    final code = ocr.uniqueCode!;
    if (!resinCatalog.any((resin) => resin.code == code)) {
      return needsReview('Kode di luar katalog RIC.');
    }
    return InferenceResult(
      status: InferenceStatus.detected,
      resinCode: code,
      rawOcrText: ocr.rawText,
      yoloConfidence: yoloConfidence,
      ocrConfidence: ocrConfidence,
      finalConfidence: yoloConfidence < ocrConfidence
          ? yoloConfidence
          : ocrConfidence,
      modelVersion: modelVersion,
      message: 'YOLO dan OCR mendukung satu kode resin.',
    );
  }
}
