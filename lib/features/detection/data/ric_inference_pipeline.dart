import 'dart:io';

import '../domain/inference_availability.dart';
import '../domain/inference/inference_decision.dart';
import '../domain/inference/inference_models.dart';
import '../domain/inference/inference_result.dart';
import '../domain/inference/model_interfaces.dart';
import '../domain/inference/resin_code_resolver.dart';
import 'image_preprocessor.dart';

class RicInferencePipeline implements DetectionEngine {
  const RicInferencePipeline({
    required this.preprocessor,
    required this.roiExtractor,
    required this.detector,
    required this.ocr,
    this.resolver = const DefaultResinCodeResolver(),
    this.decision = const InferenceDecision(),
    this.requireManualConfirmation = false,
  });

  final ImagePreprocessor preprocessor;
  final RoiExtractor roiExtractor;
  final YoloDetector detector;
  final OcrEngine ocr;
  final ResinCodeResolver resolver;
  final InferenceDecision decision;
  final bool requireManualConfirmation;

  @override
  InferenceAvailability get availability => detector.isReady && ocr.isReady
      ? InferenceAvailability.ready
      : InferenceAvailability.modelMissing;

  @override
  Future<InferenceResult> infer(File image) async {
    if (availability != InferenceAvailability.ready) {
      return const InferenceResult(
        status: InferenceStatus.modelUnavailable,
        message: 'Model YOLO dan OCR belum tersedia pada build ini.',
      );
    }
    final version = 'yolo:${detector.modelVersion};ocr:${ocr.modelVersion}';
    try {
      final prepared = await preprocessor.prepare(image);
      final detections = await detector.detect(prepared);
      if (detections.any(
        (detection) =>
            !detection.bounds.isValid ||
            !detection.confidence.isFinite ||
            detection.confidence < 0 ||
            detection.confidence > 1,
      )) {
        return InferenceResult(
          status: InferenceStatus.failed,
          modelVersion: version,
          message: 'Detector mengembalikan koordinat atau confidence yang tidak valid.',
        );
      }
      final observations = <OcrObservation>[];
      for (final detection in detections) {
        final roi = await roiExtractor.extract(prepared, detection.bounds);
        observations.add(await ocr.recognize(roi));
      }
      if (observations.any(
        (result) =>
            result.confidence != null &&
            (!result.confidence!.isFinite ||
                result.confidence! < 0 ||
                result.confidence! > 1),
      )) {
        return InferenceResult(
          status: InferenceStatus.failed,
          modelVersion: version,
          message: 'OCR mengembalikan confidence yang tidak valid.',
        );
      }
      final rawText = observations
          .map((result) => result.rawText.trim())
          .where((text) => text.isNotEmpty)
          .join(' | ');
      final confidences = observations
          .map((item) => item.confidence)
          .whereType<double>()
          .toList();
      final confidence = confidences.isEmpty
          ? null
          : confidences.reduce((a, b) => a < b ? a : b);
      final result = decision
          .decide(
            detections: detections,
            ocr: resolver.resolve(rawText),
            ocrConfidence: confidence,
            modelVersion: version,
          )
          .copyWith(
            detectionBounds: detections.map((item) => item.bounds).toList(),
            imageWidth: prepared.width,
            imageHeight: prepared.height,
          );
      if (requireManualConfirmation &&
          result.status == InferenceStatus.detected) {
        return InferenceResult(
          status: InferenceStatus.needsReview,
          resinCode: result.resinCode,
          rawOcrText: result.rawOcrText,
          yoloConfidence: result.yoloConfidence,
          ocrConfidence: result.ocrConfidence,
          modelVersion: result.modelVersion,
          message: 'Kandidat kode terdeteksi. Konfirmasi manual diperlukan untuk model eksperimental.',
          detectionBounds: result.detectionBounds,
          imageWidth: result.imageWidth,
          imageHeight: result.imageHeight,
        );
      }
      return result;
    } on ImagePreprocessingException catch (error) {
      return InferenceResult(
        status: InferenceStatus.invalidImage,
        modelVersion: version,
        message: error.message,
      );
    } catch (_) {
      return InferenceResult(
        status: InferenceStatus.failed,
        modelVersion: version,
        message: 'Pipeline inferensi gagal. Coba foto lain atau periksa model.',
      );
    }
  }
}
