import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_config.dart';
import '../domain/inference_availability.dart';
import '../domain/detection_repository.dart';
import '../domain/inference/inference_result.dart';
import '../domain/image_source_service.dart';
import 'camera_capture_page.dart';
import 'detection_result_page.dart';
import '../../sync/data/cloud_sync_service.dart';

class DetectionPage extends StatefulWidget {
  const DetectionPage({
    super.key,
    this.imageSourceService,
    this.detectionRepository,
    this.detectionEngine,
    this.syncService,
  });
  final ImageSourceService? imageSourceService;
  final DetectionRepository? detectionRepository;
  final DetectionEngine? detectionEngine;
  final CloudSyncService? syncService;

  @override
  State<DetectionPage> createState() => _DetectionPageState();
}

class _DetectionPageState extends State<DetectionPage> {
  late final ImageSourceService _imageSource =
      widget.imageSourceService ?? PlatformImageSourceService();
  late final DetectionEngine _detectionEngine =
      widget.detectionEngine ?? const UnavailableDetectionEngine();
  bool _loading = false;

  Future<void> _choose(CaptureSource source) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final file = await _imageSource.pickImage(source);
      if (!mounted) return;
      if (file == null) return;
      final valid = await _validateImage(file);
      if (!mounted) return;
      if (!valid) {
        _message('File foto kosong atau formatnya tidak didukung.');
        return;
      }
      await _showResult(file, source);
    } on PlatformException catch (error) {
      if (mounted) {
        _message(
          error.code.toLowerCase().contains('permission')
              ? 'Izin kamera atau foto ditolak. Periksa pengaturan perangkat.'
              : 'Sumber gambar tidak dapat dibuka. Coba lagi.',
        );
      }
    } on FileSystemException {
      if (mounted) _message('Foto tidak dapat dibaca dari perangkat.');
    } catch (_) {
      if (mounted) _message('Terjadi kendala saat membuka gambar.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCamera() async {
    final file = await Navigator.of(
      context,
    ).push<File>(MaterialPageRoute(builder: (_) => const CameraCapturePage()));
    if (file != null && mounted) {
      await _showResult(file, CaptureSource.camera);
    }
  }

  Future<void> _showResult(File file, CaptureSource source) async {
    setState(() => _loading = true);
    InferenceResult inference;
    try {
      inference = await _detectionEngine.infer(file);
    } catch (_) {
      inference = const InferenceResult(
        status: InferenceStatus.failed,
        message: 'Pipeline inferensi gagal. Coba lagi.',
      );
    }
    if (!mounted) return;
    setState(() => _loading = false);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetectionResultPage(
          imageFile: file,
          source: source,
          repository: widget.detectionRepository,
          inference: inference,
          syncService: widget.syncService,
        ),
      ),
    );
  }

  Future<bool> _validateImage(File file) async {
    final extension = file.path.split('.').last.toLowerCase();
    if (!const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      return false;
    }
    return file.existsSync() && file.lengthSync() > 0;
  }

  void _message(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Deteksi plastik')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Container(
          height: (MediaQuery.sizeOf(context).height * 0.37)
              .clamp(220.0, 280.0)
              .toDouble(),
          decoration: BoxDecoration(
            color: AppColors.forest,
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.forest, AppColors.primary],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.recycling_rounded,
                size: 150,
                color: Colors.white.withValues(alpha: .12),
              ),
              Positioned(
                top: 18,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .78),
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.center_focus_strong_rounded,
                      color: Colors.white,
                      size: 54,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 10,
                left: 14,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'Arahkan kamera ke simbol segitiga dan angka RIC',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Pilih sumber gambar',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 7),
        Text(
          'Pastikan kode resin terlihat fokus dan tidak terpotong.',
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: AppColors.secondary),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _loading ? null : _openCamera,
          icon: _loading
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.photo_camera_rounded),
          label: Text(_loading ? 'Membuka kamera…' : 'Buka kamera'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _loading ? null : () => _choose(CaptureSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Pilih dari galeri'),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _detectionEngine.availability == InferenceAvailability.ready
                        ? 'YOLO dan OCR berjalan offline. Detektor masih eksperimental; periksa hasil sebelum menyimpan identifikasi resin.'
                        : 'Model deteksi belum tersedia. Foto dapat dipilih dan ditinjau, tetapi PlastikKode belum dapat mengenali resin secara otomatis.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
