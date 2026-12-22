import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plastikkode/features/detection/data/image_preprocessor.dart';
import 'package:plastikkode/features/detection/data/ric_inference_pipeline.dart';
import 'package:plastikkode/features/detection/domain/inference/inference_decision.dart';
import 'package:plastikkode/features/detection/domain/inference/inference_models.dart';
import 'package:plastikkode/features/detection/domain/inference/inference_result.dart';
import 'package:plastikkode/features/detection/domain/inference/model_interfaces.dart';
import 'package:plastikkode/features/detection/domain/inference/resin_code_resolver.dart';

void main() {
  const resolver = DefaultResinCodeResolver();
  const decision = InferenceDecision();
  const box = NormalizedRect(left: .2, top: .2, right: .8, bottom: .8);

  test(
    'resolver maps resin abbreviations and keeps conflicting codes ambiguous',
    () {
      expect(resolver.resolve('PETE').uniqueCode, 1);
      expect(resolver.resolve('HDPE').uniqueCode, 2);
      expect(resolver.resolve('PVC / V').uniqueCode, 3);
      expect(resolver.resolve('LDPE').uniqueCode, 4);
      expect(resolver.resolve('PP').uniqueCode, 5);
      expect(resolver.resolve('PS').uniqueCode, 6);
      expect(resolver.resolve('OTHER').uniqueCode, 7);
      expect(resolver.resolve('PET bottle 2 HDPE').candidateCodes, {1, 2});
    },
  );

  test('generic YOLO and strong OCR can agree on a valid code', () {
    final result = decision.decide(
      detections: const [
        YoloDetection(label: 'ric_logo', confidence: .92, bounds: box),
      ],
      ocr: resolver.resolve('PETE 1'),
      ocrConfidence: .81,
      modelVersion: 'yolo:test;ocr:test',
    );
    expect(result.status, InferenceStatus.detected);
    expect(result.resinCode, 1);
    expect(result.finalConfidence, .81);
  });

  test('experimental integrated model keeps even matching YOLO and OCR as a review candidate', () async {
    final directory = await Directory.systemTemp.createTemp(
      'plastikkode_review_',
    );
    addTearDown(() => directory.delete(recursive: true));
    final path = '${directory.path}${Platform.pathSeparator}input.png';
    await File(path)
        .writeAsBytes(img.encodePng(img.Image(width: 80, height: 80)));
    final pipeline = RicInferencePipeline(
      preprocessor: const ImagePreprocessor(),
      roiExtractor: const RoiExtractor(),
      detector: _FixedDetector(),
      ocr: _FixedOcr(),
      requireManualConfirmation: true,
      decision: const InferenceDecision(
        thresholds: InferenceThresholds(minimumYolo: .8, minimumOcr: .6),
      ),
    );

    final result = await pipeline.infer(File(path));

    expect(result.status, InferenceStatus.needsReview);
    expect(result.resinCode, 1);
    expect(result.message, contains('Konfirmasi manual'));
    expect(result.detectionBounds, hasLength(1));
    expect(result.imageWidth, 80);
    expect(result.imageHeight, 80);
  });

  test('missing native OCR confidence never promotes a result to detected', () {
    final result = decision.decide(
      detections: const [
        YoloDetection(label: 'ric_logo', confidence: .95, bounds: box),
      ],
      ocr: resolver.resolve('PP 5'),
      ocrConfidence: null,
      modelVersion: 'test',
    );
    expect(result.status, InferenceStatus.needsReview);
    expect(result.resinCode, 5);
    expect(result.finalConfidence, isNull);
  });

  test('conflict, low confidence, multiple regions, and unreadable text require review', () {
    final conflict = decision.decide(
      detections: const [
        YoloDetection(label: 'HDPE', confidence: .9, bounds: box),
      ],
      ocr: resolver.resolve('PET'),
      ocrConfidence: .9,
      modelVersion: 'test',
    );
    final low = decision.decide(
      detections: const [
        YoloDetection(label: 'ric_logo', confidence: .3, bounds: box),
      ],
      ocr: resolver.resolve('PET'),
      ocrConfidence: .9,
      modelVersion: 'test',
    );
    final multiple = decision.decide(
      detections: const [
        YoloDetection(label: 'ric_logo', confidence: .9, bounds: box),
        YoloDetection(label: 'ric_logo', confidence: .9, bounds: box),
      ],
      ocr: resolver.resolve('PET'),
      ocrConfidence: .9,
      modelVersion: 'test',
    );
    final unreadable = decision.decide(
      detections: const [
        YoloDetection(label: 'ric_logo', confidence: .9, bounds: box),
      ],
      ocr: resolver.resolve('PLASTIC'),
      ocrConfidence: .2,
      modelVersion: 'test',
    );
    expect(conflict.status, InferenceStatus.needsReview);
    expect(low.status, InferenceStatus.needsReview);
    expect(multiple.status, InferenceStatus.needsReview);
    expect(unreadable.status, InferenceStatus.needsReview);
    expect(
      decision
          .decide(
            detections: const [],
            ocr: resolver.resolve(''),
            ocrConfidence: null,
            modelVersion: 'test',
          )
          .status,
      InferenceStatus.notDetected,
    );
  });

  test('preprocessing applies orientation-safe max dimension and extracts padded ROI', () async {
    final directory = await Directory.systemTemp.createTemp('plastikkode_ml_');
    addTearDown(() => directory.delete(recursive: true));
    final image = img.Image(width: 100, height: 80);
    final path = '${directory.path}${Platform.pathSeparator}input.png';
    await File(path).writeAsBytes(img.encodePng(image));

    final prepared = await const ImagePreprocessor(maximumSide: 50)
        .prepare(File(path));
    expect(prepared.width, 50);
    expect(prepared.height, 40);

    final source = PreparedImage(
      bytes: img.encodePng(image),
      width: 100,
      height: 80,
    );
    final crop = await const RoiExtractor(paddingFraction: .1).extract(
      source,
      const NormalizedRect(left: .2, top: .25, right: .4, bottom: .5),
    );
    expect(crop.width, inInclusiveRange(24, 25));
    expect(crop.height, 24);
  });
}

class _FixedDetector implements YoloDetector {
  @override
  bool get isReady => true;
  @override
  String get modelVersion => 'test-yolo';
  @override
  Future<List<YoloDetection>> detect(PreparedImage image) async => const [
    YoloDetection(
      label: 'ric_logo',
      confidence: .9,
      bounds: NormalizedRect(left: .2, top: .2, right: .8, bottom: .8),
    ),
  ];
}

class _FixedOcr implements OcrEngine {
  @override
  bool get isReady => true;
  @override
  String get modelVersion => 'test-ocr';
  @override
  Future<OcrObservation> recognize(PreparedImage image) async =>
      const OcrObservation(rawText: 'PET 1', confidence: .9);
}
