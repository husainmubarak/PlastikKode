import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:image/image.dart' as img;

import '../domain/inference/inference_models.dart';
import '../domain/inference/model_interfaces.dart';

/// Offline YOLO11n ONNX detector. This model detects a generic RIC logo; OCR
/// remains responsible for reading and resolving the resin code.
class OnnxYoloDetector implements YoloDetector {
  OnnxYoloDetector({this.minimumConfidence = .8});

  static const _assetPath = 'assets/models/ric_yolo11n.onnx';
  static const _inputSize = 416;
  static const _modelVersion = 'ric-yolo11n-hardneg-onnx-2026-12-22';

  final double minimumConfidence;
  final OnnxRuntime _runtime = OnnxRuntime();
  OrtSession? _session;

  @override
  bool get isReady => Platform.isAndroid && _session != null;

  @override
  String get modelVersion => _modelVersion;

  Future<void> initialize() async {
    if (!Platform.isAndroid || _session != null) return;
    final session = await _runtime.createSessionFromAsset(
      _assetPath,
      options: OrtSessionOptions(intraOpNumThreads: 2, interOpNumThreads: 1),
    );
    if (session.inputNames.length != 1 || session.outputNames.length != 1) {
      await session.close();
      throw StateError('Unexpected YOLO ONNX input/output count.');
    }
    _session = session;
  }

  @override
  Future<List<YoloDetection>> detect(PreparedImage image) async {
    final session = _session;
    if (!isReady || session == null) {
      throw StateError('YOLO ONNX session is not initialized on Android.');
    }
    final prepared = await Isolate.run(() => _prepareTensor(image.bytes));
    final input = await OrtValue.fromList(prepared.tensor, [
      1,
      3,
      _inputSize,
      _inputSize,
    ]);
    Map<String, OrtValue>? outputs;
    try {
      outputs = await session.run({session.inputNames.single: input});
      final output = outputs[session.outputNames.single];
      if (output == null ||
          output.shape.length != 3 ||
          output.shape.last != 6) {
        throw StateError('Unexpected YOLO ONNX output shape.');
      }
      final values = (await output.asFlattenedList()).cast<num>();
      return decodeYoloNmsOutput(
        values: values,
        rowCount: output.shape[1],
        sourceWidth: prepared.sourceWidth,
        sourceHeight: prepared.sourceHeight,
        scale: prepared.scale,
        padLeft: prepared.padLeft,
        padTop: prepared.padTop,
        minimumConfidence: minimumConfidence,
      );
    } finally {
      await input.dispose();
      if (outputs != null) {
        for (final value in outputs.values) {
          await value.dispose();
        }
      }
    }
  }

  Future<void> close() async {
    final session = _session;
    _session = null;
    await session?.close();
  }
}

class _PreparedTensor {
  const _PreparedTensor({
    required this.tensor,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.scale,
    required this.padLeft,
    required this.padTop,
  });
  final Float32List tensor;
  final int sourceWidth;
  final int sourceHeight;
  final double scale;
  final int padLeft;
  final int padTop;
}

_PreparedTensor _prepareTensor(Uint8List bytes) {
  final decoded = img.decodePng(bytes);
  if (decoded == null) throw const FormatException('Invalid prepared PNG.');
  final scale =
      416 / (decoded.width > decoded.height ? decoded.width : decoded.height);
  final resizedWidth = (decoded.width * scale).round().clamp(1, 416);
  final resizedHeight = (decoded.height * scale).round().clamp(1, 416);
  final resized = img.copyResize(
    decoded,
    width: resizedWidth,
    height: resizedHeight,
    interpolation: img.Interpolation.linear,
  );
  final padLeft = (416 - resizedWidth) ~/ 2;
  final padTop = (416 - resizedHeight) ~/ 2;
  final canvas = img.Image(width: 416, height: 416);
  img.fill(canvas, color: img.ColorRgb8(114, 114, 114));
  img.compositeImage(canvas, resized, dstX: padLeft, dstY: padTop);

  final planeSize = 416 * 416;
  final tensor = Float32List(planeSize * 3);
  for (var y = 0; y < 416; y++) {
    for (var x = 0; x < 416; x++) {
      final pixel = canvas.getPixel(x, y);
      final index = y * 416 + x;
      tensor[index] = pixel.r / 255;
      tensor[planeSize + index] = pixel.g / 255;
      tensor[planeSize * 2 + index] = pixel.b / 255;
    }
  }
  return _PreparedTensor(
    tensor: tensor,
    sourceWidth: decoded.width,
    sourceHeight: decoded.height,
    scale: scale,
    padLeft: padLeft,
    padTop: padTop,
  );
}

/// Decode Ultralytics' NMS export: [x1, y1, x2, y2, confidence, class].
List<YoloDetection> decodeYoloNmsOutput({
  required List<num> values,
  required int rowCount,
  required int sourceWidth,
  required int sourceHeight,
  required double scale,
  required int padLeft,
  required int padTop,
  double minimumConfidence = .8,
}) {
  if (values.length != rowCount * 6) {
    throw ArgumentError('YOLO output data length does not match its shape.');
  }
  final detections = <YoloDetection>[];
  for (var row = 0; row < rowCount; row++) {
    final offset = row * 6;
    final confidence = values[offset + 4].toDouble();
    if (!confidence.isFinite || confidence < minimumConfidence) continue;
    final classId = values[offset + 5].round();
    if (classId != 0) continue;

    final left = ((values[offset].toDouble() - padLeft) / scale).clamp(
      0.0,
      sourceWidth.toDouble(),
    );
    final top = ((values[offset + 1].toDouble() - padTop) / scale).clamp(
      0.0,
      sourceHeight.toDouble(),
    );
    final right = ((values[offset + 2].toDouble() - padLeft) / scale).clamp(
      0.0,
      sourceWidth.toDouble(),
    );
    final bottom = ((values[offset + 3].toDouble() - padTop) / scale).clamp(
      0.0,
      sourceHeight.toDouble(),
    );
    if (right <= left || bottom <= top) continue;
    detections.add(
      YoloDetection(
        label: 'ric_logo',
        confidence: confidence,
        bounds: NormalizedRect(
          left: left / sourceWidth,
          top: top / sourceHeight,
          right: right / sourceWidth,
          bottom: bottom / sourceHeight,
        ),
      ),
    );
  }
  return detections;
}
