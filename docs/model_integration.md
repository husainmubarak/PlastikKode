# Integrasi Model

Status: pipeline dan kontrak inferensi Milestone 4 tersedia, tetapi belum ada aset model maupun adapter runtime di repository. Aplikasi tetap memakai `UnavailableDetectionEngine` secara default dan menyatakan model tidak tersedia; tidak ada prediksi sintetis.

Alur pipeline yang sudah diimplementasikan: validasi dan normalisasi orientasi/ukuran gambar, YOLO, crop ROI, OCR, resolver token RIC 1–7, lalu kebijakan keputusan. Keputusan menahan hasil yang lemah, ambigu, atau bertentangan untuk pemeriksaan manual. Gambar HEIC/HEIF belum didukung; picker hanya menerima JPEG, PNG, dan WebP.

`YoloDetector` dan `OcrEngine` adalah kontrak adapter yang perlu diimplementasikan setelah aset dan spesifikasi tersedia. Adapter wajib melaporkan readiness dan versi model. Detail minimum yang diperlukan: format dan lisensi bobot, input size, tensor layout, urutan channel, normalisasi, output tensor, label map, NMS, quantization, serta model OCR lokal. Tanpa data itu, runtime spesifik belum bisa dipilih atau divalidasi dengan benar.

Pipeline menerima file dan mengembalikan status `detected`, `needsReview`, `notDetected`, `modelUnavailable`, `failed`, atau `invalidImage`. Status, bukti OCR, confidence komponen, versi model, dan hasil mentah tersimpan pada record lokal untuk audit. Confidence hanya dicatat bila adapter menyediakannya; tidak dihitung sebagai probabilitas terkalibrasi.
