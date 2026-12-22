import 'inference_models.dart';
import '../detection_record.dart';

enum InferenceStatus {
  detected,
  needsReview,
  notDetected,
  modelUnavailable,
  failed,
  invalidImage,
}

class InferenceResult {
  const InferenceResult({
    required this.status,
    this.resinCode,
    this.rawOcrText,
    this.yoloConfidence,
    this.ocrConfidence,
    this.finalConfidence,
    this.modelVersion,
    this.message,
    this.detectionBounds = const [],
    this.imageWidth,
    this.imageHeight,
  });

  final InferenceStatus status;
  final int? resinCode;
  final String? rawOcrText;
  final double? yoloConfidence;
  final double? ocrConfidence;
  final double? finalConfidence;
  final String? modelVersion;
  final String? message;
  final List<NormalizedRect> detectionBounds;
  final int? imageWidth;
  final int? imageHeight;

  InferenceResult copyWith({
    List<NormalizedRect>? detectionBounds,
    int? imageWidth,
    int? imageHeight,
  }) => InferenceResult(
    status: status,
    resinCode: resinCode,
    rawOcrText: rawOcrText,
    yoloConfidence: yoloConfidence,
    ocrConfidence: ocrConfidence,
    finalConfidence: finalConfidence,
    modelVersion: modelVersion,
    message: message,
    detectionBounds: detectionBounds ?? this.detectionBounds,
    imageWidth: imageWidth ?? this.imageWidth,
    imageHeight: imageHeight ?? this.imageHeight,
  );

  ReviewStatus? get reviewStatus => switch (status) {
    InferenceStatus.detected => ReviewStatus.confirmed,
    InferenceStatus.needsReview => ReviewStatus.needsReview,
    InferenceStatus.notDetected => ReviewStatus.notDetected,
    InferenceStatus.modelUnavailable ||
    InferenceStatus.failed ||
    InferenceStatus.invalidImage => null,
  };
}
