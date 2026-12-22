import 'package:flutter/material.dart';

import '../features/home/presentation/home_shell.dart';
import '../features/onboarding/presentation/onboarding_page.dart';
import 'app_theme.dart';

class PlastikKodeApp extends StatefulWidget {
  const PlastikKodeApp({super.key});
  @override
  State<PlastikKodeApp> createState() => _PlastikKodeAppState();
}

class _PlastikKodeAppState extends State<PlastikKodeApp> {
  bool _started = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PlastikKode',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: _started
        ? const HomeShell()
        : OnboardingPage(onStart: () => setState(() => _started = true)),
  );
}
