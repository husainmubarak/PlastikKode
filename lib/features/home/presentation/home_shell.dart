import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/app_config.dart';
import '../../notifications/data/daily_tips_notification_service.dart';
import '../../notifications/presentation/notification_center_page.dart';
import '../../../shared/widgets/ric_illustration.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.notificationService});

  final DailyTipsNotificationService? notificationService;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final DailyTipsNotificationService _notificationService =
      widget.notificationService ?? LocalDailyTipsNotificationService();
  int _index = 0;
  final List<_ScanRecord> _scans = [];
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
    if (!mounted) return;
    setState(() {
      _profileName = preferences.getString('profile_name') ?? 'Pengguna';
      _profileLocation = preferences.getString('profile_location') ?? '';
      _profilePhotoPath = preferences.getString('profile_photo_path');
      _dailyTipsEnabled = preferences.getBool('daily_tips_enabled') ?? false;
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
            dailyTipsEnabled: _dailyTipsEnabled,
            notificationBusy: _notificationBusy,
            onNotificationTap: _openNotifications,
            onProfileTap: _openProfile,
            onStartDetection: () => setState(() => _index = 1),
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
    required this.dailyTipsEnabled,
    required this.notificationBusy,
    required this.onNotificationTap,
    required this.onProfileTap,
    required this.onStartDetection,
  });

  final String name;
  final String? photoPath;
  final bool dailyTipsEnabled;
  final bool notificationBusy;
  final VoidCallback onNotificationTap;
  final VoidCallback onProfileTap;
  final VoidCallback onStartDetection;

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
