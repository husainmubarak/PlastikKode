import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../domain/detection_record.dart';
import '../domain/detection_repository.dart';
import '../domain/image_source_service.dart';
import '../../resin_catalog/domain/resin_type.dart';
import '../data/local_image_storage.dart';
import '../domain/inference/inference_result.dart';

class DetectionResultPage extends StatefulWidget {
  const DetectionResultPage({
    super.key,
    required this.imageFile,
    required this.source,
    required this.inference,
    this.repository,
  });
  final File imageFile;
  final CaptureSource source;
  final InferenceResult inference;
  final DetectionRepository? repository;

  @override
  State<DetectionResultPage> createState() => _DetectionResultPageState();
}

class _DetectionResultPageState extends State<DetectionResultPage> {
  int? _manualCode;
  String? _recordId;
  String? _saveError;
  bool _saving = true;
  late final Future<void> _saveFuture;
  File? _storedImage;
  @override
  void initState() {
    super.initState();
    _saveFuture = _saveInitialRecord();
  }

  Future<void> _saveInitialRecord() async {
    final repository = widget.repository;
    if (repository == null) {
      _saving = false;
      return;
    }
    final result = widget.inference;
    final resin = result.resinCode == null
        ? null
        : resinCatalog
              .where((item) => item.code == result.resinCode)
              .firstOrNull;
    final record = DetectionRecord(
      resinCode: resin?.code,
      resinLabel: resin?.abbreviation,
      resinName: resin?.materialName,
      rawOcrText: result.rawOcrText,
      yoloConfidence: result.yoloConfidence,
      ocrConfidence: result.ocrConfidence,
      finalConfidence: result.finalConfidence,
      imageLocalPath: widget.imageFile.path,
      source: widget.source == CaptureSource.camera
          ? DetectionSource.camera
          : DetectionSource.gallery,
      reviewStatus: result.reviewStatus ?? ReviewStatus.notDetected,
      modelVersion: result.modelVersion,
      originalModelResult: jsonEncode({
        'status': result.status.name,
        'resin_code': result.resinCode,
        'raw_ocr_text': result.rawOcrText,
        'yolo_confidence': result.yoloConfidence,
        'ocr_confidence': result.ocrConfidence,
        'final_confidence': result.finalConfidence,
        'message': result.message,
      }),
    );
    try {
      final stored = await const LocalImageStorage().preserve(widget.imageFile);
      _storedImage = stored;
      await repository.save(
        DetectionRecord(
          id: record.id,
          imageLocalPath: stored.path,
          source: record.source,
          reviewStatus: record.reviewStatus,
          resinCode: record.resinCode,
          resinLabel: record.resinLabel,
          resinName: record.resinName,
          rawOcrText: record.rawOcrText,
          yoloConfidence: record.yoloConfidence,
          ocrConfidence: record.ocrConfidence,
          finalConfidence: record.finalConfidence,
          modelVersion: record.modelVersion,
          originalModelResult: record.originalModelResult,
          capturedAt: record.capturedAt,
          createdAt: record.createdAt,
          updatedAt: record.updatedAt,
        ),
      );
      _recordId = record.id;
      if (mounted) setState(() => _saving = false);
    } catch (_) {
      try {
        if (_storedImage != null && await _storedImage!.exists()) {
          await _storedImage!.delete();
        }
      } catch (_) {
        // Keep the original save error visible; an orphaned private image is harmless.
      }
      _saveError = 'Foto atau catatan belum tersimpan ke riwayat lokal.';
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseManualCode() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          children: [
            Text(
              'Pilih kode yang kamu lihat',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Pilihan ini dicatat sebagai input manual, bukan hasil AI.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 14),
            for (var index = 0; index < resinCatalog.length; index++)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.mint,
                  foregroundColor: AppColors.forest,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                title: Text(resinCatalog[index].abbreviation),
                subtitle: Text(resinCatalog[index].materialName),
                onTap: () => Navigator.pop(context, index + 1),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      await _saveFuture;
      final repository = widget.repository;
      final recordId = _recordId;
      if (repository != null && recordId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_saveError ?? 'Foto belum tersimpan.')),
          );
        }
        return;
      }
      if (repository != null && recordId != null) {
        try {
          await repository.confirmManually(
            recordId,
            resinCatalog[selected - 1],
            corrected:
                widget.inference.status == InferenceStatus.detected ||
                widget.inference.status == InferenceStatus.needsReview,
          );
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Pilihan dipilih, tetapi gagal disimpan secara lokal.',
                ),
              ),
            );
          }
          return;
        }
      }
      setState(() => _manualCode = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final manual = _manualCode;
    return Scaffold(
      appBar: AppBar(title: const Text('Tinjau foto')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.file(
                _storedImage ?? widget.imageFile,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.mint,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E8),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFF1E3C6)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.visibility_outlined, color: Color(0xFF987128)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        manual == null
                            ? _statusTitle(widget.inference.status)
                            : 'Pilihan manual: kode $manual',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        manual == null
                            ? _statusMessage(widget.inference)
                            : '${resinCatalog[manual - 1].abbreviation} · ${resinCatalog[manual - 1].materialName}. Pilihan ini berasal dari konfirmasi kamu.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.secondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Detail foto',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 9),
                  _DetailRow(
                    label: 'Sumber',
                    value: widget.source == CaptureSource.camera
                        ? 'Kamera'
                        : 'Galeri',
                  ),
                  _DetailRow(
                    label: 'Status model',
                    value: widget.inference.status.name,
                  ),
                  if (widget.inference.rawOcrText?.isNotEmpty == true)
                    _DetailRow(
                      label: 'Teks OCR',
                      value: widget.inference.rawOcrText!,
                    ),
                  if (widget.inference.finalConfidence != null)
                    _DetailRow(
                      label: 'Keyakinan gabungan',
                      value:
                          '${(widget.inference.finalConfidence! * 100).round()}%',
                    ),
                  if (widget.repository != null)
                    _DetailRow(
                      label: 'Penyimpanan',
                      value: _saving
                          ? 'Menyimpan…'
                          : (_saveError ?? 'Tersimpan lokal'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _chooseManualCode,
            icon: const Icon(Icons.edit_outlined),
            label: Text(
              manual == null
                  ? 'Pilih kode secara manual'
                  : 'Ubah pilihan manual',
            ),
          ),
          const SizedBox(height: 9),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Kembali ke deteksi'),
          ),
          const SizedBox(height: 10),
          Text(
            'Kode resin menunjukkan jenis material dan tidak menjamin material diterima fasilitas daur ulang setempat.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}

String _statusTitle(InferenceStatus status) => switch (status) {
  InferenceStatus.detected => 'Kode terdeteksi',
  InferenceStatus.needsReview => 'Perlu diperiksa',
  InferenceStatus.notDetected => 'Kode tidak ditemukan',
  InferenceStatus.modelUnavailable => 'Model deteksi belum tersedia',
  InferenceStatus.failed => 'Deteksi gagal',
  InferenceStatus.invalidImage => 'Foto tidak dapat diproses',
};

String _statusMessage(InferenceResult result) {
  final code = result.resinCode;
  final resin = code == null
      ? null
      : resinCatalog.where((item) => item.code == code).firstOrNull;
  if (resin != null && result.status == InferenceStatus.detected) {
    return '${resin.abbreviation} · ${resin.materialName}. Hasil berasal dari model pada perangkat.';
  }
  if (result.message?.isNotEmpty == true) return result.message!;
  return switch (result.status) {
    InferenceStatus.detected =>
      'Model memberi hasil tanpa kode resin yang valid.',
    InferenceStatus.needsReview =>
      resin == null
          ? 'Hasil model belum cukup konsisten. Periksa kode secara manual.'
          : 'Kandidat ${resin.abbreviation} perlu diperiksa sebelum dikonfirmasi.',
    InferenceStatus.notDetected =>
      'Tidak ada kode resin yang terbaca pada foto.',
    InferenceStatus.modelUnavailable =>
      'Model YOLO dan OCR belum tersedia pada perangkat.',
    InferenceStatus.failed => 'Terjadi masalah saat memproses foto.',
    InferenceStatus.invalidImage =>
      'Format atau isi foto tidak dapat diproses.',
  };
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.secondary),
          ),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
