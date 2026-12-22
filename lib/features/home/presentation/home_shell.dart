import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../../../shared/widgets/ric_illustration.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: _index,
        children: [
          const _HomePage(),
          const _PlaceholderPage(
            icon: Icons.center_focus_strong_rounded,
            title: 'Deteksi',
            message: 'Alur kamera dan pemilihan gambar hadir di Milestone 2. Model AI belum tersedia.',
          ),
          const _PlaceholderPage(
            icon: Icons.history_rounded,
            title: 'Riwayat',
            message: 'Riwayat lokal akan tersedia setelah penyimpanan database di Milestone 3.',
          ),
          const _PlaceholderPage(
            icon: Icons.bar_chart_rounded,
            title: 'Statistik',
            message: 'Statistik akan dihitung dari catatan deteksi lokal pada Milestone 3.',
          ),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (value) => setState(() => _index = value),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Beranda',
        ),
        NavigationDestination(
          icon: Icon(Icons.center_focus_weak_rounded),
          selectedIcon: Icon(Icons.center_focus_strong_rounded),
          label: 'Deteksi',
        ),
        NavigationDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history_rounded),
          label: 'Riwayat',
        ),
        NavigationDestination(
          icon: Icon(Icons.insert_chart_outlined_rounded),
          selectedIcon: Icon(Icons.bar_chart_rounded),
          label: 'Statistik',
        ),
      ],
    ),
  );
}

class _HomePage extends StatelessWidget {
  const _HomePage();
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
    children: [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Halo!', style: Theme.of(context).textTheme.headlineSmall),
                Text(
                  'Siap mengenal kode resin?',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.secondary),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            onPressed: () {},
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      const SizedBox(height: 18),
      const _StatusCard(),
      const SizedBox(height: 20),
      _HeroCard(
        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alur deteksi segera hadir di Milestone 2.'),
          ),
        ),
      ),
      const SizedBox(height: 26),
      Row(
        children: [
          Text('Kode resin', style: Theme.of(context).textTheme.titleLarge),
          const Spacer(),
          Text(
            '7 jenis',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.secondary),
          ),
        ],
      ),
      const SizedBox(height: 12),
      const _RicGrid(),
      const SizedBox(height: 24),
      Text('Aktivitas kamu', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      const _EmptyActivity(),
    ],
  );
}

class _StatusCard extends StatelessWidget {
  const _StatusCard();
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF2D9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.memory_rounded,
              color: Color(0xFF987128),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Model deteksi belum tersedia',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontSize: 13),
                ),
                Text(
                  'Aplikasi tidak membuat prediksi tanpa model.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontSize: 11, color: AppColors.secondary),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.secondary,
            size: 19,
          ),
        ],
      ),
    ),
  );
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.forest, AppColors.primary, AppColors.emerald],
      ),
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .2),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'PLASTIK LEBIH DIPAHAMI',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 9,
                    letterSpacing: .8,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Identifikasi plastik\ndalam satu foto',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: Colors.white, fontSize: 20, height: 1.2),
              ),
              const SizedBox(height: 8),
              Text(
                'Kenali simbol resin pada kemasanmu.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: .82),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: onTap,
                icon: const Icon(Icons.center_focus_strong_rounded, size: 18),
                label: const Text('Mulai deteksi'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.forest,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 2),
        const RicIllustration(compact: true),
      ],
    ),
  );
}

class _RicGrid extends StatelessWidget {
  const _RicGrid();
  static const labels = ['PET', 'HDPE', 'PVC', 'LDPE', 'PP', 'PS', 'OTHER'];
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 9,
    runSpacing: 9,
    children: List.generate(
      7,
      (i) => Container(
        width: (MediaQuery.sizeOf(context).width - 58) / 4,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              '${i + 1}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              labels[i],
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _EmptyActivity extends StatelessWidget {
  const _EmptyActivity();
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.photo_camera_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum ada deteksi',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Hasil yang tersimpan akan muncul di sini.',
                  style: TextStyle(fontSize: 12, color: AppColors.secondary),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: AppColors.primary),
          ),
          const SizedBox(height: 18),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.secondary),
          ),
        ],
      ),
    ),
  );
}
