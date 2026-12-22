# PlastikKode

Aplikasi Flutter offline-first untuk membantu pengguna membaca Resin Identification Code pada kemasan plastik. UI, kamera/galeri, SQLite, riwayat, statistik, preprocessing, keputusan hasil, dan adapter OCR Android on-device tersedia. Aplikasi tidak mengarang hasil jika YOLO belum terpasang.

Status model dan langkah pengembangan/training tercatat di [docs/model_integration.md](docs/model_integration.md) dan [ml/README.md](ml/README.md). YOLO belum tersedia karena dataset export dan hasil evaluasinya belum ada di repository; deteksi AI tetap unavailable sampai detector dengan weight tervalidasi terpasang.

## Menjalankan dan validasi

```sh
flutter pub get
flutter run
dart format lib test
flutter analyze
flutter test
```

Training YOLO membutuhkan Python, dataset RIC berlisensi dengan split test independen, dan mengikuti instruksi pada `ml/README.md`.
