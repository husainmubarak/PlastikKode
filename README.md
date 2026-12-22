# PlastikKode

Aplikasi Flutter untuk membantu mengenali Resin Identification Code (RIC) pada kemasan plastik. Fokus aplikasi adalah alur offline-first dan hasil yang dapat ditelusuri; aplikasi tidak menampilkan prediksi ketika model belum tersedia.

## Status

Milestone 1–3 selesai: fondasi Flutter Android/iOS, onboarding, kamera/galeri, hasil manual tanpa tebakan AI, penyimpanan SQLite lokal, katalog resin, riwayat, dan statistik lokal. Belum ada model YOLO/OCR maupun konfigurasi cloud.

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
      data/                     SQLite, database lokal, penyimpanan foto
      domain/                   Record, kontrak repository, status model
      presentation/             Kamera, galeri, hasil dan koreksi manual
    history/presentation/       Riwayat, filter, detail, soft delete
    statistics/presentation/    Statistik dari record lokal
    resin_catalog/               Katalog resin terstruktur dan detail
  shared/widgets/               Ilustrasi RIC reusable
test/                           Widget dan SQLite repository tests
docs/design_reference.png      Referensi komposisi visual
```

Nama aplikasi, tagline, dan palet dasar ada di `lib/app/app_config.dart`. Theme dan token tipografi/komponen berada di `lib/app/app_theme.dart`.

## Platform dan dependency

Dependency pihak ketiga saat ini:

- `camera: ^0.12.2` untuk live preview, capture kamera, dan flash (Dart 3.12+).
- `image_picker: ^1.2.4` untuk pemilihan foto galeri (Flutter 3.41/Dart 3.11+).
- `sqflite: ^2.4.8` dan `path: ^1.9.1` untuk SQLite lokal pada Android/iOS.
- `uuid: ^4.7.0` untuk ID record yang stabil.
- `path_provider: ^2.1.5` untuk direktori foto lokal aplikasi.
- `sqflite_common_ffi: ^2.4.8` hanya untuk test repository SQLite in-memory.

`camera` dan `image_picker` diterbitkan oleh Flutter team dan mendukung Android SDK 24+ serta iOS 13+. Runtime ML, autentikasi, konektivitas, dan sync belum dikonfigurasi.
