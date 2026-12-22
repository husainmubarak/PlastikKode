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
  });

  final InferenceStatus status;
  final int? resinCode;
  final String? rawOcrText;
  final double? yoloConfidence;
  final double? ocrConfidence;
  final double? finalConfidence;
  final String? modelVersion;
  final String? message;

  ReviewStatus? get reviewStatus => switch (status) {
    InferenceStatus.detected => ReviewStatus.confirmed,
    InferenceStatus.needsReview => ReviewStatus.needsReview,
    InferenceStatus.notDetected => ReviewStatus.notDetected,
    InferenceStatus.modelUnavailable ||
    InferenceStatus.failed ||
    InferenceStatus.invalidImage => null,
  };
}
