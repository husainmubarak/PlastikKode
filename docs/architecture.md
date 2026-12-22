# Arsitektur PlastikKode

Aplikasi memakai struktur feature-first. `app/` menyimpan identitas dan theme; fitur berada di bawah `features/`; widget bersama berada di `shared/`.

Alur deteksi: kamera/galeri → validasi dan preprocessing → adapter YOLO → crop ROI → adapter OCR → resolver RIC → kebijakan keputusan → layar hasil dan SQLite lokal. Engine default belum memiliki adapter/model dan mengembalikan `modelUnavailable`. Input manual tetap dibedakan dari prediksi mesin.

Pipeline, keputusan dan format aset yang diperlukan dijelaskan di [model_integration.md](model_integration.md). Repository SQLite lokal menyimpan foto, status review, confidence, teks OCR, versi model, dan hasil mentah untuk audit. Sinkronisasi cloud belum diimplementasikan.
