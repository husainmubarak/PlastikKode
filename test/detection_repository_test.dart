import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:plastikkode/features/detection/data/local_database.dart';
import 'package:plastikkode/features/detection/data/sqlite_detection_repository.dart';
import 'package:plastikkode/features/detection/domain/detection_record.dart';
import 'package:plastikkode/features/detection/domain/detection_repository.dart';
import 'package:plastikkode/features/resin_catalog/domain/resin_type.dart';

void main() {
  late LocalDatabase local;
  late SqliteDetectionRepository detections;
  late SqliteResinCatalogRepository catalog;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    local = await LocalDatabase.openInMemory(databaseFactoryFfi);
    detections = SqliteDetectionRepository(local.database);
    catalog = SqliteResinCatalogRepository(local.database);
  });
  tearDown(() => local.close());

  DetectionRecord record({
    String? id,
    String? ownerId,
    String path = '/private/photo-a.jpg',
    DateTime? capturedAt,
    ReviewStatus status = ReviewStatus.notDetected,
  }) => DetectionRecord(
    id: id ?? path,
    ownerId: ownerId,
    imageLocalPath: path,
    source: DetectionSource.gallery,
    reviewStatus: status,
    capturedAt: capturedAt ?? DateTime.utc(2026, 12, 20, 8),
    originalModelResult: 'model_missing',
  );

  test('history and statistics are isolated to the active account', () async {
    String? activeOwner = 'user-b';
    final scoped = SqliteDetectionRepository(
      local.database,
      activeOwnerId: () => activeOwner,
    );
    await scoped.save(record(ownerId: 'user-a'));
    await scoped.save(
      record(id: '00000000-0000-4000-8000-000000000002', ownerId: 'user-b'),
    );
    await scoped.save(record(id: '00000000-0000-4000-8000-000000000003'));

    expect(
      (await scoped.getRecords()).map((r) => r.ownerId),
      containsAll(['user-b', null]),
    );
    expect((await scoped.getStatistics()).total, 2);
    activeOwner = 'user-a';
    expect(
      (await scoped.getRecords()).map((r) => r.ownerId),
      containsAll(['user-a', null]),
    );
    expect((await scoped.getStatistics()).total, 2);
  });

  test('seeds all seven resin types as structured local records', () async {
    final resins = await catalog.getAll();
    expect(resins, hasLength(7));
    expect((await catalog.getByCode(2))?.abbreviation, 'HDPE');
    expect((await catalog.getByCode(99)), isNull);
  });

  test('saves, filters, and manually confirms one stable record', () async {
    final saved = record();
    await detections.save(saved);
    await detections.save(saved); // Stable ID makes retries idempotent.
    expect(await detections.getRecords(), hasLength(1));

    final hdpe = await catalog.getByCode(2);
    await detections.confirmManually(saved.id, hdpe!, corrected: false);
    final confirmed = await detections.getById(saved.id);
    expect(confirmed?.resinCode, 2);
    expect(confirmed?.reviewStatus, ReviewStatus.confirmed);
    expect(confirmed?.isManuallyCorrected, isFalse);
    expect(confirmed?.finalConfidence, isNull);
    expect(
      (await detections.getRecords(
        filter: const DetectionFilter(resinCode: 2),
      )),
      hasLength(1),
    );
    expect(
      (await detections.getRecords(
        filter: const DetectionFilter(query: 'high-density'),
      )),
      hasLength(1),
    );
    final outbox = await local.database.query('sync_outbox');
    expect(outbox, hasLength(1));
    expect(outbox.single['record_id'], saved.id);
    expect(outbox.single['operation'], 'upsert');
  });

  test(
    'aggregates actual local records and excludes soft-deleted rows',
    () async {
      final dayOne = record(
        path: '/private/one.jpg',
        capturedAt: DateTime.utc(2026, 12, 20, 8),
      );
      final dayTwo = record(
        path: '/private/two.jpg',
        capturedAt: DateTime.utc(2026, 12, 21, 8),
      );
      await detections.save(dayOne);
      await detections.save(dayTwo);
      await detections.confirmManually(
        dayOne.id,
        resinCatalog[0],
        corrected: false,
      );

      var stats = await detections.getStatistics(
        from: DateTime.utc(2026, 12, 20),
        to: DateTime.utc(2026, 12, 22),
      );
      expect(stats.total, 2);
      expect(stats.byCode[1], 1);
      expect(stats.notDetected, 1);
      expect(stats.dailyCounts, {'2026-12-20': 1, '2026-12-21': 1});

      await detections.softDelete(dayTwo.id);
      stats = await detections.getStatistics();
      expect(stats.total, 1);
      expect(await detections.getById(dayTwo.id), isNull);
      final deletion = await local.database.query(
        'sync_outbox',
        where: 'record_id = ?',
        whereArgs: [dayTwo.id],
      );
      expect(deletion.single['operation'], 'delete');
    },
  );
}
