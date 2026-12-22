import 'dart:io';

import 'inference/inference_result.dart';

enum InferenceAvailability { ready, modelMissing }

/// Milestone 2 deliberately reports model availability without fabricating
/// a resin prediction. A real implementation will live behind this contract.
abstract interface class DetectionEngine {
  InferenceAvailability get availability;
  Future<InferenceResult> infer(File image);
}

class UnavailableDetectionEngine implements DetectionEngine {
  const UnavailableDetectionEngine();
  @override
  InferenceAvailability get availability => InferenceAvailability.modelMissing;

  @override
  Future<InferenceResult> infer(File image) async => const InferenceResult(
    status: InferenceStatus.modelUnavailable,
    message: 'Model YOLO dan OCR belum tersedia pada build ini.',
  );
}
