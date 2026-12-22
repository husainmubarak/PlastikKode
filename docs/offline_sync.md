# Penyimpanan lokal, akun, dan sinkronisasi

## Perilaku lokal

SQLite tetap menjadi sumber data utama. Setiap insert, koreksi manual, dan soft delete memperbarui `detection_records` dan `sync_outbox` dalam satu transaksi. Local rows dengan `owner_id` kosong baru diklaim ke akun saat pengguna masuk dan mengaktifkan sinkronisasi. Koreksi manual tidak ditimpa pull cloud. Retry memakai exponential backoff sampai satu jam; perubahan koneksi, auth, timer retry, dan tombol manual memulai proses sinkron.

Foto tetap lokal secara default. Pengguna dapat mengaktifkan backup foto; file diletakkan pada bucket privat `detection-images` per folder user. Tombstone pada `detection_deletions` menjaga penghapusan lintas perangkat.

## Menyiapkan Supabase

Proyek `PlastikKode` sudah tersedia di region `ap-southeast-1` dengan ref `vvisdpvukdubzezexthd`. Skema pada [`supabase/schema.sql`](../supabase/schema.sql) sudah diterapkan. Tabel `detection_records` dan `detection_deletions` memakai RLS untuk akun terautentikasi; bucket `detection-images` privat dengan kebijakan per user.

URL dan publishable key publik proyek sudah menjadi konfigurasi default aplikasi, sehingga login dan sinkronisasi tetap aktif saat aplikasi dijalankan langsung dari IDE. Nilainya dapat dioverride saat build memakai `--dart-define`. Jangan pernah memakai service-role key. Publishable key dapat diambil ulang dari halaman API Keys pada Supabase Dashboard jika perlu rotasi.

```powershell
flutter run --dart-define=SUPABASE_URL=https://vvisdpvukdubzezexthd.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_s5z6dhGVvk5ZzwLG8xG_tA_tdY2517T
```

Untuk build APK gunakan argumen `--dart-define` yang sama pada `flutter build apk`. Build standar tetap terhubung memakai konfigurasi default; gunakan kedua define hanya bila ingin mengganti proyek Supabase.

## Catatan operasional

- Sign up memakai email dan kata sandi; jika konfirmasi email diaktifkan di Supabase, pengguna perlu memverifikasi email sebelum login.
- Metadata disinkronkan otomatis hanya setelah pengguna login dan mengaktifkan sinkronisasi.
- Foto hanya diunggah setelah opsi backup foto diaktifkan.
- Konflik pull mempertahankan perubahan lokal yang masih pending dan koreksi manual pengguna.
- Skema remote, API Auth, serta alur sinkronisasi data terautentikasi sudah diuji end-to-end pada emulator dengan akun QA.
