# PlastikKode

Aplikasi Flutter untuk membantu mengenali Resin Identification Code (RIC) pada kemasan plastik. Fokus aplikasi adalah alur offline-first dan hasil yang dapat ditelusuri; aplikasi tidak menampilkan prediksi ketika model belum tersedia.

## Status

Milestone 1 selesai: fondasi Flutter Android/iOS, onboarding, design system hijau, beranda, dan navigasi dasar. Halaman deteksi, riwayat, dan statistik saat ini berisi placeholder yang menyebut milestone terkait. Belum ada model YOLO/OCR, database lokal, atau konfigurasi cloud.

## Prasyarat dan menjalankan

- Flutter 3.47.1 atau kompatibel, Dart 3.13+
- Android SDK untuk build Android; Xcode/macOS diperlukan untuk build iOS

```sh
flutter pub get
flutter run
```

Validasi kode:

```sh
dart format lib test
flutter analyze
flutter test
```

## Struktur saat ini

```text
lib/
  app/                         Konfigurasi aplikasi dan design system
  features/
    home/presentation/          Shell tab dan beranda
    onboarding/presentation/    Welcome screen
  shared/widgets/               Ilustrasi RIC reusable
test/                           Widget test milestone 1
docs/design_reference.png      Referensi komposisi visual
```

Nama aplikasi, tagline, dan palet dasar ada di `lib/app/app_config.dart`. Theme dan token tipografi/komponen berada di `lib/app/app_theme.dart`.

## Platform dan dependency

Scaffold Android dan iOS dibuat dengan Flutter. Milestone 1 hanya memakai Flutter SDK dan Material 3; belum menambahkan package pihak ketiga. Runtime kamera, database, ML, konektivitas, serta sync akan dipilih pada milestone sesuai kebutuhan dan aset yang tersedia.
