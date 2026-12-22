import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/inference/inference_models.dart';

class ImagePreprocessingException implements Exception {
  const ImagePreprocessingException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ImagePreprocessor {
  const ImagePreprocessor({this.maximumSide = 1600});
  final int maximumSide;

  Future<PreparedImage> prepare(File source) async {
    if (maximumSide < 1) throw ArgumentError.value(maximumSide, 'maximumSide');
    try {
      final sourcePath = source.path;
      final maximumSide = this.maximumSide;
      return await Isolate.run(() => _prepareImage(sourcePath, maximumSide));
    } on ImagePreprocessingException {
      rethrow;
    } catch (_) {
      throw const ImagePreprocessingException(
        'Foto tidak valid atau tidak didukung.',
      );
    }
  }
}

class RoiExtractor {
  const RoiExtractor({this.paddingFraction = .12});
  final double paddingFraction;

  Future<PreparedImage> extract(
    PreparedImage source,
    NormalizedRect bounds,
  ) async {
    if (paddingFraction < 0 || paddingFraction > 1) {
      throw ArgumentError.value(paddingFraction, 'paddingFraction');
    }
    if (!bounds.isValid) throw ArgumentError.value(bounds, 'bounds');
    final input = source.bytes;
    final padding = paddingFraction;
    final path = source.sourcePath;
    return Isolate.run(() => _extractRoi(input, bounds, padding, path));
  }
}

PreparedImage _prepareImage(String sourcePath, int maximumSide) {
  final bytes = File(sourcePath).readAsBytesSync();
  if (bytes.isEmpty) {
    throw const ImagePreprocessingException('File gambar kosong.');
  }
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const ImagePreprocessingException(
      'Format gambar tidak dapat dibaca.',
    );
  }
  var oriented = img.bakeOrientation(decoded);
  if (oriented.width > maximumSide || oriented.height > maximumSide) {
    final scale =
        maximumSide /
        (oriented.width > oriented.height ? oriented.width : oriented.height);
    oriented = img.copyResize(
      oriented,
      width: (oriented.width * scale).round().clamp(1, maximumSide),
      height: (oriented.height * scale).round().clamp(1, maximumSide),
      interpolation: img.Interpolation.linear,
    );
  }
  return PreparedImage(
    bytes: img.encodePng(oriented),
    width: oriented.width,
    height: oriented.height,
    sourcePath: sourcePath,
  );
}

PreparedImage _extractRoi(
  Uint8List bytes,
  NormalizedRect bounds,
  double padding,
  String? sourcePath,
) {
  final padded = bounds.withPadding(padding);
  final decoded = img.decodePng(bytes);
  if (decoded == null) {
    throw const ImagePreprocessingException('Preprocessed image is invalid.');
  }
  final left = (padded.left * decoded.width).floor().clamp(
    0,
    decoded.width - 1,
  );
  final top = (padded.top * decoded.height).floor().clamp(
    0,
    decoded.height - 1,
  );
  final right = (padded.right * decoded.width).ceil().clamp(
    left + 1,
    decoded.width,
  );
  final bottom = (padded.bottom * decoded.height).ceil().clamp(
    top + 1,
    decoded.height,
  );
  final crop = img.copyCrop(
    decoded,
    x: left,
    y: top,
    width: right - left,
    height: bottom - top,
  );
  return PreparedImage(
    bytes: img.encodePng(crop),
    width: crop.width,
    height: crop.height,
    sourcePath: sourcePath,
  );
}
