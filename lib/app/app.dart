import 'package:flutter/material.dart';

import '../features/home/presentation/home_shell.dart';
import '../features/onboarding/presentation/onboarding_page.dart';
import '../features/detection/domain/detection_repository.dart';
import 'app_config.dart';
import 'app_theme.dart';

class PlastikKodeApp extends StatefulWidget {
  const PlastikKodeApp({
    super.key,
    this.detectionRepository,
    this.resinCatalogRepository,
    this.startupError,
  });
  final DetectionRepository? detectionRepository;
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
            resinCatalogRepository: widget.resinCatalogRepository,
            startupError: widget.startupError,
          )
        : OnboardingPage(onStart: () => setState(() => _started = true)),
  );
}
