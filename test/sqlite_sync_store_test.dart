import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:plastikkode/features/detection/data/local_database.dart';
import 'package:plastikkode/features/detection/domain/detection_record.dart';
import 'package:plastikkode/features/sync/data/sqlite_sync_store.dart';

void main() {
  late LocalDatabase local;
  late SqliteSyncStore store;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    local = await LocalDatabase.openInMemory(databaseFactoryFfi);
    store = SqliteSyncStore(local.database);
  });
  tearDown(() => local.close());

  DetectionRecord makeRecord({
    String id = '00000000-0000-4000-8000-000000000001',
    bool manuallyCorrected = false,
    String? ownerId,
  }) => DetectionRecord(
    id: id,
    ownerId: ownerId,
    resinCode: 2,
    resinLabel: 'HDPE',
    reviewStatus: ReviewStatus.confirmed,
    isManuallyCorrected: manuallyCorrected,
    imageLocalPath: '/private/$id.jpg',
    source: DetectionSource.gallery,
    capturedAt: DateTime.utc(2026, 12, 20),
    updatedAt: DateTime.utc(2026, 12, 20),
  );

  test(
    'claims local records for the signed in account in one outbox item',
    () async {
      await local.database.insert('detection_records', makeRecord().toMap());
      await store.claimLocalRecords('user-a');

      final record = await store.record('00000000-0000-4000-8000-000000000001');
      final queue = await store.queued("user-a");
      expect(record?.ownerId, 'user-a');
      expect(record?.syncStatus, RecordSyncStatus.pending);
      expect(queue, hasLength(1));
      expect(queue.single.ownerId, 'user-a');
      expect(queue.single.operation, 'upsert');
    },
  );

  test(
    'remote pull does not overwrite a manually corrected local result',
    () async {
      final corrected = makeRecord(manuallyCorrected: true, ownerId: 'user-a');
      final localMap = corrected.toMap()
        ..['sync_status'] = RecordSyncStatus.synced.name;
      await local.database.insert('detection_records', localMap);
      final remote = DetectionRecord(
        id: corrected.id,
        ownerId: 'user-a',
        resinCode: 5,
        resinLabel: 'PP',
        reviewStatus: ReviewStatus.confirmed,
        imageLocalPath: '',
        source: DetectionSource.gallery,
        capturedAt: corrected.capturedAt,
        updatedAt: DateTime.utc(2026, 12, 21),
        syncStatus: RecordSyncStatus.synced,
      );

      await store.applyRemote(remote);

      expect((await store.record(corrected.id))?.resinCode, 2);
    },
  );

  test(
    'queues existing local photos when cloud photo backup is enabled',
    () async {
      final synced = makeRecord(ownerId: 'user-a').toMap()
        ..['sync_status'] = RecordSyncStatus.synced.name;
      await local.database.insert('detection_records', synced);

      await store.queueMissingPhotoBackups('user-a');

      final queue = await store.queued("user-a");
      final record = await store.record('00000000-0000-4000-8000-000000000001');
      expect(queue, hasLength(1));
      expect(queue.single.operation, 'upsert');
      expect(record?.syncStatus, RecordSyncStatus.pending);
    },
  );
}
