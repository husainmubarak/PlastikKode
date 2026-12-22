import 'dart:typed_data';

class NormalizedRect {
  const NormalizedRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });
  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
  bool get isValid =>
      left >= 0 &&
      top >= 0 &&
      right <= 1 &&
      bottom <= 1 &&
      right > left &&
      bottom > top;

  NormalizedRect withPadding(double fraction) {
    if (fraction < 0) throw ArgumentError.value(fraction, 'fraction');
    final xPad = width * fraction;
    final yPad = height * fraction;
    return NormalizedRect(
      left: (left - xPad).clamp(0.0, 1.0),
      top: (top - yPad).clamp(0.0, 1.0),
      right: (right + xPad).clamp(0.0, 1.0),
      bottom: (bottom + yPad).clamp(0.0, 1.0),
    );
  }
}

class PreparedImage {
  const PreparedImage({
    required this.bytes,
    required this.width,
    required this.height,
    this.sourcePath,
  });
  final Uint8List bytes;
  final int width;
  final int height;
  final String? sourcePath;
}

class YoloDetection {
  const YoloDetection({
    required this.label,
    required this.confidence,
    required this.bounds,
  });
  final String label;
  final double confidence;
  final NormalizedRect bounds;
}

class OcrObservation {
  const OcrObservation({required this.rawText, required this.confidence});
  final String rawText;
  final double? confidence;
}
