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
  final List<_ScanRecord> _scans = [];

  void _recordScan(String material) {
    setState(() {
      _scans.insert(
        0,
        _ScanRecord(material: material, scannedAt: DateTime.now()),
      );
      _index = 2;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: _index,
        children: [
          _HomePage(onStartDetection: () => setState(() => _index = 1)),
          _DetectionPage(onDetectionResult: _recordScan),
          _HistoryPage(
            scans: _scans,
            onSync: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Riwayat tersimpan di perangkat. Sinkronisasi cloud belum tersedia.',
                ),
              ),
            ),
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
      ],
    ),
  );
}

class _HomePage extends StatelessWidget {
  const _HomePage({required this.onStartDetection});
  final VoidCallback onStartDetection;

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
      _HeroCard(onTap: onStartDetection),
      const SizedBox(height: 26),
      Row(
        children: [
          Text('Kode resin', style: Theme.of(context).textTheme.titleLarge),
          const Spacer(),
          Text(
            '3 jenis',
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
  static const labels = ['PET', 'HDPE', 'PP'];
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 9,
    runSpacing: 9,
    children: List.generate(
      labels.length,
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

class _ScanRecord {
  const _ScanRecord({required this.material, required this.scannedAt});

  final String material;
  final DateTime scannedAt;
}

class _DetectionPage extends StatelessWidget {
  const _DetectionPage({required this.onDetectionResult});

  final ValueChanged<String> onDetectionResult;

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
            child: const Icon(
              Icons.center_focus_strong_rounded,
              size: 34,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 18),
          Text('Deteksi', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Alur kamera dan pemilihan gambar hadir di Milestone 2. '
            'Model AI belum tersedia.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.secondary),
          ),
        ],
      ),
    ),
  );
}

class _HistoryPage extends StatefulWidget {
  const _HistoryPage({required this.scans, required this.onSync});

  final List<_ScanRecord> scans;
  final VoidCallback onSync;

  @override
  State<_HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<_HistoryPage> {
  static const _filters = ['Semua', 'PET', 'HDPE', 'PP'];
  final _searchController = TextEditingController();
  String _selectedFilter = 'Semua';
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleScans = widget.scans.where((scan) {
      final matchesFilter =
          _selectedFilter == 'Semua' || scan.material == _selectedFilter;
      final matchesQuery =
          scan.material.toLowerCase().contains(_query.toLowerCase()) ||
          _formatDateTime(scan.scannedAt)
              .toLowerCase()
              .contains(_query.toLowerCase());
      return matchesFilter && matchesQuery;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Riwayat & Statistik',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            OutlinedButton.icon(
              onPressed: widget.onSync,
              icon: const Icon(Icons.sync_rounded, size: 18),
              label: const Text('Sinkronkan'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value.trim()),
          decoration: InputDecoration(
            hintText: 'Cari riwayat pemindaian',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final filter in _filters)
              ChoiceChip(
                label: Text(filter),
                selected: _selectedFilter == filter,
                onSelected: (_) => setState(() => _selectedFilter = filter),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _WeeklyTrend(scans: widget.scans),
        const SizedBox(height: 22),
        Text(
          'Daftar Pemindaian',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (visibleScans.isEmpty)
          _HistoryEmpty(isFiltered: widget.scans.isNotEmpty)
        else
          for (final scan in visibleScans) _ScanTile(scan: scan),
      ],
    );
  }
}

class _WeeklyTrend extends StatelessWidget {
  const _WeeklyTrend({required this.scans});

  final List<_ScanRecord> scans;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = List.generate(
      7,
      (index) => DateTime(today.year, today.month, today.day - 6 + index),
    );
    final counts = days
        .map(
          (day) => scans
              .where(
                (scan) =>
                    scan.scannedAt.year == day.year &&
                    scan.scannedAt.month == day.month &&
                    scan.scannedAt.day == day.day,
              )
              .length,
        )
        .toList();
    final maxCount = counts.fold<int>(
      0,
      (max, count) => count > max ? count : max,
    );
    const weekdayLabels = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tren Pemindaian 7 Hari Terakhir',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Total pemindaian: ${scans.length}',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 112,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var index = 0; index < days.length; index++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${counts[index]}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.secondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: maxCount == 0
                                  ? 5
                                  : 8 + (counts[index] / maxCount * 52),
                              decoration: BoxDecoration(
                                color: counts[index] == 0
                                    ? AppColors.mint
                                    : AppColors.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              weekdayLabels[days[index].weekday % 7],
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({required this.scan});

  final _ScanRecord scan;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: AppColors.mint,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.recycling_rounded, color: AppColors.primary),
      ),
      title: Text('Pemindaian ${scan.material}'),
      subtitle: Text(_formatDateTime(scan.scannedAt)),
      trailing: const Icon(Icons.chevron_right_rounded),
    ),
  );
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty({required this.isFiltered});

  final bool isFiltered;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 30),
    child: Column(
      children: [
        const Icon(Icons.history_rounded, size: 42, color: AppColors.secondary),
        const SizedBox(height: 10),
        Text(
          isFiltered ? 'Riwayat tidak ditemukan' : 'Belum ada pemindaian',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          isFiltered
              ? 'Coba kata kunci atau kelompok lain.'
              : 'Catatan dari menu Deteksi akan muncul di sini.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.secondary),
        ),
      ],
    ),
  );
}

String _formatDateTime(DateTime value) {
  final date =
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';
  final time =
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
  return '$date • $time';
}
