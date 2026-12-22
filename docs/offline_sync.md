# Penyimpanan Lokal dan Sinkronisasi

## Milestone 3

SQLite melalui `sqflite` menjadi penyimpanan utama. Record hasil foto disimpan dengan UUID perangkat, UTC timestamps, status review, metadata model, path foto lokal, dan `sync_status = pending`. File foto disalin ke direktori application support aplikasi; foto tidak diunggah ke cloud.

Tabel `detection_records` memiliki indeks captured time, kode resin, owner ID, dan status sync. Hapus lokal memakai tombstone `deleted_at`, sehingga record tidak hilang permanen sebelum kebijakan sync lintas perangkat ditentukan.

`resin_types` berisi katalog 1–7 dengan nama Indonesia, nama material, deskripsi, contoh penggunaan, dan catatan daur ulang. Katalog di-seed saat database dibuat.

## Belum diimplementasikan

Outbox, autentikasi, transport Supabase, retry, konflik antarperangkat, dan soft-delete sync belum ada. Itu bagian Milestone 5. Foto tidak diunggah otomatis. Record yang belum sync tetap sepenuhnya dapat dibaca dari SQLite.
