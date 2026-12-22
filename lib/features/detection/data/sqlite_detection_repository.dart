import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../resin_catalog/domain/resin_type.dart';
import '../domain/detection_record.dart';
import '../domain/detection_repository.dart';

class SqliteDetectionRepository implements DetectionRepository {
  const SqliteDetectionRepository(this._db, {this.activeOwnerId = _noOwner});
  static String? _noOwner() => null;
  final Database _db;
  final String? Function() activeOwnerId;
  String get _ownerClause => activeOwnerId() == null
      ? 'owner_id IS NULL'
      : '(owner_id IS NULL OR owner_id = ?)';
  List<Object?> get _ownerArgs =>
      activeOwnerId() == null ? const [] : [activeOwnerId()];

  @override
  Future<void> save(DetectionRecord record) async {
    await _db.transaction((txn) async {
      await txn.insert(
        'detection_records',
        record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _enqueue(
        txn,
        record.id,
        'upsert',
        record.updatedAt,
        ownerId: record.ownerId,
      );
    });
  }

  @override
  Future<void> confirmManually(
    String id,
    ResinType resin, {
    required bool corrected,
  }) async {
    await _db.transaction((txn) async {
      final rows = await txn.query(
        'detection_records',
        where: 'id = ? AND deleted_at IS NULL AND $_ownerClause',
        whereArgs: [id, ..._ownerArgs],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Detection record was not found or has been deleted.');
      }
      final record = DetectionRecord.fromMap(rows.first).manuallyConfirmed(
        resin.code,
        resin.abbreviation,
        resin.materialName,
        corrected: corrected,
      );
      final updated = await txn.update(
        'detection_records',
        record.toMap(),
        where: 'id = ? AND deleted_at IS NULL AND $_ownerClause',
        whereArgs: [id, ..._ownerArgs],
      );
      if (updated != 1) {
        throw StateError('Detection record could not be updated.');
      }
      await _enqueue(
        txn,
        id,
        'upsert',
        record.updatedAt,
        ownerId: record.ownerId,
      );
    });
  }

  @override
  Future<List<DetectionRecord>> getRecords({
    DetectionFilter filter = const DetectionFilter(),
  }) async {
    final clauses = <String>['deleted_at IS NULL', _ownerClause];
    final args = <Object?>[..._ownerArgs];
    if (filter.resinCode != null) {
      clauses.add('resin_code = ?');
      args.add(filter.resinCode);
    }
    if (filter.reviewStatus != null) {
      clauses.add('review_status = ?');
      args.add(filter.reviewStatus!.name);
    }
    if (filter.from != null) {
      clauses.add('captured_at >= ?');
      args.add(filter.from!.toUtc().toIso8601String());
    }
    if (filter.to != null) {
      clauses.add('captured_at <= ?');
      args.add(filter.to!.toUtc().toIso8601String());
    }
    final query = filter.query?.trim();
    if (query != null && query.isNotEmpty) {
      clauses.add(
        '(resin_label LIKE ? OR resin_name LIKE ? OR raw_ocr_text LIKE ?)',
      );
      final match = '%$query%';
      args.addAll([match, match, match]);
    }
    final rows = await _db.query(
      'detection_records',
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'captured_at DESC, created_at DESC',
    );
    return rows.map(DetectionRecord.fromMap).toList(growable: false);
  }

  @override
  Future<DetectionRecord?> getById(String id) async {
    final rows = await _db.query(
      'detection_records',
      where: 'id = ? AND deleted_at IS NULL AND $_ownerClause',
      whereArgs: [id, ..._ownerArgs],
      limit: 1,
    );
    return rows.isEmpty ? null : DetectionRecord.fromMap(rows.first);
  }

  @override
  Future<DetectionStatistics> getStatistics({
    DateTime? from,
    DateTime? to,
  }) async {
    final clauses = <String>['deleted_at IS NULL', _ownerClause];
    final args = <Object?>[..._ownerArgs];
    if (from != null) {
      clauses.add('captured_at >= ?');
      args.add(from.toUtc().toIso8601String());
    }
    if (to != null) {
      clauses.add('captured_at <= ?');
      args.add(to.toUtc().toIso8601String());
    }
    final where = clauses.join(' AND ');
    final total =
        Sqflite.firstIntValue(
          await _db.rawQuery(
            'SELECT COUNT(*) FROM detection_records WHERE $where',
            args,
          ),
        ) ??
        0;
    final grouped = await _db.rawQuery(
      'SELECT resin_code, COUNT(*) AS count FROM detection_records WHERE $where AND resin_code IS NOT NULL GROUP BY resin_code',
      args,
    );
    final byCode = {
      for (final row in grouped)
        row['resin_code']! as int: row['count']! as int,
    };
    final dailyRows = await _db.rawQuery(
      "SELECT substr(captured_at, 1, 10) AS day, COUNT(*) AS count FROM detection_records WHERE $where GROUP BY day ORDER BY day",
      args,
    );
    final daily = {
      for (final row in dailyRows) row['day']! as String: row['count']! as int,
    };
    final needsReview =
        Sqflite.firstIntValue(
          await _db.rawQuery(
            'SELECT COUNT(*) FROM detection_records WHERE $where AND review_status = ?',
            [...args, ReviewStatus.needsReview.name],
          ),
        ) ??
        0;
    final notDetected =
        Sqflite.firstIntValue(
          await _db.rawQuery(
            'SELECT COUNT(*) FROM detection_records WHERE $where AND review_status = ?',
            [...args, ReviewStatus.notDetected.name],
          ),
        ) ??
        0;
    return DetectionStatistics(
      total: total,
      byCode: byCode,
      dailyCounts: daily,
      needsReview: needsReview,
      notDetected: notDetected,
    );
  }

  @override
  Future<void> softDelete(String id) => _db.transaction((txn) async {
    final now = DateTime.now().toUtc();
    final rows = await txn.query(
      'detection_records',
      columns: ['owner_id'],
      where: 'id = ? AND deleted_at IS NULL AND $_ownerClause',
      whereArgs: [id, ..._ownerArgs],
      limit: 1,
    );
    if (rows.isEmpty) return;
    final ownerId = rows.single['owner_id'] as String?;
    final updated = await txn.update(
      'detection_records',
      {
        'deleted_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'sync_status': RecordSyncStatus.pending.name,
      },
      where: 'id = ? AND deleted_at IS NULL AND $_ownerClause',
      whereArgs: [id, ..._ownerArgs],
    );
    if (updated == 1) {
      await _enqueue(txn, id, 'delete', now, ownerId: ownerId);
    }
  });

  Future<void> _enqueue(
    Transaction txn,
    String recordId,
    String operation,
    DateTime queuedAt, {
    String? ownerId,
  }) => txn.insert('sync_outbox', {
    'record_id': recordId,
    'operation': operation,
    'queued_at': queuedAt.toUtc().toIso8601String(),
    'owner_id': ownerId,
    'attempts': 0,
    'last_error': null,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}

class SqliteResinCatalogRepository implements ResinCatalogRepository {
  const SqliteResinCatalogRepository(this._db);
  final Database _db;

  @override
  Future<List<ResinType>> getAll() async {
    final rows = await _db.query('resin_types', orderBy: 'code');
    return rows.map(_fromMap).toList(growable: false);
  }

  @override
  Future<ResinType?> getByCode(int code) async {
    final rows = await _db.query(
      'resin_types',
      where: 'code = ?',
      whereArgs: [code],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  ResinType _fromMap(Map<String, Object?> map) => ResinType(
    code: map['code']! as int,
    abbreviation: map['abbreviation']! as String,
    materialName: map['material_name']! as String,
    nameInIndonesian: map['name_in_indonesian']! as String,
    description: map['description']! as String,
    commonExamples: (jsonDecode(map['common_examples']! as String) as List)
        .cast<String>(),
    recyclingNote: map['recycling_note']! as String,
  );
}
