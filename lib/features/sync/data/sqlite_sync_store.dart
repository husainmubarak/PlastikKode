import 'package:sqflite/sqflite.dart';

import '../../detection/domain/detection_record.dart';

class SyncOutboxEntry {
  const SyncOutboxEntry({
    required this.recordId,
    required this.operation,
    required this.ownerId,
  });
  final String recordId;
  final String operation;
  final String? ownerId;
}

class SqliteSyncStore {
  const SqliteSyncStore(this.database);
  final Database database;

  Future<List<SyncOutboxEntry>> queued(String ownerId) async {
    final rows = await database.query(
      'sync_outbox',
      where: '(owner_id IS NULL OR owner_id = ?) AND queued_at <= ?',
      whereArgs: [ownerId, DateTime.now().toUtc().toIso8601String()],
      orderBy: 'queued_at ASC',
      limit: 100,
    );
    return rows
        .map(
          (row) => SyncOutboxEntry(
            recordId: row['record_id']! as String,
            operation: row['operation']! as String,
            ownerId: row['owner_id'] as String?,
          ),
        )
        .toList(growable: false);
  }

  Future<DetectionRecord?> record(String id) async {
    final rows = await database.query(
      'detection_records',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : DetectionRecord.fromMap(rows.single);
  }

  Future<void> claimLocalRecords(String ownerId) async {
    await database.transaction((txn) async {
      final rows = await txn.query(
        'detection_records',
        columns: ['id', 'updated_at'],
        where: 'owner_id IS NULL AND deleted_at IS NULL',
      );
      for (final row in rows) {
        final id = row['id']! as String;
        await txn.update(
          'detection_records',
          {'owner_id': ownerId, 'sync_status': RecordSyncStatus.pending.name},
          where: 'id = ?',
          whereArgs: [id],
        );
        await txn.insert('sync_outbox', {
          'record_id': id,
          'operation': 'upsert',
          'owner_id': ownerId,
          'queued_at': row['updated_at'],
          'attempts': 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> queueMissingPhotoBackups(String ownerId) async {
    await database.transaction((txn) async {
      final rows = await txn.query(
        'detection_records',
        columns: ['id', 'updated_at'],
        where: 'owner_id = ? AND deleted_at IS NULL AND image_cloud_path IS NULL AND image_local_path != ?',
        whereArgs: [ownerId, ''],
      );
      for (final row in rows) {
        final id = row['id']! as String;
        await txn.update(
          'detection_records',
          {'sync_status': RecordSyncStatus.pending.name},
          where: 'id = ?',
          whereArgs: [id],
        );
        await txn.insert('sync_outbox', {
          'record_id': id,
          'operation': 'upsert',
          'owner_id': ownerId,
          'queued_at': DateTime.now().toUtc().toIso8601String(),
          'attempts': 0,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> markSynced(
    String id, {
    required String ownerId,
    String? imageCloudPath,
  }) async {
    await database.transaction((txn) async {
      await txn.update(
        'detection_records',
        {
          'owner_id': ownerId,
          'sync_status': RecordSyncStatus.synced.name,
          'image_cloud_path': imageCloudPath,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.delete('sync_outbox', where: 'record_id = ?', whereArgs: [id]);
    });
  }

  Future<void> markFailed(String id, Object error) async {
    final errorText = error.toString();
    final message = errorText.substring(
      0,
      errorText.length.clamp(0, 500).toInt(),
    );
    await database.transaction((txn) async {
      final rows = await txn.query(
        'sync_outbox',
        columns: ['attempts'],
        where: 'record_id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final attempts = rows.isEmpty ? 1 : (rows.single['attempts']! as int) + 1;
      final delaySeconds = (1 << attempts.clamp(0, 10).toInt())
          .clamp(2, 3600)
          .toInt();
      await txn.update(
        'detection_records',
        {'sync_status': RecordSyncStatus.failed.name},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.rawUpdate(
        '''UPDATE sync_outbox SET attempts = attempts + 1, last_error = ?,
          queued_at = ? WHERE record_id = ?''',
        [
          message,
          DateTime.now()
              .toUtc()
              .add(Duration(seconds: delaySeconds))
              .toIso8601String(),
          id,
        ],
      );
    });
  }

  Future<void> finishDelete(String id) => database
      .delete('sync_outbox', where: 'record_id = ?', whereArgs: [id])
      .then((_) async {
        await database.delete(
          'detection_records',
          where: 'id = ? AND deleted_at IS NOT NULL',
          whereArgs: [id],
        );
      });

  Future<void> applyRemote(DetectionRecord incoming) async {
    await database.transaction((txn) async {
      final rows = await txn.query(
        'detection_records',
        where: 'id = ?',
        whereArgs: [incoming.id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final current = DetectionRecord.fromMap(rows.single);
        // Keep pending local edits and all user corrections. A newer cloud
        // value may update only an unchanged, already-synced local record.
        if (current.isManuallyCorrected ||
            current.syncStatus != RecordSyncStatus.synced ||
            current.deletedAt != null ||
            !incoming.updatedAt.isAfter(current.updatedAt)) {
          return;
        }
        final merged = DetectionRecord(
          id: incoming.id,
          ownerId: incoming.ownerId,
          resinCode: incoming.resinCode,
          resinLabel: incoming.resinLabel,
          resinName: incoming.resinName,
          rawOcrText: incoming.rawOcrText,
          yoloConfidence: incoming.yoloConfidence,
          ocrConfidence: incoming.ocrConfidence,
          finalConfidence: incoming.finalConfidence,
          reviewStatus: incoming.reviewStatus,
          isManuallyCorrected: incoming.isManuallyCorrected,
          originalModelResult: incoming.originalModelResult,
          imageLocalPath: current.imageLocalPath.isNotEmpty
              ? current.imageLocalPath
              : incoming.imageLocalPath,
          imageCloudPath: incoming.imageCloudPath,
          source: incoming.source,
          capturedAt: incoming.capturedAt,
          modelVersion: incoming.modelVersion,
          syncStatus: RecordSyncStatus.synced,
          createdAt: incoming.createdAt,
          updatedAt: incoming.updatedAt,
          deletedAt: incoming.deletedAt,
        );
        await txn.update(
          'detection_records',
          merged.toMap(),
          where: 'id = ?',
          whereArgs: [incoming.id],
        );
      } else {
        await txn.insert('detection_records', incoming.toMap());
      }
      await txn.delete(
        'sync_outbox',
        where: 'record_id = ?',
        whereArgs: [incoming.id],
      );
    });
  }

  Future<void> setLocalImagePath(String id, String path) => database.update(
    'detection_records',
    {'image_local_path': path},
    where: 'id = ?',
    whereArgs: [id],
  );

  Future<List<DetectionRecord>> recordsForClear(String? ownerId) async {
    final rows = await database.query(
      'detection_records',
      where: ownerId == null
          ? 'owner_id IS NULL'
          : '(owner_id IS NULL OR owner_id = ?)',
      whereArgs: ownerId == null ? null : [ownerId],
    );
    return rows.map(DetectionRecord.fromMap).toList(growable: false);
  }

  Future<void> applyRemoteDeletion(String id, DateTime deletedAt) async {
    await database.transaction((txn) async {
      final rows = await txn.query(
        'detection_records',
        columns: ['updated_at', 'sync_status', 'is_manually_corrected'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final currentUpdated = DateTime.parse(
        rows.single['updated_at']! as String,
      ).toUtc();
      final localPending =
          rows.single['sync_status'] != RecordSyncStatus.synced.name;
      final manuallyCorrected = rows.single['is_manually_corrected'] == 1;
      if (localPending ||
          manuallyCorrected ||
          currentUpdated.isAfter(deletedAt)) {
        return;
      }
      await txn.delete('detection_records', where: 'id = ?', whereArgs: [id]);
      await txn.delete('sync_outbox', where: 'record_id = ?', whereArgs: [id]);
    });
  }

  Future<List<String>> clearLocalRecords(String? ownerId) async {
    return database.transaction((txn) async {
      final rows = await txn.query(
        'detection_records',
        columns: ['id', 'owner_id'],
        where: ownerId == null
            ? 'owner_id IS NULL'
            : '(owner_id IS NULL OR owner_id = ?)',
        whereArgs: ownerId == null ? null : [ownerId],
      );
      final cloudOwned = <String>[];
      for (final row in rows) {
        final id = row['id']! as String;
        if (row['owner_id'] != null) {
          cloudOwned.add(id);
          await txn.insert('sync_outbox', {
            'record_id': id,
            'operation': 'delete',
            'owner_id': row['owner_id'],
            'queued_at': DateTime.now().toUtc().toIso8601String(),
            'attempts': 0,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        } else {
          await txn.delete(
            'sync_outbox',
            where: 'record_id = ?',
            whereArgs: [id],
          );
        }
      }
      await txn.delete(
        'detection_records',
        where: ownerId == null
            ? 'owner_id IS NULL'
            : '(owner_id IS NULL OR owner_id = ?)',
        whereArgs: ownerId == null ? null : [ownerId],
      );
      return cloudOwned;
    });
  }

  Future<int> pendingCount(String? ownerId) async =>
      Sqflite.firstIntValue(
        await database.rawQuery(
          'SELECT COUNT(*) FROM sync_outbox WHERE ${ownerId == null ? 'owner_id IS NULL' : '(owner_id IS NULL OR owner_id = ?)'}',
          ownerId == null ? const [] : [ownerId],
        ),
      ) ??
      0;

  Future<DateTime?> nextRetryAt(String ownerId) async {
    final rows = await database.rawQuery(
      'SELECT MIN(queued_at) AS next_at FROM sync_outbox WHERE owner_id IS NULL OR owner_id = ?',
      [ownerId],
    );
    final value = rows.single['next_at'] as String?;
    return value == null ? null : DateTime.tryParse(value)?.toUtc();
  }

  Map<String, Object?> remoteMap(DetectionRecord record) {
    final map = record.toMap();
    map.remove('image_local_path');
    return map;
  }

  DetectionRecord fromRemote(Map<String, dynamic> map) {
    final compatible = Map<String, Object?>.from(map)
      ..['image_local_path'] = ''
      ..['sync_status'] = RecordSyncStatus.synced.name;
    return DetectionRecord.fromMap(compatible);
  }

  Future<void> clearAllLocalRows() => database.transaction((txn) async {
    await txn.delete('sync_outbox');
    await txn.delete('detection_records');
  });
}
