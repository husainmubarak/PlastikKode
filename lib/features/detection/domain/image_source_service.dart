import 'dart:io';

import 'package:image_picker/image_picker.dart';

enum CaptureSource { camera, gallery }

abstract interface class ImageSourceService {
  Future<File?> pickImage(CaptureSource source);
}

class PlatformImageSourceService implements ImageSourceService {
  PlatformImageSourceService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  @override
  Future<File?> pickImage(CaptureSource source) async {
    final file = await _picker.pickImage(
      source: source == CaptureSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 92,
      maxWidth: 2400,
    );
    return file == null ? null : File(file.path);
  }
}
