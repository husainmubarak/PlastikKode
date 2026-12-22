import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../../../shared/widgets/ric_illustration.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.onStart});
  final VoidCallback onStart;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 700;
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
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
              SizedBox(height: compact ? 20 : 28),
              Container(
                height: compact ? 190 : 340,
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
                child: const Center(child: FittedBox(child: RicIllustration())),
              ),
              SizedBox(height: compact ? 22 : 30),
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
              const SizedBox(height: 22),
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
            ],
          );
        },
      ),
    ),
  );
}
