import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_config.dart';
import '../../sync/data/cloud_sync_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.syncService});
  final CloudSyncService? syncService;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creatingAccount = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _authenticate({required bool createAccount}) async {
    final service = widget.syncService;
    if (service == null) return;
    final email = _email.text.trim();
    final password = _password.text;
    if (!email.contains('@') || password.length < 8) {
      _message('Masukkan email valid dan kata sandi minimal 8 karakter.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (createAccount) {
        final response = await service.signUp(email, password);
        if (response.session == null && mounted) {
          _message(
            'Akun dibuat. Periksa email untuk verifikasi sebelum masuk.',
          );
        }
      } else {
        await service.signIn(email, password);
      }
    } catch (error) {
      if (mounted) _message(_friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearHistory() async {
    final service = widget.syncService;
    if (service == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus seluruh riwayat lokal?'),
        content: Text(
          service.isAuthenticated
              ? 'Foto dan catatan di perangkat akan dihapus. Record cloud yang sudah tersinkron akan diberi tombstone saat sinkronisasi aktif.'
              : 'Foto dan seluruh catatan deteksi di perangkat akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await service.clearLocalHistory();
      if (mounted) _message('Riwayat lokal dihapus.');
    } catch (error) {
      if (mounted) _message(_friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final service = widget.syncService;
    if (service == null) {
      return const Scaffold(
        appBar: _SettingsAppBar(),
        body: Center(child: Text('Pengaturan lokal belum tersedia.')),
      );
    }
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) => Scaffold(
        appBar: const _SettingsAppBar(),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _SectionCard(
              title: 'Profil',
              child: service.isAuthenticated
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: AppColors.mint,
                            child: Icon(
                              Icons.person_outline,
                              color: AppColors.forest,
                            ),
                          ),
                          title: Text('Akun cloud'),
                        ),
                        Text(service.email ?? 'Akun terhubung'),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : () => service.signOut(),
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Keluar dari akun'),
                        ),
                      ],
                    )
                  : _accountForm(service),
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: 'Sinkronisasi cloud',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!service.isConfigured)
                    const _InfoMessage(
                      text: 'Mode cloud belum tersedia. Data tetap tersimpan lokal.',
                    )
                  else if (!service.isAuthenticated)
                    const _InfoMessage(
                      text: 'Masuk untuk menyinkronkan data ke cloud.',
                    )
                  else ...[
                    const _InfoMessage(
                      text: 'Aktifkan sinkronisasi untuk mencadangkan catatan ke cloud.',
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Sinkronisasi otomatis'),
                      subtitle: const Text('Jalankan saat koneksi tersedia.'),
                      value: service.syncEnabled,
                      onChanged: _busy
                          ? null
                          : (value) =>
                                _run(() => service.setSyncEnabled(value)),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Backup foto ke cloud'),
                      subtitle: const Text(
                        'Foto baru diunggah saat sinkronisasi berjalan. Mematikan opsi ini tidak menghapus foto yang sudah ada di cloud.',
                      ),
                      value: service.backupPhotos,
                      onChanged: !service.syncEnabled || _busy
                          ? null
                          : (value) =>
                                _run(() => service.setBackupPhotos(value)),
                    ),
                    const SizedBox(height: 4),
                    _InfoMessage(
                      text:
                          service.lastError ??
                          (service.isSyncing
                              ? 'Sinkronisasi sedang berjalan.'
                              : service.syncEnabled
                              ? 'Data disimpan lokal lebih dahulu.'
                              : 'Sinkronisasi otomatis nonaktif.'),
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<int>(
                      future: service.pendingCount,
                      builder: (context, snapshot) => Text(
                        'Menunggu sinkronisasi: ${snapshot.data ?? 0}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      service.lastSyncAt == null
                          ? 'Belum pernah sinkron'
                          : 'Sinkron terakhir: ${_formatDate(service.lastSyncAt!)}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.secondary),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed:
                          service.syncEnabled && !service.isSyncing && !_busy
                          ? () => _run(service.syncNow)
                          : null,
                      icon: service.isSyncing
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded),
                      label: const Text('Sinkronkan sekarang'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            _SectionCard(
              title: 'Penyimpanan perangkat',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Catatan deteksi dan foto tersimpan lokal terlebih dahulu.',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _clearHistory,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Hapus seluruh riwayat lokal'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _SectionCard(
              title: 'Tentang',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PlastikKode · versi 1.0.0+1'),
                  SizedBox(height: 5),
                  Text('Model: ric-yolo11n-hardneg-onnx-2026-12-22'),
                  SizedBox(height: 8),
                  Text(
                    'Model masih eksperimental. Kandidat resin meminta konfirmasi manual.',
                    style: TextStyle(color: AppColors.secondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountForm(CloudSyncService service) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        decoration: const InputDecoration(labelText: 'Email'),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _password,
        obscureText: true,
        autofillHints: const [AutofillHints.password],
        decoration: const InputDecoration(labelText: 'Kata sandi'),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) {
          final actions = [
            FilledButton(
              onPressed: !service.isConfigured || _busy
                  ? null
                  : () => _authenticate(createAccount: _creatingAccount),
              child: Text(_creatingAccount ? 'Buat akun' : 'Masuk'),
            ),
            TextButton(
              onPressed: !service.isConfigured || _busy
                  ? null
                  : () => setState(() => _creatingAccount = !_creatingAccount),
              child: Text(_creatingAccount ? 'Sudah punya akun' : 'Daftar'),
            ),
          ];
          if (constraints.maxWidth < 330) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                actions[0],
                Center(child: actions[1]),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: actions[0]),
              const SizedBox(width: 8),
              actions[1],
            ],
          );
        },
      ),
    ],
  );

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) _message(_friendlyError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _SettingsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _SettingsAppBar();
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  @override
  Widget build(BuildContext context) => AppBar(
    title: const Text('Profil & pengaturan'),
    automaticallyImplyLeading: true,
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          child,
        ],
      ),
    ),
  );
}

class _InfoMessage extends StatelessWidget {
  const _InfoMessage({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.mint,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

String _friendlyError(Object error) => error is AuthException
    ? error.message
    : error.toString().replaceFirst('Exception: ', '');

String _formatDate(DateTime value) {
  final local = value.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
