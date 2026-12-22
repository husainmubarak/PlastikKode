import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class LocalImageStorage {
  const LocalImageStorage();

  Future<File> preserve(File source) async {
    final root = await getApplicationSupportDirectory();
    final directory = Directory(p.join(root.path, 'photos'));
    await directory.create(recursive: true);
    final extension = p.extension(source.path).toLowerCase();
    final safeExtension =
        const {
          '.jpg',
          '.jpeg',
          '.png',
          '.webp',
          '.heic',
          '.heif',
        }.contains(extension)
        ? extension
        : '.jpg';
    final destination = File(
      p.join(directory.path, '${const Uuid().v4()}$safeExtension'),
    );
    return source.copy(destination.path);
  }
}
