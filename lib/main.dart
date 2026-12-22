import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/detection/data/image_preprocessor.dart';
import 'features/detection/data/local_database.dart';
import 'features/detection/data/mobile_ocr_engine.dart';
import 'features/detection/data/onnx_yolo_detector.dart';
import 'features/detection/data/ric_inference_pipeline.dart';
import 'features/detection/data/sqlite_detection_repository.dart';
import 'features/detection/domain/inference/inference_decision.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final local = await LocalDatabase.open();
    final detector = OnnxYoloDetector(minimumConfidence: .8);
    try {
      await detector.initialize();
    } catch (_) {
      // Keep the app usable with an explicit modelUnavailable result.
    }
    final pipeline = RicInferencePipeline(
      preprocessor: const ImagePreprocessor(),
      roiExtractor: const RoiExtractor(),
      detector: detector,
      ocr: MobileOcrEngine(),
      requireManualConfirmation: true,
      decision: const InferenceDecision(
        thresholds: InferenceThresholds(minimumYolo: .8, minimumOcr: .6),
      ),
    );
    runApp(
      PlastikKodeApp(
        detectionRepository: SqliteDetectionRepository(local.database),
        resinCatalogRepository: SqliteResinCatalogRepository(local.database),
        detectionEngine: pipeline,
      ),
    );
  } catch (_) {
    runApp(
      const PlastikKodeApp(
        startupError: 'Penyimpanan lokal tidak dapat dibuka.',
      ),
    );
  }
}
