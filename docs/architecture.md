# Arsitektur PlastikKode

Aplikasi memakai struktur feature-first. `app/` menyimpan identitas dan theme; fitur berada di bawah `features/`; widget bersama berada di `shared/`.

Alur deteksi Android: kamera/galeri → validasi dan preprocessing → adapter YOLO ONNX lokal → crop ROI → adapter OCR Latin ML Kit lokal → resolver RIC → kebijakan keputusan → layar hasil dan SQLite lokal. Kandidat model tetap perlu konfirmasi manual. Jika model tidak dapat dimuat, aplikasi mengembalikan `modelUnavailable` tanpa membuat prediksi.

Pipeline, keputusan dan format aset yang diperlukan dijelaskan di [model_integration.md](model_integration.md). Repository SQLite lokal menyimpan foto, status review, confidence, teks OCR, versi model, dan hasil mentah untuk audit. Sinkronisasi menggunakan outbox lokal dan Supabase Auth, Postgres, serta Storage opsional; proyek cloud dan kredensial aplikasi harus dikonfigurasi sebelum fitur cloud aktif.
