import 'detection_record.dart';
import '../../resin_catalog/domain/resin_type.dart';

class DetectionFilter {
  const DetectionFilter({
    this.resinCode,
    this.reviewStatus,
    this.query,
    this.from,
    this.to,
  });
  final int? resinCode;
  final ReviewStatus? reviewStatus;
  final String? query;
  final DateTime? from;
  final DateTime? to;
}

class DetectionStatistics {
  const DetectionStatistics({
    required this.total,
    required this.byCode,
    required this.dailyCounts,
    required this.needsReview,
    required this.notDetected,
  });
  final int total;
  final Map<int, int> byCode;
  final Map<String, int> dailyCounts;
  final int needsReview;
  final int notDetected;
}

abstract interface class DetectionRepository {
  Future<void> save(DetectionRecord record);
  Future<void> confirmManually(
    String id,
    ResinType resin, {
    required bool corrected,
  });
  Future<List<DetectionRecord>> getRecords({
    DetectionFilter filter = const DetectionFilter(),
  });
  Future<DetectionRecord?> getById(String id);
  Future<DetectionStatistics> getStatistics({DateTime? from, DateTime? to});
  Future<void> softDelete(String id);
}

abstract interface class ResinCatalogRepository {
  Future<List<ResinType>> getAll();
  Future<ResinType?> getByCode(int code);
}
