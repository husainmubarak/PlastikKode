import 'package:flutter_test/flutter_test.dart';
import 'package:plastikkode/features/detection/data/onnx_yolo_detector.dart';

void main() {
  group('decodeYoloNmsOutput', () {
    test('maps letterboxed NMS coordinates to normalized source bounds', () {
      final detections = decodeYoloNmsOutput(
        values: [10, 104, 200, 204, .95, 0],
        rowCount: 1,
        sourceWidth: 832,
        sourceHeight: 416,
        scale: .5,
        padLeft: 0,
        padTop: 104,
      );

      expect(detections, hasLength(1));
      expect(detections.single.label, 'ric_logo');
      expect(detections.single.confidence, .95);
      expect(detections.single.bounds.left, closeTo(20 / 832, 1e-6));
      expect(detections.single.bounds.top, 0);
      expect(detections.single.bounds.right, closeTo(400 / 832, 1e-6));
      expect(detections.single.bounds.bottom, closeTo(200 / 416, 1e-6));
    });

    test('filters detections below threshold and unknown classes', () {
      final detections = decodeYoloNmsOutput(
        values: [10, 10, 100, 100, .79, 0, 10, 10, 100, 100, .98, 1],
        rowCount: 2,
        sourceWidth: 416,
        sourceHeight: 416,
        scale: 1,
        padLeft: 0,
        padTop: 0,
      );

      expect(detections, isEmpty);
    });

    test('rejects a tensor shape mismatch', () {
      expect(
        () => decodeYoloNmsOutput(
          values: [1, 2, 3],
          rowCount: 1,
          sourceWidth: 416,
          sourceHeight: 416,
          scale: 1,
          padLeft: 0,
          padTop: 0,
        ),
        throwsArgumentError,
      );
    });
  });
}
