import 'package:flutter/material.dart';

import 'app/app.dart';
import 'features/detection/data/local_database.dart';
import 'features/detection/data/sqlite_detection_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final local = await LocalDatabase.open();
    runApp(
      PlastikKodeApp(
        detectionRepository: SqliteDetectionRepository(local.database),
        resinCatalogRepository: SqliteResinCatalogRepository(local.database),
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
