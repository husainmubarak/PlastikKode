import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../detection/domain/detection_record.dart';
import 'sqlite_sync_store.dart';

class CloudSyncService extends ChangeNotifier {
  CloudSyncService({required this.store, required this.client});

  static const _enabledKey = 'cloud_sync_enabled';
  static const _photosKey = 'cloud_photo_backup_enabled';
  static const _lastSyncKey = 'cloud_sync_last_at';
  static const _recordsTable = 'detection_records';
  static const _deletionsTable = 'detection_deletions';
  static const _photoBucket = 'detection-images';

  final SqliteSyncStore store;
  final SupabaseClient? client;
  final Connectivity _connectivity = Connectivity();
  SharedPreferences? _preferences;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _retryTimer;
  bool _syncing = false;
  bool _syncEnabled = false;
  bool _backupPhotos = false;
  String? _lastError;
  DateTime? _lastSyncAt;

  bool get isConfigured => client != null;
  User? get user => client?.auth.currentUser;
  bool get isAuthenticated => user != null;
  String? get email => user?.email;
  bool get isSyncing => _syncing;
  bool get syncEnabled => _syncEnabled;
  bool get backupPhotos => _backupPhotos;
  String? get lastError => _lastError;
  DateTime? get lastSyncAt => _lastSyncAt;

  Future<int> get pendingCount => store.pendingCount(user?.id);

  Future<void> initialize() async {
    _preferences = await SharedPreferences.getInstance();
    _syncEnabled = _preferences!.getBool(_enabledKey) ?? false;
    _backupPhotos = _preferences!.getBool(_photosKey) ?? false;
    final last = _preferences!.getString(_lastSyncKey);
    _lastSyncAt = last == null ? null : DateTime.tryParse(last)?.toUtc();

    if (client case final configuredClient?) {
      _authSubscription = configuredClient.auth.onAuthStateChange.listen((_) {
        notifyListeners();
        if (_syncEnabled && isAuthenticated) unawaited(syncNow());
      });
    }
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      results,
    ) {
      if (!results.contains(ConnectivityResult.none) &&
          _syncEnabled &&
          isAuthenticated) {
        unawaited(syncNow());
      }
    });
    if (_syncEnabled && isAuthenticated) unawaited(syncNow());
    notifyListeners();
  }

  Future<AuthResponse> signIn(String email, String password) {
    final configuredClient = _requireClient();
    return configuredClient.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUp(String email, String password) {
    final configuredClient = _requireClient();
    return configuredClient.auth.signUp(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    await _requireClient().auth.signOut();
    notifyListeners();
  }

  Future<void> setSyncEnabled(bool enabled) async {
    if (enabled && !isAuthenticated) {
      throw StateError(
        'Masuk ke akun cloud sebelum mengaktifkan sinkronisasi.',
      );
    }
    _syncEnabled = enabled;
    await _preferences?.setBool(_enabledKey, enabled);
    _lastError = null;
    notifyListeners();
    if (enabled) await syncNow();
  }

  Future<void> setBackupPhotos(bool enabled) async {
    final currentUser = user;
    _backupPhotos = enabled;
    await _preferences?.setBool(_photosKey, enabled);
    notifyListeners();
    if (enabled && _syncEnabled && currentUser != null) {
      await store.queueMissingPhotoBackups(currentUser.id);
      await syncNow();
    }
  }

  Future<void> syncNow() async {
    final configuredClient = client;
    final currentUser = user;
    if (!_syncEnabled || configuredClient == null || currentUser == null) {
      return;
    }
    if (_syncing) return;
    final network = await _connectivity.checkConnectivity();
    if (network.contains(ConnectivityResult.none)) {
      _lastError = 'Perangkat sedang offline. Data tetap tersimpan lokal.';
      notifyListeners();
      return;
    }

    _syncing = true;
    _lastError = null;
    notifyListeners();
    try {
      await store.claimLocalRecords(currentUser.id);
      for (final entry in await store.queued(currentUser.id)) {
        try {
          if (entry.ownerId != null && entry.ownerId != currentUser.id) {
            throw StateError('Record dimiliki akun cloud lain.');
          }
          final record = await store.record(entry.recordId);
          if (entry.operation == 'delete') {
            final ownerId = record?.ownerId ?? entry.ownerId;
            if (ownerId == currentUser.id) {
              final deletedAt = record?.deletedAt ?? DateTime.now().toUtc();
              await configuredClient.from(_deletionsTable).upsert({
                'record_id': entry.recordId,
                'owner_id': currentUser.id,
                'deleted_at': deletedAt.toIso8601String(),
              }, onConflict: 'record_id');
              await configuredClient
                  .from(_recordsTable)
                  .delete()
                  .eq('id', entry.recordId)
                  .eq('owner_id', currentUser.id);
              await configuredClient.storage.from(_photoBucket).remove([
                '${currentUser.id}/${entry.recordId}.jpg',
                '${currentUser.id}/${entry.recordId}.png',
              ]);
            }
            await store.finishDelete(entry.recordId);
            continue;
          }
          if (record == null) {
            await store.finishDelete(entry.recordId);
            continue;
          }
          if (record.ownerId != currentUser.id || record.deletedAt != null) {
            throw StateError('Record tidak dapat diunggah untuk akun ini.');
          }
          final imageCloudPath = await _uploadPhotoIfEnabled(
            configuredClient,
            currentUser.id,
            record.id,
            record.imageLocalPath,
          );
          final remote = store.remoteMap(record)
            ..['owner_id'] = currentUser.id
            ..['is_manually_corrected'] = record.isManuallyCorrected
            ..['image_cloud_path'] = imageCloudPath ?? record.imageCloudPath;
          await configuredClient
              .from(_recordsTable)
              .upsert(remote, onConflict: 'id');
          await store.markSynced(
            record.id,
            ownerId: currentUser.id,
            imageCloudPath: imageCloudPath ?? record.imageCloudPath,
          );
        } catch (error) {
          await store.markFailed(entry.recordId, error);
          _lastError = error.toString();
        }
      }

      await _pullRemote(configuredClient, currentUser.id);
      _lastSyncAt = DateTime.now().toUtc();
      await _preferences?.setString(
        _lastSyncKey,
        _lastSyncAt!.toIso8601String(),
      );
    } catch (error) {
      _lastError = error.toString();
    } finally {
      _syncing = false;
      notifyListeners();
      unawaited(_scheduleRetry());
    }
  }

  Future<void> clearLocalHistory() async {
    final ownerId = user?.id;
    final rows = await store.recordsForClear(ownerId);
    for (final row in rows) {
      final path = row.imageLocalPath;
      if (path.isNotEmpty) {
        try {
          final file = File(path);
          if (await file.exists()) await file.delete();
        } on FileSystemException {
          // Continue clearing local history if one private image cannot be removed.
        }
      }
    }
    await store.clearLocalRecords(ownerId);
    notifyListeners();
    if (_syncEnabled && isAuthenticated) await syncNow();
  }

  Future<String?> _uploadPhotoIfEnabled(
    SupabaseClient configuredClient,
    String ownerId,
    String recordId,
    String localPath,
  ) async {
    if (!_backupPhotos || localPath.isEmpty) return null;
    final file = File(localPath);
    if (!await file.exists()) return null;
    final extension = p.extension(localPath).toLowerCase() == '.png'
        ? '.png'
        : '.jpg';
    final path = '$ownerId/$recordId$extension';
    await configuredClient.storage
        .from(_photoBucket)
        .uploadBinary(
          path,
          await file.readAsBytes(),
          fileOptions: FileOptions(
            upsert: true,
            contentType: extension == '.png' ? 'image/png' : 'image/jpeg',
          ),
        );
    return path;
  }

  Future<void> _pullRemote(
    SupabaseClient configuredClient,
    String ownerId,
  ) async {
    final deletions = await configuredClient
        .from(_deletionsTable)
        .select('record_id,deleted_at')
        .eq('owner_id', ownerId);
    for (final row in deletions) {
      await store.applyRemoteDeletion(
        row['record_id'] as String,
        DateTime.parse(row['deleted_at'] as String).toUtc(),
      );
    }

    final rows = await configuredClient
        .from(_recordsTable)
        .select()
        .eq('owner_id', ownerId)
        .isFilter('deleted_at', null);
    for (final row in rows) {
      final record = store.fromRemote(Map<String, dynamic>.from(row));
      await store.applyRemote(record);
      if (_backupPhotos && record.imageCloudPath != null) {
        await _downloadPhoto(configuredClient, record);
      }
    }
  }

  Future<void> _downloadPhoto(
    SupabaseClient configuredClient,
    DetectionRecord record,
  ) async {
    try {
      final directory = await getApplicationSupportDirectory();
      final cloudPath = record.imageCloudPath;
      if (cloudPath == null || cloudPath.isEmpty) return;
      final extension = p.extension(cloudPath);
      final destination = File(
        p.join(directory.path, 'sync_images', '${record.id}$extension'),
      );
      if (await destination.exists()) return;
      await destination.parent.create(recursive: true);
      final bytes = await configuredClient.storage
          .from(_photoBucket)
          .download(cloudPath);
      await destination.writeAsBytes(bytes, flush: true);
      await store.setLocalImagePath(record.id, destination.path);
    } on Object catch (error) {
      _lastError =
          'Metadata tersinkron, tetapi foto cloud gagal diunduh: $error';
    }
  }

  SupabaseClient _requireClient() =>
      client ??
      (throw StateError('Supabase belum dikonfigurasi untuk aplikasi ini.'));

  Future<void> _scheduleRetry() async {
    _retryTimer?.cancel();
    if (!_syncEnabled || !isAuthenticated || client == null) return;
    final next = await store.nextRetryAt(user!.id);
    if (next == null) return;
    final delay = next.difference(DateTime.now().toUtc());
    _retryTimer = Timer(delay.isNegative ? Duration.zero : delay, () {
      unawaited(syncNow());
    });
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    unawaited(_connectivitySubscription?.cancel());
    _retryTimer?.cancel();
    super.dispose();
  }
}
