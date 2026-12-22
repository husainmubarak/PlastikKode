import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../resin_catalog/domain/resin_type.dart';

class LocalDatabase {
  LocalDatabase._(this.database);
  final Database database;

  static Future<LocalDatabase> open() async {
    final root = await getDatabasesPath();
    final database = await openDatabase(
      p.join(root, 'plastikkode.db'),
      version: 1,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createSchema,
    );
    return LocalDatabase._(database);
  }

  static Future<LocalDatabase> openInMemory(DatabaseFactory factory) async {
    final database = await factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createSchema,
      ),
    );
    return LocalDatabase._(database);
  }

  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE resin_types (
        code INTEGER PRIMARY KEY CHECK(code BETWEEN 1 AND 7),
        abbreviation TEXT NOT NULL,
        material_name TEXT NOT NULL,
        name_in_indonesian TEXT NOT NULL,
        description TEXT NOT NULL,
        common_examples TEXT NOT NULL,
        recycling_note TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE detection_records (
        id TEXT PRIMARY KEY NOT NULL,
        owner_id TEXT,
        resin_code INTEGER REFERENCES resin_types(code),
        resin_label TEXT,
        resin_name TEXT,
        raw_ocr_text TEXT,
        yolo_confidence REAL,
        ocr_confidence REAL,
        final_confidence REAL,
        review_status TEXT NOT NULL CHECK(review_status IN ('confirmed','needsReview','notDetected')),
        is_manually_corrected INTEGER NOT NULL DEFAULT 0,
        original_model_result TEXT,
        image_local_path TEXT NOT NULL,
        image_cloud_path TEXT,
        source TEXT NOT NULL CHECK(source IN ('camera','gallery')),
        captured_at TEXT NOT NULL,
        model_version TEXT,
        sync_status TEXT NOT NULL CHECK(sync_status IN ('pending','synced','failed')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_records_captured_at ON detection_records(captured_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_records_resin_code ON detection_records(resin_code)',
    );
    await db.execute(
      'CREATE INDEX idx_records_owner_id ON detection_records(owner_id)',
    );
    await db.execute(
      'CREATE INDEX idx_records_sync_status ON detection_records(sync_status)',
    );

    final batch = db.batch();
    for (final resin in resinCatalog) {
      batch.insert('resin_types', {
        'code': resin.code,
        'abbreviation': resin.abbreviation,
        'material_name': resin.materialName,
        'name_in_indonesian': resin.nameInIndonesian,
        'description': resin.description,
        'common_examples': jsonEncode(resin.commonExamples),
        'recycling_note': resin.recyclingNote,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() => database.close();
}
