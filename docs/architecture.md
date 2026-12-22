# Arsitektur PlastikKode

## Milestone 1

Proyek memakai struktur feature-first sederhana. `app/` menyimpan identitas aplikasi dan theme; halaman dikelompokkan di bawah `features/`; elemen visual reusable disimpan di `shared/`. Navigasi shell memakai `IndexedStack` dan `NavigationBar` Material 3 tanpa package router tambahan.

```text
main.dart → PlastikKodeApp → OnboardingPage → HomeShell
                                      └────── Beranda / Deteksi / Riwayat / Statistik
```

Halaman deteksi, riwayat, dan statistik masih berupa placeholder berlabel. Pada milestone selanjutnya, inferensi dan database akan dipisah dari UI melalui kontrak domain/data. Database lokal menjadi sumber utama sebelum sinkronisasi cloud.

## Batas kemampuan saat ini

Belum ada model YOLO/OCR, pipeline inferensi, database, autentikasi, atau backend cloud. UI secara eksplisit menyatakan model belum tersedia dan tidak membuat prediksi.
