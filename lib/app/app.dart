import 'package:flutter/material.dart';

import '../features/home/presentation/home_shell.dart';
import '../features/onboarding/presentation/onboarding_page.dart';
import '../features/detection/domain/detection_repository.dart';
import '../features/detection/domain/inference_availability.dart';
import '../features/sync/data/cloud_sync_service.dart';
import 'app_config.dart';
import 'app_theme.dart';

class PlastikKodeApp extends StatefulWidget {
  const PlastikKodeApp({
    super.key,
    this.detectionRepository,
    this.detectionEngine,
    this.syncService,
    this.resinCatalogRepository,
    this.startupError,
  });
  final DetectionRepository? detectionRepository;
  final DetectionEngine? detectionEngine;
  final CloudSyncService? syncService;
  final ResinCatalogRepository? resinCatalogRepository;
  final String? startupError;
  @override
  State<PlastikKodeApp> createState() => _PlastikKodeAppState();
}

class _PlastikKodeAppState extends State<PlastikKodeApp> {
  bool _started = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: AppConfig.appName,
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: _started
        ? HomeShell(
            detectionRepository: widget.detectionRepository,
            detectionEngine: widget.detectionEngine,
            syncService: widget.syncService,
            resinCatalogRepository: widget.resinCatalogRepository,
            startupError: widget.startupError,
          )
        : OnboardingPage(onStart: () => setState(() => _started = true)),
  );
}
