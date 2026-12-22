import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../../detection/domain/detection_repository.dart';
import '../../resin_catalog/domain/resin_type.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key, required this.repository});
  final DetectionRepository? repository;
  @override
  StatisticsPageState createState() => StatisticsPageState();
}

class StatisticsPageState extends State<StatisticsPage> {
  int _days = 30;
  Future<DetectionStatistics>? _statistics;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    final now = DateTime.now().toUtc();
    final future =
        widget.repository?.getStatistics(
          from: now.subtract(Duration(days: _days - 1)),
          to: now,
        ) ??
        Future.value(
          const DetectionStatistics(
            total: 0,
            byCode: {},
            dailyCounts: {},
            needsReview: 0,
            notDetected: 0,
          ),
        );
    setState(() {
      _statistics = future;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Statistik lokal'),
      automaticallyImplyLeading: false,
    ),
    body: FutureBuilder<DetectionStatistics>(
      future: _statistics,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Statistik gagal dimuat.'));
        }
        final data = snapshot.data!;
        final categorizedTotal = data.byCode.values.fold<int>(
          0,
          (sum, count) => sum + count,
        );
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 7, label: Text('7 hari')),
                ButtonSegment(value: 30, label: Text('30 hari')),
                ButtonSegment(value: 90, label: Text('90 hari')),
              ],
              selected: {_days},
              onSelectionChanged: (value) {
                _days = value.first;
                reload();
              },
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total deteksi',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.secondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${data.total}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _StatusCount(
                            label: 'Perlu diperiksa',
                            count: data.needsReview,
                            color: const Color(0xFF987128),
                          ),
                        ),
                        Expanded(
                          child: _StatusCount(
                            label: 'Model belum ada',
                            count: data.notDetected,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Sebaran kode resin',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: data.byCode.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Belum ada kode yang dikonfirmasi.'),
                      )
                    : Column(
                        children: resinCatalog.map((resin) {
                          final count = data.byCode[resin.code] ?? 0;
                          final ratio = categorizedTotal == 0
                              ? 0.0
                              : count / categorizedTotal;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '${resin.code} · ${resin.abbreviation}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text('$count · ${(ratio * 100).round()}%'),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                LinearProgressIndicator(
                                  value: ratio,
                                  color: AppColors.primary,
                                  backgroundColor: AppColors.mint,
                                  minHeight: 7,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Aktivitas harian',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Aktivitas deteksi di perangkat ini, bukan gambaran komposisi sampah lingkungan.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: data.dailyCounts.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Belum ada aktivitas pada periode ini.'),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: data.dailyCounts.entries
                            .toList()
                            .reversed
                            .take(7)
                            .map(
                              (entry) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(width: 92, child: Text(entry.key)),
                                    Expanded(
                                      child: LinearProgressIndicator(
                                        value:
                                            entry.value /
                                            data.dailyCounts.values.reduce(
                                              (a, b) => a > b ? a : b,
                                            ),
                                        color: AppColors.emerald,
                                        backgroundColor: AppColors.mint,
                                        minHeight: 8,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text('${entry.value}'),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _StatusCount extends StatelessWidget {
  const _StatusCount({
    required this.label,
    required this.count,
    required this.color,
  });
  final String label;
  final int count;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$count',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      Text(
        label,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: AppColors.secondary),
      ),
    ],
  );
}
