import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../../detection/domain/detection_record.dart';
import '../../detection/domain/detection_repository.dart';
import '../../resin_catalog/domain/resin_type.dart';
import '../../sync/data/cloud_sync_service.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.repository, this.syncService});
  final DetectionRepository? repository;
  final CloudSyncService? syncService;
  @override
  HistoryPageState createState() => HistoryPageState();
}

class HistoryPageState extends State<HistoryPage> {
  final _search = TextEditingController();
  int? _code;
  ReviewStatus? _status;
  DateTimeRange? _dateRange;
  Future<List<DetectionRecord>>? _records;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    final repository = widget.repository;
    final future =
        repository?.getRecords(
          filter: DetectionFilter(
            resinCode: _code,
            reviewStatus: _status,
            query: _search.text,
            from: _dateRange?.start.toUtc(),
            to: _dateRange == null
                ? null
                : DateTime.utc(
                    _dateRange!.end.year,
                    _dateRange!.end.month,
                    _dateRange!.end.day,
                    23,
                    59,
                    59,
                    999,
                  ),
          ),
        ) ??
        Future.value(const <DetectionRecord>[]);
    setState(() {
      _records = future;
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Riwayat deteksi'),
      automaticallyImplyLeading: false,
      actions: [
        IconButton(
          onPressed: reload,
          tooltip: 'Muat ulang',
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: TextField(
            controller: _search,
            onChanged: (_) => reload(),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Cari singkatan atau teks OCR',
              isDense: true,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int?>(
                  initialValue: _code,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kode',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Semua kode'),
                    ),
                    ...resinCatalog.map(
                      (r) => DropdownMenuItem<int?>(
                        value: r.code,
                        child: Text('${r.code} · ${r.abbreviation}'),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    _code = value;
                    reload();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<ReviewStatus?>(
                  initialValue: _status,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem<ReviewStatus?>(
                      value: null,
                      child: Text('Semua status'),
                    ),
                    DropdownMenuItem(
                      value: ReviewStatus.confirmed,
                      child: Text('Terkonfirmasi'),
                    ),
                    DropdownMenuItem(
                      value: ReviewStatus.needsReview,
                      child: Text('Perlu diperiksa'),
                    ),
                    DropdownMenuItem(
                      value: ReviewStatus.notDetected,
                      child: Text('Tidak ditemukan'),
                    ),
                  ],
                  onChanged: (value) {
                    _status = value;
                    reload();
                  },
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDateRange,
                  icon: const Icon(Icons.date_range_rounded, size: 18),
                  label: Text(
                    _dateRange == null
                        ? 'Semua tanggal'
                        : '${_date(_dateRange!.start)} ? ${_date(_dateRange!.end)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                  ),
                ),
              ),
              if (_dateRange != null)
                IconButton(
                  onPressed: () {
                    _dateRange = null;
                    reload();
                  },
                  tooltip: 'Hapus filter tanggal',
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<DetectionRecord>>(
            future: _records,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return _MessageState(
                  icon: Icons.error_outline_rounded,
                  text: 'Riwayat lokal gagal dimuat.',
                  action: 'Coba lagi',
                  onTap: reload,
                );
              }
              final records = snapshot.data ?? const [];
              if (records.isEmpty) {
                return _MessageState(
                  icon: Icons.history_rounded,
                  text: 'Belum ada catatan deteksi.',
                  action: 'Ambil atau pilih foto dari tab Deteksi',
                  onTap: null,
                );
              }
              return RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: records.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => _RecordCard(
                    record: records[index],
                    onOpen: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            _HistoryRecordDetail(record: records[index]),
                      ),
                    ),
                    onDelete: () => _confirmDelete(records[index]),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Future<void> _confirmDelete(DetectionRecord record) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: const Text('Catatan akan disembunyikan dari riwayat lokal.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await widget.repository?.softDelete(record.id);
      final sync = widget.syncService;
      if (sync != null && sync.syncEnabled && sync.isAuthenticated) {
        unawaited(sync.syncNow());
      }
      if (mounted) reload();
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _dateRange,
    );
    if (selected != null) {
      _dateRange = selected;
      reload();
    }
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.onOpen,
    required this.onDelete,
  });
  final DetectionRecord record;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Image.file(
            File(record.imageLocalPath),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: AppColors.mint,
              child: Icon(Icons.image_outlined, color: AppColors.primary),
            ),
          ),
        ),
      ),
      title: Text(
        record.resinLabel ?? 'Kode belum dikenali',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${_date(record.capturedAt)} · ${_statusText(record)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: onOpen,
      trailing: PopupMenuButton<String>(
        onSelected: (value) {
          if (value == 'delete') {
            onDelete();
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'delete', child: Text('Hapus')),
        ],
      ),
    ),
  );
}

class _HistoryRecordDetail extends StatelessWidget {
  const _HistoryRecordDetail({required this.record});
  final DetectionRecord record;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail catatan')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Image.file(
              File(record.imageLocalPath),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: AppColors.mint,
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 46,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          record.resinLabel ?? 'Kode belum dikenali',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (record.resinName != null)
          Text(
            record.resinName!,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.secondary),
          ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _DetailLine(label: 'Status', value: _statusText(record)),
                _DetailLine(
                  label: 'Sumber',
                  value: record.source == DetectionSource.camera
                      ? 'Kamera'
                      : 'Galeri',
                ),
                _DetailLine(label: 'Tanggal', value: _date(record.capturedAt)),
                _DetailLine(
                  label: 'Status sinkronisasi',
                  value: record.syncStatus.name,
                ),
                if (record.rawOcrText != null)
                  _DetailLine(label: 'Teks OCR', value: record.rawOcrText!),
                if (record.finalConfidence != null)
                  _DetailLine(
                    label: 'Estimasi model',
                    value: '${(record.finalConfidence! * 100).round()}%',
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Confidence model adalah estimasi bantuan dan dapat keliru.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.secondary),
        ),
      ],
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.secondary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(value, textAlign: TextAlign.end)),
      ],
    ),
  );
}

String _date(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
String _statusText(DetectionRecord record) => switch (record.reviewStatus) {
  ReviewStatus.confirmed =>
    record.isManuallyCorrected
        ? 'Dikoreksi manual'
        : record.modelVersion == null
        ? 'Terkonfirmasi manual'
        : 'Terdeteksi',
  ReviewStatus.needsReview => 'Perlu diperiksa',
  ReviewStatus.notDetected => 'Model belum tersedia',
};

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.text,
    required this.action,
    required this.onTap,
  });
  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 46, color: AppColors.primary),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (action != null) ...[
            const SizedBox(height: 8),
            Text(
              action!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.secondary),
            ),
          ],
          if (onTap != null) ...[
            TextButton(onPressed: onTap, child: const Text('Muat ulang')),
          ],
        ],
      ),
    ),
  );
}
