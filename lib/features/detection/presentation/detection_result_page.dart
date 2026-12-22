import 'dart:io';

import 'package:flutter/material.dart';

import '../../../app/app_config.dart';
import '../domain/image_source_service.dart';

class DetectionResultPage extends StatefulWidget {
  const DetectionResultPage({
    super.key,
    required this.imageFile,
    required this.source,
  });
  final File imageFile;
  final CaptureSource source;

  @override
  State<DetectionResultPage> createState() => _DetectionResultPageState();
}

class _DetectionResultPageState extends State<DetectionResultPage> {
  int? _manualCode;
  static const _resins = [
    ('PET/PETE', 'Polyethylene Terephthalate'),
    ('HDPE', 'High-Density Polyethylene'),
    ('PVC/V', 'Polyvinyl Chloride'),
    ('LDPE', 'Low-Density Polyethylene'),
    ('PP', 'Polypropylene'),
    ('PS', 'Polystyrene'),
    ('OTHER', 'Resin lainnya'),
  ];

  Future<void> _chooseManualCode() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          children: [
            Text(
              'Pilih kode yang kamu lihat',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Pilihan ini dicatat sebagai input manual, bukan hasil AI.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 14),
            for (var index = 0; index < _resins.length; index++)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.mint,
                  foregroundColor: AppColors.forest,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                title: Text(_resins[index].$1),
                subtitle: Text(_resins[index].$2),
                onTap: () => Navigator.pop(context, index + 1),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _manualCode = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final manual = _manualCode;
    return Scaffold(
      appBar: AppBar(title: const Text('Tinjau foto')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.file(
                widget.imageFile,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.mint,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E8),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFF1E3C6)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.visibility_outlined, color: Color(0xFF987128)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        manual == null
                            ? 'Kode belum dapat dikenali'
                            : 'Pilihan manual: kode $manual',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        manual == null
                            ? 'Model YOLO dan OCR belum terpasang. Belum ada hasil deteksi AI untuk foto ini.'
                            : '${_resins[manual - 1].$1} · ${_resins[manual - 1].$2}. Pilihan ini berasal dari konfirmasi kamu.',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.secondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Detail foto',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 9),
                  _DetailRow(
                    label: 'Sumber',
                    value: widget.source == CaptureSource.camera
                        ? 'Kamera'
                        : 'Galeri',
                  ),
                  _DetailRow(label: 'Status model', value: 'Belum tersedia'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _chooseManualCode,
            icon: const Icon(Icons.edit_outlined),
            label: Text(
              manual == null
                  ? 'Pilih kode secara manual'
                  : 'Ubah pilihan manual',
            ),
          ),
          const SizedBox(height: 9),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Kembali ke deteksi'),
          ),
          const SizedBox(height: 10),
          Text(
            'Kode resin menunjukkan jenis material dan tidak menjamin material diterima fasilitas daur ulang setempat.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.secondary),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.secondary),
          ),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
