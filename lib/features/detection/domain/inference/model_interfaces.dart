import 'inference_models.dart';
import 'inference_result.dart';

abstract interface class YoloDetector {
  bool get isReady;
  String get modelVersion;
  Future<List<YoloDetection>> detect(PreparedImage image);
}

abstract interface class OcrEngine {
  bool get isReady;
  String get modelVersion;
  Future<OcrObservation> recognize(PreparedImage image);
}

abstract interface class InferenceEngine {
  bool get isReady;
  Future<InferenceResult> infer(String imagePath);
}
