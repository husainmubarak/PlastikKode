import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../../../shared/widgets/ric_illustration.dart';
import '../../detection/domain/detection_repository.dart';
import '../../detection/domain/inference_availability.dart';
import '../../detection/domain/detection_record.dart';
import '../../detection/presentation/detection_page.dart';
import '../../history/presentation/history_page.dart';
import '../../resin_catalog/domain/resin_type.dart';
import '../../resin_catalog/presentation/resin_detail_page.dart';
import '../../statistics/presentation/statistics_page.dart';
import '../../settings/presentation/settings_page.dart';
import '../../sync/data/cloud_sync_service.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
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
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _historyKey = GlobalKey<HistoryPageState>();
  final _statisticsKey = GlobalKey<StatisticsPageState>();

  void _selectTab(int value) {
    setState(() => _index = value);
    if (value == 2) _historyKey.currentState?.reload();
    if (value == 3) _statisticsKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: _index,
        children: [
          _HomePage(
            repository: widget.detectionRepository,
            catalogRepository: widget.resinCatalogRepository,
            onDetect: () => _selectTab(1),
            onSettings: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsPage(syncService: widget.syncService),
              ),
            ),
            startupError: widget.startupError,
            modelReady:
                widget.detectionEngine?.availability ==
                InferenceAvailability.ready,
          ),
          DetectionPage(
            detectionRepository: widget.detectionRepository,
            detectionEngine: widget.detectionEngine,
            syncService: widget.syncService,
          ),
          HistoryPage(
            key: _historyKey,
            repository: widget.detectionRepository,
            syncService: widget.syncService,
          ),
          StatisticsPage(
            key: _statisticsKey,
            repository: widget.detectionRepository,
          ),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: _selectTab,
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
  const _HomePage({
    required this.repository,
    required this.catalogRepository,
    required this.onDetect,
    required this.onSettings,
    required this.modelReady,
    this.startupError,
  });
  final DetectionRepository? repository;
  final ResinCatalogRepository? catalogRepository;
  final VoidCallback onDetect;
  final VoidCallback onSettings;
  final bool modelReady;
  final String? startupError;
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
          IconButton(
            onPressed: onSettings,
            tooltip: 'Profil dan pengaturan',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            icon: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.mint,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: AppColors.forest,
                size: 23,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      _StatusCard(startupError: startupError, modelReady: modelReady),
      const SizedBox(height: 20),
      _HeroCard(onTap: onDetect),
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
      _RicGrid(
        catalogRepository: catalogRepository,
        onSelected: (resin) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResinDetailPage(resin: resin),
          ),
        ),
      ),
      const SizedBox(height: 24),
      Text('Aktivitas kamu', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      _RecentActivity(repository: repository),
    ],
  );
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({this.startupError, required this.modelReady});
  final String? startupError;
  final bool modelReady;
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
                  startupError ??
                      (modelReady
                          ? 'Model deteksi siap digunakan'
                          : 'Model deteksi belum tersedia'),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontSize: 13),
                ),
                Text(
                  startupError != null
                      ? 'Fitur inti mungkin tidak dapat menyimpan catatan.'
                      : modelReady
                      ? 'YOLO dan OCR berjalan di perangkat secara offline. Hasil tetap perlu diperiksa.'
                      : 'Aplikasi tidak membuat prediksi tanpa model.',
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final showIllustration = constraints.maxWidth >= 370;
      return Container(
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
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontSize: 20,
                      height: 1.2,
                    ),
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
                    icon: const Icon(
                      Icons.center_focus_strong_rounded,
                      size: 18,
                    ),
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
            if (showIllustration) ...[
              const SizedBox(width: 4),
              const RicIllustration(compact: true),
            ],
          ],
        ),
      );
    },
  );
}

class _RicGrid extends StatelessWidget {
  const _RicGrid({required this.catalogRepository, required this.onSelected});
  final ResinCatalogRepository? catalogRepository;
  final ValueChanged<ResinType> onSelected;
  @override
  Widget build(BuildContext context) => FutureBuilder<List<ResinType>>(
    future: catalogRepository?.getAll() ?? Future.value(resinCatalog),
    builder: (context, snapshot) => LayoutBuilder(
      builder: (context, constraints) {
        final resins = snapshot.data ?? resinCatalog;
        const columns = 4;
        const gap = 9.0;
        final tileWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: List.generate(
            resins.length,
            (i) => SizedBox(
              width: tileWidth,
              child: InkWell(
                borderRadius: BorderRadius.circular(17),
                onTap: () => onSelected(resins[i]),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 11,
                    horizontal: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${resins[i].code}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          resins[i].abbreviation,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.repository});
  final DetectionRepository? repository;
  @override
  Widget build(BuildContext context) => FutureBuilder<DetectionStatistics>(
    future:
        repository?.getStatistics() ??
        Future.value(
          const DetectionStatistics(
            total: 0,
            byCode: {},
            dailyCounts: {},
            needsReview: 0,
            notDetected: 0,
          ),
        ),
    builder: (context, snapshot) {
      final total = snapshot.data?.total ?? 0;
      return Column(
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.mint,
                child: Icon(Icons.insights_rounded, color: AppColors.primary),
              ),
              title: Text('$total catatan tersimpan'),
              subtitle: const Text(
                'Jumlah aktivitas deteksi di perangkat ini.',
              ),
            ),
          ),
          FutureBuilder<List<DetectionRecord>>(
            future:
                repository?.getRecords() ??
                Future.value(const <DetectionRecord>[]),
            builder: (context, recordSnapshot) {
              final records = recordSnapshot.data ?? const <DetectionRecord>[];
              if (records.isEmpty) {
                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.photo_camera_outlined,
                      color: AppColors.primary,
                    ),
                    title: const Text('Belum ada deteksi'),
                    subtitle: const Text(
                      'Hasil yang tersimpan akan muncul di sini.',
                    ),
                  ),
                );
              }
              return Column(
                children: records
                    .take(2)
                    .map(
                      (record) => Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.mint,
                            child: Icon(
                              Icons.recycling,
                              color: AppColors.primary,
                            ),
                          ),
                          title: Text(
                            record.resinLabel ?? 'Kode belum dikenali',
                          ),
                          subtitle: Text(
                            record.reviewStatus == ReviewStatus.notDetected
                                ? 'Model belum tersedia'
                                : 'Tersimpan di perangkat',
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      );
    },
  );
}
