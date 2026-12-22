import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../data/daily_tips_notification_service.dart';
import '../data/nearby_recycling_repository.dart';

class NotificationCenterPage extends StatefulWidget {
  const NotificationCenterPage({
    super.key,
    required this.scanCount,
    required this.tipsEnabled,
    required this.onToggleTips,
    this.recyclingRepository,
  });

  final int scanCount;
  final bool tipsEnabled;
  final Future<bool> Function(bool enabled) onToggleTips;
  final NearbyRecyclingRepository? recyclingRepository;

  @override
  State<NotificationCenterPage> createState() => _NotificationCenterPageState();
}

class _NotificationCenterPageState extends State<NotificationCenterPage> {
  late final NearbyRecyclingRepository _recyclingRepository =
      widget.recyclingRepository ?? OpenStreetMapRecyclingRepository();
  late bool _tipsEnabled = widget.tipsEnabled;
  List<NearbyRecyclingSite>? _sites;
  String? _locationError;
  bool _searching = false;
  bool _togglingTips = false;

  Future<void> _toggleTips(bool enabled) async {
    if (_togglingTips) return;
    setState(() => _togglingTips = true);
    final actualState = await widget.onToggleTips(enabled);
    if (mounted) {
      setState(() {
        _tipsEnabled = actualState;
        _togglingTips = false;
      });
    }
  }

  Future<void> _findNearby() async {
    if (_searching) return;
    setState(() {
      _searching = true;
      _locationError = null;
    });
    try {
      final sites = await _recyclingRepository.findNearby();
      if (!mounted) return;
      setState(() => _sites = sites);
    } on StateError catch (error) {
      if (mounted) setState(() => _locationError = error.message);
    } on Exception {
      if (mounted) {
        setState(
          () => _locationError =
              'Lokasi atau data bank sampah gagal dimuat. Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final milestoneCount = widget.scanCount ~/ 10;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Card(
            child: SwitchListTile.adaptive(
              value: _tipsEnabled,
              onChanged: _togglingTips ? null : _toggleTips,
              title: const Text('Notifikasi'),
              subtitle: Text(
                _tipsEnabled
                    ? 'Tips harian aktif · setiap hari pukul 09.00'
                    : 'Izinkan tips harian dan pemberitahuan pencapaian',
              ),
              secondary: const Icon(
                Icons.notifications_active_outlined,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Tips daur ulang',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final (title, body) in LocalDailyTipsNotificationService.tips)
            _NotificationCard(
              icon: Icons.lightbulb_outline_rounded,
              title: title,
              body: body,
            ),
          const SizedBox(height: 16),
          Text(
            'Pencapaian pemindaian',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (milestoneCount == 0)
            _NotificationCard(
              icon: Icons.emoji_events_outlined,
              title: 'Pencapaian berikutnya: 10 pemindaian',
              body:
                  'Kamu sudah melakukan ${widget.scanCount} pemindaian. '
                  'Pemberitahuan akan muncul setiap kelipatan 10.',
            )
          else
            for (
              var milestone = milestoneCount * 10;
              milestone >= 10;
              milestone -= 10
            )
              _NotificationCard(
                icon: Icons.emoji_events_rounded,
                title: 'Selamat! $milestone pemindaian',
                body:
                    'Kamu sudah melakukan $milestone pemindaian plastik. '
                    'Terus pilah dan kenali kode resinnya.',
              ),
          const SizedBox(height: 16),
          Text(
            'Bank sampah terdekat',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'Lokasi hanya digunakan setelah kamu meminta pencarian. '
            'Koordinat dikirim ke OpenStreetMap untuk mencari tempat terdaftar.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.secondary),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _searching ? null : _findNearby,
            icon: _searching
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.near_me_outlined),
            label: Text(_searching ? 'Mencari…' : 'Cari di sekitar saya'),
          ),
          if (_locationError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _locationError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_sites != null && _sites!.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Belum ada bank sampah atau pusat daur ulang terdaftar '
                'dalam radius 10 km.',
              ),
            ),
          if (_sites case final sites?)
            for (final site in sites)
              _NotificationCard(
                icon: Icons.recycling_rounded,
                title: site.name,
                body: '${site.distanceLabel} dari lokasi kamu',
              ),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Data peta © OpenStreetMap contributors. Informasi dapat '
              'belum lengkap atau berubah.',
              style: TextStyle(color: AppColors.secondary, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title),
      subtitle: Text(body),
    ),
  );
}
