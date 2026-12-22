enum InferenceAvailability { ready, modelMissing }

/// Milestone 2 deliberately reports model availability without fabricating
/// a resin prediction. A real implementation will live behind this contract.
abstract interface class DetectionEngine {
  InferenceAvailability get availability;
}

class UnavailableDetectionEngine implements DetectionEngine {
  const UnavailableDetectionEngine();
  @override
  InferenceAvailability get availability => InferenceAvailability.modelMissing;
}
