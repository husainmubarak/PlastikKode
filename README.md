# PlastikKode

Aplikasi Flutter untuk membantu mengenali Resin Identification Code (RIC) pada kemasan plastik. Fokus aplikasi adalah alur offline-first dan hasil yang dapat ditelusuri; aplikasi tidak menampilkan prediksi ketika model belum tersedia.

## Status

Milestone 1 dan 2 selesai: fondasi Flutter Android/iOS, onboarding, design system hijau, beranda, serta alur kamera/galeri dan tinjau hasil. Riwayat dan statistik masih placeholder untuk Milestone 3. Belum ada model YOLO/OCR, database lokal, atau konfigurasi cloud.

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
    detection/
      domain/                   Kontrak sumber gambar dan status model
      presentation/             Kamera, galeri, pratinjau, koreksi manual
  shared/widgets/               Ilustrasi RIC reusable
test/                           Widget test milestone 1
docs/design_reference.png      Referensi komposisi visual
```

Nama aplikasi, tagline, dan palet dasar ada di `lib/app/app_config.dart`. Theme dan token tipografi/komponen berada di `lib/app/app_theme.dart`.

## Platform dan dependency

Dependency pihak ketiga saat ini:

- `camera: ^0.12.2` untuk live preview, capture kamera, dan flash (Dart 3.12+).
- `image_picker: ^1.2.4` untuk pemilihan foto galeri (Flutter 3.41/Dart 3.11+).

Keduanya diterbitkan oleh Flutter team dan mendukung Android SDK 24+ serta iOS 13+. Runtime ML, database, konektivitas, dan sync akan dipilih di milestone terkait setelah aset/backend diketahui.
