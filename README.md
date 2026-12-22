# PlastikKode

Aplikasi Flutter offline-first untuk membaca Resin Identification Code (RIC) pada kemasan plastik. Aplikasi mencakup UI kamera/galeri, SQLite, riwayat, statistik, YOLO11n ONNX, OCR Latin on-device di Android, dan konfirmasi manual.

Model YOLO mendeteksi area simbol RIC generik, lalu OCR membaca kode resinnya. Hasil held-out model masih memiliki false positive tinggi, jadi kandidat hasil AI selalu meminta pemeriksaan/konfirmasi dan tidak disimpan sebagai identifikasi terkonfirmasi otomatis. Model turunan memakai dataset CC BY-NC 4.0; model dan build yang memuatnya hanya untuk penggunaan nonkomersial tanpa hak terpisah.

Detail tensor, metrik, dan batasan ada di [docs/model_integration.md](docs/model_integration.md), [ml/README.md](ml/README.md), serta [hasil evaluasi](ml/model_evaluation.json).

## Menjalankan dan memvalidasi

```sh
flutter pub get
flutter run
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

Adapter ONNX saat ini hanya diaktifkan di Android. iOS memerlukan target Xcode dan resource Latin ML Kit sebelum OCR dapat dinyatakan siap.
