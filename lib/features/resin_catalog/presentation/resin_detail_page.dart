import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../domain/resin_type.dart';

class ResinDetailPage extends StatelessWidget {
  const ResinDetailPage({super.key, required this.resin});
  final ResinType resin;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Kode resin ${resin.code}')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          height: 190,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.forest, AppColors.emerald],
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.change_history_rounded,
                  color: Colors.white.withValues(alpha: .9),
                  size: 60,
                ),
                Text(
                  '${resin.code}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  resin.abbreviation,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          resin.nameInIndonesian,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          resin.materialName,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: AppColors.secondary),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tentang material',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(resin.description),
                const SizedBox(height: 18),
                Text(
                  'Contoh penggunaan umum',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final item in resin.commonExamples)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(item)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: AppColors.mint,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.recycling_outlined, color: AppColors.forest),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan daur ulang',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 5),
                      Text(resin.recyclingNote),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Kode RIC menunjukkan jenis resin. Kode ini bukan jaminan suatu fasilitas menerima material untuk didaur ulang.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.secondary),
        ),
      ],
    ),
  );
}
