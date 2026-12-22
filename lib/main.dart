import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/app_config.dart';
import 'features/detection/data/image_preprocessor.dart';
import 'features/detection/data/local_database.dart';
import 'features/detection/data/mobile_ocr_engine.dart';
import 'features/detection/data/onnx_yolo_detector.dart';
import 'features/detection/data/ric_inference_pipeline.dart';
import 'features/detection/data/sqlite_detection_repository.dart';
import 'features/detection/domain/inference/inference_decision.dart';
import 'features/sync/data/cloud_sync_service.dart';
import 'features/sync/data/sqlite_sync_store.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final local = await LocalDatabase.open();
    final detector = OnnxYoloDetector(minimumConfidence: .8);
    try {
      await detector.initialize();
    } catch (error, stackTrace) {
      debugPrint('PlastikKode YOLO initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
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
    SupabaseClient? cloudClient;
    if (AppConfig.supabaseUrl.isNotEmpty &&
        AppConfig.supabasePublishableKey.isNotEmpty) {
      try {
        await Supabase.initialize(
          url: AppConfig.supabaseUrl,
          publishableKey: AppConfig.supabasePublishableKey,
        );
        cloudClient = Supabase.instance.client;
      } catch (error, stackTrace) {
        debugPrint('PlastikKode Supabase initialization failed: $error');
        debugPrintStack(stackTrace: stackTrace);
        // Supabase remains an optional feature; local records stay available.
      }
    } else {
      debugPrint(
        'PlastikKode Supabase defines missing: '
        'url=${AppConfig.supabaseUrl.isNotEmpty}, key=${AppConfig.supabasePublishableKey.isNotEmpty}',
      );
    }
    final syncService = CloudSyncService(
      store: SqliteSyncStore(local.database),
      client: cloudClient,
    );
    try {
      await syncService.initialize();
    } catch (_) {
      // Failure to initialize cloud settings must not block offline use.
    }
    runApp(
      PlastikKodeApp(
        detectionRepository: SqliteDetectionRepository(
          local.database,
          activeOwnerId: () => syncService.user?.id,
        ),
        resinCatalogRepository: SqliteResinCatalogRepository(local.database),
        detectionEngine: pipeline,
        syncService: syncService,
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
