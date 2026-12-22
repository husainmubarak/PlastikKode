import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../app/app_config.dart';

class CameraCapturePage extends StatefulWidget {
  const CameraCapturePage({super.key});

  @override
  State<CameraCapturePage> createState() => _CameraCapturePageState();
}

class _CameraCapturePageState extends State<CameraCapturePage>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _initializing = true;
  bool _capturing = false;
  bool _flashOn = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    if (mounted) {
      setState(() {
        _initializing = true;
        _error = null;
      });
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'Kamera tidak tersedia.');
      }
      final camera = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final previous = _controller;
      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      _controller = controller;
      await previous?.dispose();
      await controller.initialize();
      if (mounted) {
        setState(() => _initializing = false);
      }
    } on CameraException catch (error) {
      await _controller?.dispose();
      _controller = null;
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = _cameraError(error.code);
        });
      }
    } catch (_) {
      await _controller?.dispose();
      _controller = null;
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = 'Kamera tidak dapat dibuka. Periksa izin dan coba lagi.';
        });
      }
    }
  }

  String _cameraError(String code) => switch (code) {
    'CameraAccessDenied' || 'CameraAccessDeniedWithoutPrompt' =>
      'Izin kamera ditolak. Aktifkan izin kamera dari pengaturan perangkat.',
    'NoCamera' => 'Perangkat ini tidak memiliki kamera yang tersedia.',
    _ => 'Kamera tidak dapat dibuka. Periksa izin dan coba lagi.',
  };

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final next = !_flashOn;
    try {
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashOn = next);
    } on CameraException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Flash tidak tersedia pada kamera ini.'),
          ),
        );
      }
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _capturing) {
      return;
    }
    setState(() => _capturing = true);
    try {
      final captured = await controller.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop(File(captured.path));
    } on CameraException {
      if (mounted) {
        setState(() => _capturing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto gagal diambil. Silakan coba lagi.'),
          ),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _controller?.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0B1710),
    appBar: AppBar(
      title: const Text('Foto kode resin'),
      foregroundColor: Colors.white,
      backgroundColor: const Color(0xFF0B1710),
      actions: [
        IconButton(
          onPressed: _initializing ? null : _toggleFlash,
          tooltip: _flashOn ? 'Matikan flash' : 'Nyalakan flash',
          icon: Icon(
            _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: _cameraBody(),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 16, 24, 10),
            child: Text(
              'Jaga simbol tetap fokus dan sisakan sedikit ruang di sekelilingnya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, height: 1.4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 18, top: 4),
            child: IconButton.filled(
              onPressed: _initializing || _error != null || _capturing
                  ? null
                  : _capture,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.emerald,
                foregroundColor: AppColors.forest,
                disabledBackgroundColor: Colors.white24,
                minimumSize: const Size(74, 74),
              ),
              tooltip: 'Ambil foto',
              icon: _capturing
                  ? const SizedBox.square(
                      dimension: 28,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : const Icon(Icons.camera_alt_rounded, size: 34),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _cameraBody() {
    final controller = _controller;
    if (_initializing) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.emerald),
            SizedBox(height: 14),
            Text('Menyiapkan kamera…', style: TextStyle(color: Colors.white)),
          ],
        ),
      );
    }
    if (_error != null ||
        controller == null ||
        !controller.value.isInitialized) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white70,
                size: 44,
              ),
              const SizedBox(height: 12),
              Text(
                _error ?? 'Kamera belum siap.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, height: 1.4),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _initializeCamera,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(controller),
        IgnorePointer(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                margin: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .8),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
