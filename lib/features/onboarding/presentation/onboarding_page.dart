import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../../../shared/widgets/ric_illustration.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.onStart});
  final VoidCallback onStart;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.eco_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  AppConfig.appName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                Text(
                  '01 / 01',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.secondary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              flex: 5,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.forest,
                      AppColors.primary,
                      AppColors.emerald,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: const Center(child: RicIllustration()),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Kenali jenis plastik,\nlebih mudah.',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Pindai kode resin pada kemasan dan pahami jenis materialnya. Informasi yang jelas untuk pilihan sehari-hari yang lebih bijak.',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: onStart,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Mulai jelajahi'),
                  SizedBox(width: 10),
                  Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextButton(onPressed: onStart, child: const Text('Lewati dulu')),
          ],
        ),
      ),
    ),
  );
}
