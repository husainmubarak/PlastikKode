import 'package:uuid/uuid.dart';

enum ReviewStatus { confirmed, needsReview, notDetected }

enum RecordSyncStatus { pending, synced, failed }

enum DetectionSource { camera, gallery }

class DetectionRecord {
  DetectionRecord({
    String? id,
    this.ownerId,
    this.resinCode,
    this.resinLabel,
    this.resinName,
    this.rawOcrText,
    this.yoloConfidence,
    this.ocrConfidence,
    this.finalConfidence,
    required this.reviewStatus,
    this.isManuallyCorrected = false,
    this.originalModelResult,
    required this.imageLocalPath,
    this.imageCloudPath,
    required this.source,
    DateTime? capturedAt,
    this.modelVersion,
    this.syncStatus = RecordSyncStatus.pending,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.deletedAt,
  }) : id = id ?? const Uuid().v4(),
       capturedAt = capturedAt ?? DateTime.now().toUtc(),
       createdAt = createdAt ?? DateTime.now().toUtc(),
       updatedAt = updatedAt ?? DateTime.now().toUtc();

  final String id;
  final String? ownerId;
  final int? resinCode;
  final String? resinLabel;
  final String? resinName;
  final String? rawOcrText;
  final double? yoloConfidence;
  final double? ocrConfidence;
  final double? finalConfidence;
  final ReviewStatus reviewStatus;
  final bool isManuallyCorrected;
  final String? originalModelResult;
  final String imageLocalPath;
  final String? imageCloudPath;
  final DetectionSource source;
  final DateTime capturedAt;
  final String? modelVersion;
  final RecordSyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'owner_id': ownerId,
    'resin_code': resinCode,
    'resin_label': resinLabel,
    'resin_name': resinName,
    'raw_ocr_text': rawOcrText,
    'yolo_confidence': yoloConfidence,
    'ocr_confidence': ocrConfidence,
    'final_confidence': finalConfidence,
    'review_status': reviewStatus.name,
    'is_manually_corrected': isManuallyCorrected ? 1 : 0,
    'original_model_result': originalModelResult,
    'image_local_path': imageLocalPath,
    'image_cloud_path': imageCloudPath,
    'source': source.name,
    'captured_at': capturedAt.toUtc().toIso8601String(),
    'model_version': modelVersion,
    'sync_status': syncStatus.name,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
  };

  factory DetectionRecord.fromMap(Map<String, Object?> map) => DetectionRecord(
    id: map['id']! as String,
    ownerId: map['owner_id'] as String?,
    resinCode: map['resin_code'] as int?,
    resinLabel: map['resin_label'] as String?,
    resinName: map['resin_name'] as String?,
    rawOcrText: map['raw_ocr_text'] as String?,
    yoloConfidence: (map['yolo_confidence'] as num?)?.toDouble(),
    ocrConfidence: (map['ocr_confidence'] as num?)?.toDouble(),
    finalConfidence: (map['final_confidence'] as num?)?.toDouble(),
    reviewStatus: ReviewStatus.values.byName(map['review_status']! as String),
    isManuallyCorrected:
        map['is_manually_corrected'] == true ||
        map['is_manually_corrected'] == 1,
    originalModelResult: map['original_model_result'] as String?,
    imageLocalPath: map['image_local_path'] as String? ?? '',
    imageCloudPath: map['image_cloud_path'] as String?,
    source: DetectionSource.values.byName(map['source']! as String),
    capturedAt: DateTime.parse(map['captured_at']! as String).toUtc(),
    modelVersion: map['model_version'] as String?,
    syncStatus: RecordSyncStatus.values.byName(map['sync_status']! as String),
    createdAt: DateTime.parse(map['created_at']! as String).toUtc(),
    updatedAt: DateTime.parse(map['updated_at']! as String).toUtc(),
    deletedAt: map['deleted_at'] == null
        ? null
        : DateTime.parse(map['deleted_at']! as String).toUtc(),
  );

  DetectionRecord manuallyConfirmed(
    int code,
    String label,
    String name, {
    required bool corrected,
  }) => DetectionRecord(
    id: id,
    ownerId: ownerId,
    resinCode: code,
    resinLabel: label,
    resinName: name,
    rawOcrText: rawOcrText,
    yoloConfidence: yoloConfidence,
    ocrConfidence: ocrConfidence,
    finalConfidence: null,
    reviewStatus: ReviewStatus.confirmed,
    isManuallyCorrected: corrected,
    originalModelResult: originalModelResult,
    imageLocalPath: imageLocalPath,
    imageCloudPath: imageCloudPath,
    source: source,
    capturedAt: capturedAt,
    modelVersion: modelVersion,
    syncStatus: RecordSyncStatus.pending,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc(),
    deletedAt: deletedAt,
  );
}
