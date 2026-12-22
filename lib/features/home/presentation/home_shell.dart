import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/app_config.dart';
import '../../notifications/data/daily_tips_notification_service.dart';
import '../../notifications/presentation/notification_center_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.notificationService});

  final DailyTipsNotificationService? notificationService;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _scanHistoryKey = 'offline_scan_history_v1';
  late final DailyTipsNotificationService _notificationService =
      widget.notificationService ?? LocalDailyTipsNotificationService();
  int _index = 0;
  final List<_ScanRecord> _scans = [];
  Future<void> _scanSaveQueue = Future<void>.value();
  bool _scanHistoryLoaded = false;
  bool _scanHistoryReadFailed = false;
  String _profileName = 'Pengguna';
  String _profileLocation = '';
  String? _profilePhotoPath;
  bool _dailyTipsEnabled = false;
  bool _notificationBusy = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final scansRecordedWhileLoading = List<_ScanRecord>.of(_scans);
    List<_ScanRecord> savedScans;
    var historyLoadFailed = false;
    try {
      savedScans = _decodeScanHistory(preferences.getString(_scanHistoryKey));
    } on FormatException catch (error, stackTrace) {
      debugPrint('Could not read local scan history: $error\n$stackTrace');
      savedScans = [];
      historyLoadFailed = true;
    }
    if (!mounted) return;
    setState(() {
      _profileName = preferences.getString('profile_name') ?? 'Pengguna';
      _profileLocation = preferences.getString('profile_location') ?? '';
      _profilePhotoPath = preferences.getString('profile_photo_path');
      _dailyTipsEnabled = preferences.getBool('daily_tips_enabled') ?? false;
      _scans
        ..clear()
        ..addAll(savedScans)
        ..addAll(scansRecordedWhileLoading)
        ..sort((first, second) {
          return second.scannedAt.compareTo(first.scannedAt);
        });
      _scanHistoryLoaded = true;
      _scanHistoryReadFailed = historyLoadFailed;
    });
    if (historyLoadFailed) {
      _showNotificationMessage('Riwayat pemindaian lokal tidak dapat dibaca.');
    } else if (scansRecordedWhileLoading.isNotEmpty) {
      _queueScanHistorySave();
    }
  }

  List<_ScanRecord> _decodeScanHistory(String? encodedHistory) {
    if (encodedHistory == null || encodedHistory.isEmpty) return [];

    final decoded = jsonDecode(encodedHistory);
    if (decoded is! List<dynamic>) {
      throw const FormatException('Local scan history must be a list.');
    }

    return decoded.map((entry) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('A local scan record is invalid.');
      }
      final material = entry['material'];
      final scannedAt = entry['scannedAt'];
      if (material is! String || scannedAt is! String) {
        throw const FormatException('A local scan record is incomplete.');
      }
      final date = DateTime.tryParse(scannedAt);
      if (material.trim().isEmpty || date == null) {
        throw const FormatException('A local scan record is invalid.');
      }
      return _ScanRecord(material: material, scannedAt: date);
    }).toList();
  }

  void _queueScanHistorySave() {
    if (!_scanHistoryLoaded) return;
    if (_scanHistoryReadFailed) {
      _showNotificationMessage(
        'Riwayat lokal bermasalah; pemindaian baru belum dapat disimpan.',
      );
      return;
    }
    final encoded = jsonEncode(
      _scans.map((scan) => scan.toJson()).toList(growable: false),
    );
    _scanSaveQueue = _scanSaveQueue
        .then((_) async {
          final preferences = await SharedPreferences.getInstance();
          final saved = await preferences.setString(_scanHistoryKey, encoded);
          if (!saved) throw StateError('Local scan history was not saved.');
        })
        .catchError((Object error, StackTrace stackTrace) {
          debugPrint('Could not save local scan history: $error\n$stackTrace');
          if (mounted) {
            _showNotificationMessage(
              'Pemindaian belum berhasil disimpan di perangkat.',
            );
          }
        });
  }

  Future<bool> _setDailyTips(bool enabled) async {
    if (_notificationBusy || enabled == _dailyTipsEnabled) {
      return _dailyTipsEnabled;
    }
    setState(() => _notificationBusy = true);
    try {
      if (!enabled) {
        await _notificationService.disableDailyTips();
        final preferences = await SharedPreferences.getInstance();
        final saved = await preferences.setBool('daily_tips_enabled', false);
        if (!saved) throw StateError('Notification setting was not saved.');
        if (!mounted) return _dailyTipsEnabled;
        setState(() => _dailyTipsEnabled = false);
        _showNotificationMessage('Tips harian dimatikan.');
        return false;
      }

      final granted = await _notificationService.enableDailyTips();
      if (!mounted) return _dailyTipsEnabled;
      if (!granted) {
        _showNotificationMessage(
          'Izin notifikasi belum diberikan. Ubah izinnya di pengaturan perangkat.',
        );
        return _dailyTipsEnabled;
      }
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setBool('daily_tips_enabled', true);
      if (!saved) throw StateError('Notification setting was not saved.');
      if (!mounted) return _dailyTipsEnabled;
      setState(() => _dailyTipsEnabled = true);
      _showNotificationMessage(
        'Tips daur ulang harian aktif. Notifikasi dijadwalkan pukul 09.00.',
      );
      return true;
    } on StateError {
      if (mounted) {
        _showNotificationMessage('Notifikasi gagal diatur. Coba lagi.');
      }
      return _dailyTipsEnabled;
    } on PlatformException {
      if (mounted) {
        _showNotificationMessage(
          'Pengaturan notifikasi perangkat gagal dibuka.',
        );
      }
      return _dailyTipsEnabled;
    } on Exception {
      if (mounted) {
        _showNotificationMessage('Notifikasi gagal diatur. Coba lagi.');
      }
      return _dailyTipsEnabled;
    } finally {
      if (mounted) setState(() => _notificationBusy = false);
    }
  }

  Future<void> _openNotifications() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NotificationCenterPage(
        scanCount: _scans.length,
        tipsEnabled: _dailyTipsEnabled,
        onToggleTips: _setDailyTips,
      ),
    ),
  );

  Future<void> _notifyMilestone(int totalScans) async {
    try {
      await _notificationService.showScanMilestone(totalScans);
    } on StateError {
      if (mounted) {
        _showNotificationMessage(
          'Pencapaian dicatat, tetapi notifikasi gagal.',
        );
      }
    } on PlatformException {
      if (mounted) {
        _showNotificationMessage(
          'Pencapaian dicatat, tetapi notifikasi gagal.',
        );
      }
    } on Exception {
      if (mounted) {
        _showNotificationMessage(
          'Pencapaian dicatat, tetapi notifikasi gagal.',
        );
      }
    }
  }

  void _showNotificationMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveProfile({
    required String name,
    required String location,
    required String? photoPath,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final nameSaved = await preferences.setString('profile_name', name);
    final locationSaved = await preferences.setString(
      'profile_location',
      location,
    );
    if (photoPath == null) {
      if (preferences.containsKey('profile_photo_path')) {
        final photoRemoved = await preferences.remove('profile_photo_path');
        if (!photoRemoved) {
          throw StateError('Profile photo path was not cleared.');
        }
      }
    } else {
      final photoSaved = await preferences.setString(
        'profile_photo_path',
        photoPath,
      );
      if (!photoSaved) throw StateError('Profile photo path was not saved.');
    }
    if (!nameSaved || !locationSaved) {
      throw StateError('Profile details were not saved.');
    }
    if (!mounted) return;
    setState(() {
      _profileName = name;
      _profileLocation = location;
      _profilePhotoPath = photoPath;
    });
  }

  Future<void> _openProfile() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => _ProfilePage(
        name: _profileName,
        location: _profileLocation,
        photoPath: _profilePhotoPath,
        onSave: _saveProfile,
      ),
    ),
  );

  void _recordScan(String material) {
    final totalScans = _scans.length + 1;
    setState(() {
      _scans.insert(
        0,
        _ScanRecord(material: material, scannedAt: DateTime.now()),
      );
      _index = 2;
    });
    _queueScanHistorySave();
    if (_dailyTipsEnabled && totalScans % 10 == 0) {
      unawaited(_notifyMilestone(totalScans));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: _index,
        children: [
          _HomePage(
            name: _profileName,
            photoPath: _profilePhotoPath,
            scans: _scans,
            dailyTipsEnabled: _dailyTipsEnabled,
            notificationBusy: _notificationBusy,
            onNotificationTap: _openNotifications,
            onProfileTap: _openProfile,
            onStartDetection: () => setState(() => _index = 1),
            onOpenHistory: () => setState(() => _index = 2),
          ),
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
  const _HomePage({
    required this.name,
    required this.photoPath,
    required this.scans,
    required this.dailyTipsEnabled,
    required this.notificationBusy,
    required this.onNotificationTap,
    required this.onProfileTap,
    required this.onStartDetection,
    required this.onOpenHistory,
  });

  final String name;
  final String? photoPath;
  final List<_ScanRecord> scans;
  final bool dailyTipsEnabled;
  final bool notificationBusy;
  final VoidCallback onNotificationTap;
  final VoidCallback onProfileTap;
  final VoidCallback onStartDetection;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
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
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PlastikKode',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Halo, $name.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.secondary),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: notificationBusy ? null : onNotificationTap,
            tooltip: 'Notifikasi',
            icon: Badge(
              isLabelVisible: dailyTipsEnabled,
              child: Icon(
                dailyTipsEnabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_none_rounded,
                color: dailyTipsEnabled ? AppColors.primary : AppColors.text,
              ),
            ),
          ),
          IconButton(
            onPressed: onProfileTap,
            tooltip: 'Profil',
            padding: EdgeInsets.zero,
            icon: CircleAvatar(
              radius: 23,
              backgroundColor: AppColors.mint,
              child: photoPath == null
                  ? const Icon(Icons.person_rounded, color: AppColors.primary)
                  : ClipOval(
                      child: Image.file(
                        File(photoPath!),
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.person_rounded,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      const _OfflineStorageBanner(),
      const SizedBox(height: 14),
      _HeroCard(onTap: onStartDetection),
      const SizedBox(height: 20),
      _ScanStatisticsCard(scans: scans, onOpenHistory: onOpenHistory),
      const SizedBox(height: 26),
      Row(
        children: [
          Expanded(
            child: Text(
              'Jenis Kode Resin',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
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
      Text('Riwayat Terakhir', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      const SizedBox(height: 12),
      _RecentScans(scans: scans),
    ],
  );
}

class _OfflineStorageBanner extends StatelessWidget {
  const _OfflineStorageBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: AppColors.mint,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: const Row(
      children: [
        Icon(Icons.cloud_off_rounded, color: AppColors.primary, size: 23),
        SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Mode Offline Aktif',
                style: TextStyle(
                  color: AppColors.forest,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Pemindaian Tersimpan Lokal',
                style: TextStyle(color: AppColors.secondary, fontSize: 11),
              ),
            ],
          ),
        ),
        Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 19),
      ],
    ),
  );
}

class _ScanStatisticsCard extends StatelessWidget {
  const _ScanStatisticsCard({required this.scans, required this.onOpenHistory});

  final List<_ScanRecord> scans;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final counts = {'PET': 0, 'HDPE': 0, 'PP': 0};
    var otherCount = 0;
    for (final scan in scans) {
      final material = scan.material.toUpperCase();
      if (counts.containsKey(material)) {
        counts[material] = counts[material]! + 1;
      } else {
        otherCount++;
      }
    }

    final segments = [
      _ScanStatisticSegment('PET', counts['PET']!, AppColors.primary),
      _ScanStatisticSegment('HDPE', counts['HDPE']!, AppColors.emerald),
      _ScanStatisticSegment('PP', counts['PP']!, const Color(0xFF5CA9A0)),
      if (otherCount > 0)
        _ScanStatisticSegment('Lainnya', otherCount, const Color(0xFF92A49A)),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistik Pemindaian Anda',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox.square(
                  dimension: 112,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        key: const ValueKey('scan-statistics-donut'),
                        painter: _ScanDonutPainter(
                          segments: segments,
                          total: scans.length,
                        ),
                        child: const SizedBox.expand(),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${scans.length}',
                            key: const ValueKey('scan-statistics-total'),
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                          ),
                          const Text(
                            'pemindaian',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final segment in segments)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: segment.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  segment.label,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              Text(
                                '${segment.count}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onOpenHistory,
                icon: const Icon(Icons.bar_chart_rounded, size: 18),
                label: const Text('Lihat detail statistik'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanStatisticSegment {
  const _ScanStatisticSegment(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;
}

class _ScanDonutPainter extends CustomPainter {
  const _ScanDonutPainter({required this.segments, required this.total});

  final List<_ScanStatisticSegment> segments;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 16.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - strokeWidth / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);
    if (total == 0) return;

    var startAngle = -math.pi / 2;
    for (final segment in segments) {
      if (segment.count == 0) continue;
      final sweep = 2 * math.pi * segment.count / total;
      final gap = math.min(.045, sweep * .15);
      final paint = Paint()
        ..color = segment.color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth;
      canvas.drawArc(bounds, startAngle + gap / 2, sweep - gap, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _ScanDonutPainter oldDelegate) {
    if (total != oldDelegate.total ||
        segments.length != oldDelegate.segments.length) {
      return true;
    }
    for (var index = 0; index < segments.length; index++) {
      final current = segments[index];
      final old = oldDelegate.segments[index];
      if (current.label != old.label ||
          current.count != old.count ||
          current.color != old.color) {
        return true;
      }
    }
    return false;
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.forest, AppColors.primary, AppColors.emerald],
      ),
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .2),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'KENALI KODE RESIN',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 9,
                    letterSpacing: .6,
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Cek jenis plastikmu',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontSize: 19,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Cari tahu keamanan dan potensi daur ulang dari kemasanmu.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: .82),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 11),
              FilledButton.tonalIcon(
                onPressed: onTap,
                icon: const Icon(Icons.center_focus_strong_rounded, size: 18),
                label: const Text('Mulai deteksi'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.forest,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        const _DetectionBannerArtwork(),
      ],
    ),
  );
}

class _DetectionBannerArtwork extends StatefulWidget {
  const _DetectionBannerArtwork();

  @override
  State<_DetectionBannerArtwork> createState() =>
      _DetectionBannerArtworkState();
}

class _DetectionBannerArtworkState extends State<_DetectionBannerArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final progress = _controller.value;
      final handLowering = Curves.easeInOut.transform(
        (progress / .46).clamp(0.0, 1.0).toDouble(),
      );
      final handRetracting = Curves.easeInOut.transform(
        ((progress - .46) / .34).clamp(0.0, 1.0).toDouble(),
      );
      final handTop = -5 + 18 * handLowering - 18 * handRetracting;
      final bottleDropProgress = Curves.easeIn.transform(
        ((progress - .46) / .27).clamp(0.0, 1.0).toDouble(),
      );
      final bottleTop = progress < .46
          ? handTop + 25
          : 38 + 18 * bottleDropProgress;
      final handOpacity = (1 - ((progress - .74) / .12))
          .clamp(0.0, 1.0)
          .toDouble();
      final bottleOpacity = (1 - ((progress - .58) / .19))
          .clamp(0.0, 1.0)
          .toDouble();

      return SizedBox(
        width: 96,
        height: 104,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .1),
              ),
            ),
            Positioned(
              top: 10,
              right: 7,
              child: Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white.withValues(alpha: .8),
                size: 15,
              ),
            ),
            Positioned(
              top: handTop,
              left: 31,
              child: Opacity(
                opacity: handOpacity,
                child: const _RecyclingHand(
                  key: ValueKey('banner-putting-hand'),
                ),
              ),
            ),
            Positioned(
              top: bottleTop,
              left: 38,
              child: Opacity(
                opacity: bottleOpacity,
                child: Transform.rotate(
                  angle: -.35 + .5 * bottleDropProgress,
                  child: const _PlasticBottle(
                    key: ValueKey('banner-plastic-bottle'),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 24,
              bottom: 8,
              child: Container(
                width: 48,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF5E8),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(12),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.forest.withValues(alpha: .18),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.recycling_rounded,
                  color: AppColors.primary,
                  size: 27,
                ),
              ),
            ),
            Positioned(
              left: 18,
              bottom: 47,
              child: Container(
                width: 60,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.forest.withValues(alpha: .18),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 36,
              bottom: 55,
              child: Container(
                width: 24,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF5E8),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Positioned(
              right: 1,
              bottom: 1,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFDDF5E8), width: 2),
                ),
                child: const Icon(
                  Icons.center_focus_strong_rounded,
                  color: AppColors.primary,
                  size: 19,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _RecyclingHand extends StatelessWidget {
  const _RecyclingHand({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 34,
    height: 38,
    child: Stack(
      children: [
        Positioned(
          top: 0,
          left: 11,
          child: Container(
            width: 12,
            height: 17,
            decoration: const BoxDecoration(
              color: Color(0xFFBDEBD2),
              borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
            ),
          ),
        ),
        Positioned(
          top: 7,
          left: 1,
          child: Transform.rotate(
            angle: 3.1416,
            child: const Icon(
              Icons.back_hand_rounded,
              color: Color(0xFFF0B28B),
              size: 32,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PlasticBottle extends StatelessWidget {
  const _PlasticBottle({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 20,
    height: 26,
    child: Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          top: 0,
          child: Container(
            width: 8,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD166),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Positioned(
          top: 4,
          child: Container(
            width: 17,
            height: 21,
            decoration: BoxDecoration(
              color: const Color(0xFFE6F5FF),
              border: Border.all(color: Colors.white, width: 1.5),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: AppColors.forest.withValues(alpha: .2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.water_drop_rounded,
              color: AppColors.primary,
              size: 11,
            ),
          ),
        ),
      ],
    ),
  );
}

class _RicGrid extends StatelessWidget {
  const _RicGrid();

  static const materials = [
    _ResinMaterial(
      code: '1',
      name: 'PET',
      packaging: _ResinPackaging.waterBottle,
      color: Color(0xFF3B9BC8),
      description:
          'Ringan dan umumnya bening, sering digunakan untuk kemasan minuman.',
      examples: 'Contoh: botol air mineral dan botol minuman.',
    ),
    _ResinMaterial(
      code: '2',
      name: 'HDPE',
      packaging: _ResinPackaging.detergentBottle,
      color: Color(0xFF7E9B3D),
      description:
          'Kuat dan cukup kaku, cocok untuk berbagai kemasan kebutuhan rumah.',
      examples: 'Contoh: botol detergen, sampo, dan jeriken.',
    ),
    _ResinMaterial(
      code: '5',
      name: 'PP',
      packaging: _ResinPackaging.cup,
      color: Color(0xFFD58D3B),
      description:
          'Ringan dan lebih tahan panas dibanding banyak plastik lain.',
      examples: 'Contoh: gelas plastik, wadah makanan, dan tutup botol.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final material in materials) _ResinMaterialCard(material: material),
    ],
  );
}

class _ResinMaterial {
  const _ResinMaterial({
    required this.code,
    required this.name,
    required this.packaging,
    required this.color,
    required this.description,
    required this.examples,
  });

  final String code;
  final String name;
  final _ResinPackaging packaging;
  final Color color;
  final String description;
  final String examples;
}

enum _ResinPackaging { waterBottle, detergentBottle, cup }

class _ResinMaterialCard extends StatelessWidget {
  const _ResinMaterialCard({required this.material});

  final _ResinMaterial material;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: material.color.withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
            child: CustomPaint(
              painter: _ResinPackagingPainter(
                packaging: material.packaging,
                color: material.color,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 25,
                      height: 25,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: material.color.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        material.code,
                        key: ValueKey('resin-code-${material.code}'),
                        style: TextStyle(
                          color: material.color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      material.name,
                      key: ValueKey('resin-name-${material.name}'),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  material.description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  material.examples,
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

class _ResinPackagingPainter extends CustomPainter {
  const _ResinPackagingPainter({required this.packaging, required this.color});

  final _ResinPackaging packaging;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);
    final fill = Paint()..color = color;
    final outline = Paint()
      ..color = AppColors.forest.withValues(alpha: .22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round;
    final label = Paint()..color = Colors.white.withValues(alpha: .82);

    switch (packaging) {
      case _ResinPackaging.waterBottle:
        final bottle = Path()
          ..moveTo(19, 5)
          ..lineTo(29, 5)
          ..lineTo(29, 12)
          ..lineTo(33, 17)
          ..lineTo(35, 20)
          ..lineTo(35, 41)
          ..quadraticBezierTo(35, 44, 32, 44)
          ..lineTo(16, 44)
          ..quadraticBezierTo(13, 44, 13, 41)
          ..lineTo(13, 20)
          ..lineTo(15, 17)
          ..lineTo(19, 12)
          ..close();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(19, 2, 10, 5),
            const Radius.circular(2),
          ),
          fill,
        );
        canvas.drawPath(bottle, fill);
        canvas.drawPath(bottle, outline);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(15, 26, 18, 9),
            const Radius.circular(3),
          ),
          label,
        );
      case _ResinPackaging.detergentBottle:
        final bottle = Path()
          ..moveTo(15, 15)
          ..lineTo(24, 15)
          ..lineTo(29, 10)
          ..lineTo(37, 10)
          ..lineTo(37, 40)
          ..quadraticBezierTo(37, 44, 33, 44)
          ..lineTo(14, 44)
          ..quadraticBezierTo(10, 44, 10, 40)
          ..lineTo(10, 22)
          ..quadraticBezierTo(10, 17, 15, 15)
          ..close();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(29, 6, 10, 6),
            const Radius.circular(2),
          ),
          fill,
        );
        canvas.drawPath(bottle, fill);
        canvas.drawPath(bottle, outline);
        canvas.drawCircle(const Offset(18, 22), 3.5, label);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(16, 30, 17, 8),
            const Radius.circular(2),
          ),
          label,
        );
      case _ResinPackaging.cup:
        final cup = Path()
          ..moveTo(14, 15)
          ..lineTo(34, 15)
          ..lineTo(31, 41)
          ..quadraticBezierTo(31, 44, 28, 44)
          ..lineTo(20, 44)
          ..quadraticBezierTo(17, 44, 17, 41)
          ..close();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(11, 10, 26, 6),
            const Radius.circular(3),
          ),
          fill,
        );
        canvas.drawPath(cup, fill);
        canvas.drawPath(cup, outline);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(18, 25, 12, 8),
            const Radius.circular(2),
          ),
          label,
        );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ResinPackagingPainter oldDelegate) =>
      packaging != oldDelegate.packaging || color != oldDelegate.color;
}

class _RecentScans extends StatelessWidget {
  const _RecentScans({required this.scans});

  final List<_ScanRecord> scans;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(hours: 24));
    final recentScans =
        scans.where((scan) {
          return !scan.scannedAt.isBefore(cutoff) &&
              !scan.scannedAt.isAfter(now);
        }).toList()..sort((first, second) {
          return second.scannedAt.compareTo(first.scannedAt);
        });

    if (recentScans.isEmpty) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.history_rounded, color: AppColors.primary),
          title: Text('Belum ada pemindaian dalam 1 hari terakhir'),
          subtitle: Text('Hasil pemindaian terbaru akan muncul di sini.'),
        ),
      );
    }

    return Column(
      children: [for (final scan in recentScans) _ScanTile(scan: scan)],
    );
  }
}

class _ScanRecord {
  const _ScanRecord({required this.material, required this.scannedAt});

  final String material;
  final DateTime scannedAt;

  Map<String, String> toJson() => {
    'material': material,
    'scannedAt': scannedAt.toIso8601String(),
  };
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
        _WeeklyTrend(scans: widget.scans),
        const SizedBox(height: 22),
        Text(
          'Daftar pemindaian',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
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
        const SizedBox(height: 10),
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
            Text('Tren 7 hari', style: Theme.of(context).textTheme.titleLarge),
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

typedef _SaveProfile = Future<void> Function({
  required String name,
  required String location,
  required String? photoPath,
});

class _ProfilePage extends StatefulWidget {
  const _ProfilePage({
    required this.name,
    required this.location,
    required this.photoPath,
    required this.onSave,
  });

  final String name;
  final String location;
  final String? photoPath;
  final _SaveProfile onSave;

  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  late String? _photoPath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.name);
    _locationController = TextEditingController(text: widget.location);
    _photoPath = widget.photoPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _selectPhoto() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (selected == null || !mounted) return;

      final supportDirectory = await getApplicationSupportDirectory();
      final profileDirectory = Directory(
        '${supportDirectory.path}${Platform.pathSeparator}profile',
      );
      await profileDirectory.create(recursive: true);
      final extension = selected.path.split('.').last.toLowerCase();
      final destination = File(
        '${profileDirectory.path}${Platform.pathSeparator}'
        'avatar-${DateTime.now().microsecondsSinceEpoch}.$extension',
      );
      await File(selected.path).copy(destination.path);
      if (mounted) setState(() => _photoPath = destination.path);
    } on PlatformException {
      if (mounted) _showMessage('Foto tidak dapat dibuka. Coba lagi.');
    } on FileSystemException {
      if (mounted) _showMessage('Foto profil tidak dapat disimpan.');
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showMessage('Nama tidak boleh kosong.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(
        name: name,
        location: _locationController.text.trim(),
        photoPath: _photoPath,
      );
      if (mounted) Navigator.of(context).pop();
    } on StateError {
      if (mounted) {
        setState(() => _saving = false);
        _showMessage('Profil gagal disimpan. Coba lagi.');
      }
    } on Exception {
      if (mounted) {
        setState(() => _saving = false);
        _showMessage('Profil gagal disimpan. Coba lagi.');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profil')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Column(
            children: [
              InkWell(
                onTap: _selectPhoto,
                customBorder: const CircleBorder(),
                child: CircleAvatar(
                  radius: 54,
                  backgroundColor: AppColors.mint,
                  child: _photoPath == null
                      ? const Icon(
                          Icons.person_rounded,
                          size: 52,
                          color: AppColors.primary,
                        )
                      : ClipOval(
                          child: Image.file(
                            File(_photoPath!),
                            width: 108,
                            height: 108,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.person_rounded,
                              size: 52,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                ),
              ),
              TextButton.icon(
                onPressed: _selectPhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Ubah foto profil'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama',
            prefixIcon: Icon(Icons.person_outline_rounded),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        const TextField(
          readOnly: true,
          decoration: InputDecoration(
            labelText: 'Email',
            hintText: 'Belum terhubung ke akun',
            prefixIcon: Icon(Icons.lock_outline_rounded),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _locationController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Lokasi',
            hintText: 'Contoh: Bandung',
            prefixIcon: Icon(Icons.location_on_outlined),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Menyimpan…' : 'Simpan profil'),
        ),
      ],
    ),
  );
}
