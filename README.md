# PlastikKode

Aplikasi Flutter untuk membantu mengenali Resin Identification Code (RIC) pada kemasan plastik. Fokus aplikasi adalah alur offline-first dan hasil yang dapat ditelusuri; aplikasi tidak menampilkan prediksi ketika model belum tersedia.

## Status

Milestone 1–3 selesai. Milestone 4 menyediakan preprocessing gambar, kontrak adapter YOLO/OCR, crop ROI, resolver RIC, kebijakan keputusan, dan penyimpanan bukti inferensi. Aset serta adapter runtime YOLO/OCR belum tersedia, sehingga deteksi AI tetap berstatus tidak tersedia secara jujur. Sync cloud belum dibuat.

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

Detail integrasi model dan aset yang diperlukan ada di [docs/model_integration.md](docs/model_integration.md).
