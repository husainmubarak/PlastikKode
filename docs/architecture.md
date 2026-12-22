# Arsitektur PlastikKode

## Milestone 1

Proyek memakai struktur feature-first sederhana. `app/` menyimpan identitas aplikasi dan theme; halaman dikelompokkan di bawah `features/`; elemen visual reusable disimpan di `shared/`. Navigasi shell memakai `IndexedStack` dan `NavigationBar` Material 3 tanpa package router tambahan.

```text
main.dart → PlastikKodeApp → OnboardingPage → HomeShell
                                      └────── Beranda / Deteksi / Riwayat / Statistik
```

Deteksi memiliki kontrak `ImageSourceService`, implementasi platform untuk galeri, dan `DetectionEngine` availability contract. `CameraCapturePage` mengelola live preview/capture dan lifecycle kamera. Hasil yang belum diproses model menyatakan model tidak tersedia; input manual ditandai jelas sebagai pilihan pengguna.

```text
Deteksi → Kamera langsung / Galeri → Validasi gambar → Tinjau foto
                                                   └→ Model belum tersedia
                                                   └→ Pilihan manual pengguna (opsional)
```

SQLite lokal menyimpan record deteksi, katalog resin, status review, metadata model, dan status sync. Foto dipindahkan ke direktori application support, sementara metadata foto menyimpan path lokal. Riwayat melakukan query dan agregasi langsung pada SQLite. Outbox dan transport cloud belum dibuat; sync status lokal disiapkan untuk Milestone 5.
