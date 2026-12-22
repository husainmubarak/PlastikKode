import 'package:flutter/material.dart';

import '../../../app/app_config.dart';

class ResinGuidePage extends StatelessWidget {
  const ResinGuidePage({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Panduan Kode Resin')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Text(
                  'Kenali jenis plastikmu',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Angka pada simbol resin membantu mengenali bahan kemasan. '
                  'Kode tersebut tidak menjamin semua fasilitas menerima '
                  'plastik itu untuk didaur ulang.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.secondary),
                ),
                const SizedBox(height: 18),
                const _ResinGuideCard(
                  code: '1',
                  name: 'PET',
                  icon: Icons.water_drop_rounded,
                  description:
                      'Ringan, kuat, dan umumnya bening. Sering digunakan '
                      'sebagai kemasan minuman.',
                  examples: 'Contoh: botol air mineral dan botol minuman.',
                ),
                const _ResinGuideCard(
                  code: '2',
                  name: 'HDPE',
                  icon: Icons.cleaning_services_rounded,
                  description:
                      'Kuat dan cukup kaku, cocok untuk berbagai kemasan '
                      'kebutuhan rumah tangga.',
                  examples: 'Contoh: botol detergen, botol sampo, dan jeriken.',
                ),
                const _ResinGuideCard(
                  code: '5',
                  name: 'PP',
                  icon: Icons.local_cafe_rounded,
                  description:
                      'Ringan dan relatif tahan panas. Banyak digunakan '
                      'untuk wadah makanan dan minuman.',
                  examples:
                      'Contoh: gelas plastik, wadah makanan, dan tutup botol.',
                ),
                const SizedBox(height: 10),
                Text(
                  'Cara daur ulang yang tepat',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const _RecyclingStep(
                  number: '1',
                  text:
                      'Periksa kode resin dan aturan penerimaan dari bank '
                      'sampah atau fasilitas di daerahmu.',
                ),
                const _RecyclingStep(
                  number: '2',
                  text:
                      'Kosongkan kemasan, bilas sisa isinya, lalu keringkan '
                      'sebelum dipilah.',
                ),
                const _RecyclingStep(
                  number: '3',
                  text:
                      'Pisahkan berdasarkan jenis plastik. Lepas tutup atau '
                      'label hanya jika diminta oleh fasilitas setempat.',
                ),
                const _RecyclingStep(
                  number: '4',
                  text:
                      'Setorkan ke bank sampah atau titik pengumpulan yang '
                      'menerima jenis plastik tersebut. Jangan membakar plastik.',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onContinue,
                child: const Text('Lanjut ke Beranda'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ResinGuideCard extends StatelessWidget {
  const _ResinGuideCard({
    required this.code,
    required this.name,
    required this.icon,
    required this.description,
    required this.examples,
  });

  final String code;
  final String name;
  final IconData icon;
  final String description;
  final String examples;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      code,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      name,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(description),
                const SizedBox(height: 4),
                Text(
                  examples,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.secondary),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _RecyclingStep extends StatelessWidget {
  const _RecyclingStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 27,
          height: 27,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.mint,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
