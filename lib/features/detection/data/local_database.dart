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
      version: 3,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    );
    return LocalDatabase._(database);
  }

  static Future<LocalDatabase> openInMemory(DatabaseFactory factory) async {
    final database = await factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 3,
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
    await _createOutbox(db, includeOwnerId: true);
    await _createDeletions(db);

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

  static Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createOutbox(db, includeOwnerId: false);
      await db.execute('''
        INSERT OR IGNORE INTO sync_outbox(record_id, operation, queued_at)
        SELECT id, CASE WHEN deleted_at IS NULL THEN 'upsert' ELSE 'delete' END,
          COALESCE(updated_at, created_at)
        FROM detection_records WHERE sync_status != 'synced'
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE sync_outbox ADD COLUMN owner_id TEXT');
      await db.execute('''
        UPDATE sync_outbox SET owner_id = (
          SELECT owner_id FROM detection_records WHERE id = sync_outbox.record_id
        )
      ''');
      await _createDeletions(db);
    }
  }

  static Future<void> _createOutbox(
    Database db, {
    required bool includeOwnerId,
  }) => db.execute('''
    CREATE TABLE sync_outbox (
      record_id TEXT PRIMARY KEY NOT NULL,
      operation TEXT NOT NULL CHECK(operation IN ('upsert','delete')),
      queued_at TEXT NOT NULL,
      attempts INTEGER NOT NULL DEFAULT 0,
      last_error TEXT
      ${includeOwnerId ? ', owner_id TEXT' : ''}
    )
  ''');

  static Future<void> _createDeletions(Database db) => db.execute('''
    CREATE TABLE sync_deletions (
      record_id TEXT PRIMARY KEY NOT NULL,
      owner_id TEXT NOT NULL,
      deleted_at TEXT NOT NULL
    )
  ''');

  Future<void> close() => database.close();
}
