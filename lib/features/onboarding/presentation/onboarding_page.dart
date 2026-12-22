import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../../../shared/widgets/recycling_drop_illustration.dart';
import 'resin_guide_page.dart';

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
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.mint,
                  child: Icon(
                    Icons.recycling_rounded,
                    color: AppColors.primary,
                    size: 25,
                  ),
                ),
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
                child: const Center(child: RecyclingDropIllustration()),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Jangan Asal Buang Plastikmu.',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Cek kode resin di balik kemasan dan temukan cara daur ulang yang tepat demi lingkungan yang lebih bersih.',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => ResinGuidePage(
                    onContinue: () {
                      Navigator.of(context).pop();
                      onStart();
                    },
                  ),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Baca Panduan'),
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
