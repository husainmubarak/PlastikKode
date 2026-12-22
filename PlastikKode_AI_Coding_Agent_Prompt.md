# PlastikKode — Master Prompt untuk AI Coding Agent

> Dokumen ini adalah prompt sekaligus spesifikasi awal pengembangan aplikasi Flutter untuk mengenali kode resin plastik pada kemasan. Berikan seluruh dokumen ini kepada AI coding agent bersama gambar referensi UI yang dilampirkan.

---

## 1. Peran dan tujuan

Kamu bertindak sebagai **Senior Flutter Engineer, Mobile ML Engineer, dan UI/UX Engineer**. Bangun aplikasi mobile bernama **PlastikKode** untuk membantu pengguna mengenali jenis resin plastik dari simbol/kode identifikasi resin (*Resin Identification Code/RIC*) yang tercetak pada kemasan plastik.

Aplikasi harus:

1. Berjalan **sepenuhnya offline untuk fungsi inti**, termasuk membuka aplikasi, mengambil foto, memilih gambar dari galeri, menjalankan YOLO, menjalankan OCR, menampilkan hasil, serta menyimpan riwayat dan statistik lokal.
2. Menggunakan **YOLO untuk mendeteksi area/logo RIC** pada foto kemasan plastik.
3. Menggunakan **OCR on-device/offline** untuk membaca angka dan/atau teks pada area RIC, misalnya `1`, `PET`, `2`, `HDPE`, dan seterusnya.
4. Menggabungkan hasil deteksi YOLO dan OCR secara hati-hati untuk menentukan jenis resin. Jangan menebak hasil ketika bukti visual tidak cukup.
5. Menyediakan pilihan sumber gambar dari **kamera handphone** atau **galeri**.
6. Menyediakan halaman beranda, deteksi, hasil deteksi, riwayat, statistik, dan pengaturan/profil.
7. Menyimpan seluruh catatan deteksi ke database lokal terlebih dahulu. Ketika internet tersedia, aplikasi melakukan sinkronisasi otomatis ke database cloud jika pengguna sudah mengaktifkan/menghubungkan akun cloud.
8. Memiliki UI modern, ramah pengguna, konsisten, responsif, dan berbahasa Indonesia.

Nama aplikasi adalah `PlastikKode`. Letakkan nama aplikasi, warna, dan teks utama di satu tempat konfigurasi agar konsisten dan mudah dikelola.

## 2. Cara bekerja yang wajib diikuti

Jangan langsung menghasilkan seluruh aplikasi dalam satu respons besar. Kerjakan secara bertahap dan dapat diuji.

### Tahap awal — audit proyek

- Periksa isi repository dan struktur proyek yang sudah ada sebelum mengubah apa pun.
- Periksa versi Flutter, Dart, target Android/iOS, konfigurasi build, serta dependensi yang sudah digunakan.
- Pertahankan kode yang masih relevan. Jangan menghapus atau menimpa file penting tanpa alasan teknis yang jelas.
- Jika repository kosong, buat proyek Flutter dengan struktur yang rapi.
- Sampaikan ringkasan kondisi proyek, asumsi, risiko teknis, dan rencana implementasi singkat sebelum mulai mengubah banyak file.

### Prinsip implementasi

- Utamakan implementasi yang benar-benar dapat dijalankan, bukan sekadar mockup.
- Setelah setiap milestone, jalankan formatter, analyzer, dan test yang relevan. Perbaiki error sebelum melanjutkan.
- Jangan membuat API, package, atau method fiktif. Periksa dokumentasi dan kompatibilitas versi dependency yang dipilih.
- Gunakan versi package stabil yang kompatibel dengan versi Flutter proyek saat ini. Catat keputusan dan alasan pemilihannya.
- Hindari menaruh seluruh logika di satu file atau widget besar.
- Jangan menaruh secret, API key, service-role key, atau kredensial cloud di source code maupun repository.
- Jika suatu fitur belum dapat dijalankan karena file model, kredensial, atau dataset belum tersedia, jelaskan dengan jelas dan buat integrasi yang siap menerima aset tersebut.

## 3. Ketentuan penting untuk AI/ML

### 3.1 Alur inferensi

Buat pipeline inferensi yang terpisah dari UI dengan alur konseptual berikut:

`Image Source → Image Validation/Preprocessing → YOLO Detection → ROI Extraction → OCR → Resin Code Resolver → Confidence/Review Decision → Save Result`

Penjelasan:

1. **Image Source** menerima gambar dari kamera atau galeri.
2. **Image Validation** memeriksa format, dimensi, orientasi, dan apakah file bisa dibaca.
3. **Preprocessing** melakukan penyesuaian orientasi, resize/letterbox sesuai kebutuhan model, konversi warna, dan normalisasi sesuai spesifikasi model.
4. **YOLO Detection** mencari area simbol/kode RIC. Model dapat memakai satu kelas generik seperti `ric_logo` atau kelas per jenis RIC, bergantung pada label dataset dan model yang benar-benar tersedia.
5. **ROI Extraction** memotong area hasil deteksi dengan padding yang wajar agar angka/teks di sekitar simbol tidak terpotong.
6. **OCR** membaca angka dan teks pada crop tersebut. OCR wajib dapat berjalan tanpa koneksi internet dan model OCR harus tersedia secara lokal saat aplikasi dipakai offline.
7. **Resin Code Resolver** menormalisasi teks OCR, misalnya `PETE` menjadi `PET/PETE`, membuang karakter yang tidak relevan, lalu memetakan kode yang valid ke katalog resin.
8. **Confidence/Review Decision** menentukan apakah hasil cukup meyakinkan, perlu diperiksa pengguna, atau gagal dikenali.
9. **Save Result** menyimpan hasil ke database lokal sebelum proses sinkronisasi cloud.

### 3.2 Katalog kode resin

Sediakan katalog awal berikut sebagai data terstruktur, bukan hard-code yang tersebar di widget:

| Kode | Singkatan | Nama material |
|---|---|---|
| 1 | PET/PETE | Polyethylene Terephthalate |
| 2 | HDPE | High-Density Polyethylene |
| 3 | PVC/V | Polyvinyl Chloride |
| 4 | LDPE | Low-Density Polyethylene |
| 5 | PP | Polypropylene |
| 6 | PS | Polystyrene |
| 7 | OTHER | Other / resin lainnya |

Setiap jenis resin sebaiknya memiliki nama Indonesia, nama material, deskripsi singkat, contoh penggunaan umum, dan catatan edukasi. Jangan menyatakan bahwa suatu plastik pasti dapat didaur ulang hanya karena memiliki kode tertentu. Kode RIC mengidentifikasi jenis resin, bukan jaminan bahwa fasilitas daur ulang setempat menerima material tersebut.

### 3.3 Penggabungan hasil YOLO dan OCR

- Jika YOLO hanya mendeteksi lokasi simbol secara generik, gunakan hasil OCR yang tervalidasi untuk menentukan kode resin.
- Jika model YOLO memiliki kelas spesifik per kode, bandingkan hasil kelas YOLO dengan teks OCR.
- Jika YOLO dan OCR sepakat serta confidence memenuhi ambang batas yang dapat dikonfigurasi, tampilkan hasil sebagai terdeteksi.
- Jika hasil YOLO dan OCR bertentangan, angka tidak terbaca, confidence rendah, atau lebih dari satu kode ditemukan tanpa kejelasan, tandai sebagai **Perlu diperiksa**. Jangan memaksakan satu hasil.
- Sediakan kemungkinan pengguna mengoreksi hasil secara manual. Simpan informasi bahwa hasil telah dikoreksi pengguna, nilai awal model, serta nilai final yang dikonfirmasi.
- Simpan `raw_ocr_text`, confidence masing-masing komponen bila tersedia, model version, dan status review agar hasil dapat diaudit.
- Tampilkan confidence sebagai indikator bantuan, bukan klaim akurasi ilmiah. Jelaskan kepada pengguna bahwa hasil AI dapat keliru.

### 3.4 Aset model dan larangan hasil palsu

Belum tentu file bobot YOLO dan OCR tersedia di repository. Karena itu:

- Cari terlebih dahulu apakah aset model sudah disediakan.
- Buat abstraksi/interface untuk detector dan OCR sehingga model dapat diganti tanpa mengubah UI atau repository.
- Siapkan lokasi aset yang jelas, misalnya `assets/models/` dan konfigurasi asset di `pubspec.yaml`.
- Dokumentasikan format model yang didukung, input size, layout tensor, urutan channel, normalisasi, output tensor, label map, NMS, quantization, serta cara konversi model.
- Untuk model YOLO, pilih runtime mobile yang kompatibel dengan format hasil ekspor, misalnya TensorFlow Lite atau ONNX Runtime Mobile. Jangan memilih runtime sebelum memeriksa format model yang sebenarnya.
- Pilih OCR yang berjalan on-device dan pastikan model/binary yang diperlukan tersedia secara lokal. Uji penggunaan pertama kali dalam kondisi airplane mode; jangan mengandalkan pengunduhan model diam-diam.
- Jalankan inferensi di luar main UI thread/isolate atau mekanisme native yang sesuai agar UI tidak freeze.
- Jika bobot belum ada, buat `MockDetector`/`MockOcrEngine` hanya untuk pengembangan UI dan pengujian alur. Beri label **MODE DEMO — bukan hasil AI nyata**. Jangan pernah menyajikan hasil mock sebagai hasil deteksi sungguhan.
- Jika model belum terpasang pada build produksi, tampilkan pesan yang jelas seperti “Model deteksi belum tersedia” dan jangan membuat prediksi palsu.

## 4. Arsitektur aplikasi

Gunakan pendekatan **feature-first** dengan pemisahan presentation, domain, dan data. Terapkan prinsip Clean Architecture secara proporsional; jangan membuat abstraksi berlebihan.

Contoh struktur yang disarankan (boleh disesuaikan setelah audit repository):

```text
lib/
  app/
    app.dart
    router.dart
    theme/
      app_colors.dart
      app_theme.dart
      app_typography.dart
  core/
    constants/
    errors/
    utils/
    services/
  features/
    onboarding/
      data/
      domain/
      presentation/
    home/
      presentation/
    detection/
      data/
      domain/
      presentation/
    history/
      data/
      domain/
      presentation/
    statistics/
      data/
      domain/
      presentation/
    resin_catalog/
      data/
      domain/
      presentation/
    settings/
      presentation/
    authentication/
      data/
      domain/
      presentation/
  shared/
    widgets/
    models/
  main.dart

assets/
  images/
  icons/
  models/

test/
```

Gunakan state management yang konsisten, disarankan Riverpod atau solusi setara yang sudah digunakan proyek. Buat dependency injection yang sederhana. UI tidak boleh memanggil runtime YOLO, OCR, atau database secara langsung.

Buat kontrak/interface yang jelas, setidaknya untuk:

- `ImageSourceService`
- `YoloDetector`
- `OcrEngine`
- `ResinCodeResolver`
- `DetectionRepository`
- `ResinCatalogRepository`
- `SyncService`
- `ConnectivityService`

Nama dan detail interface boleh disesuaikan dengan konvensi proyek.

## 5. Penyimpanan lokal dan sinkronisasi cloud

### 5.1 Offline-first

- Database lokal adalah sumber data utama untuk pengalaman aplikasi di perangkat.
- Simpan catatan deteksi ke database lokal terlebih dahulu. Jangan menunggu respons cloud untuk menampilkan hasil deteksi.
- Riwayat dan statistik harus tetap berfungsi dalam airplane mode.
- Gunakan SQLite melalui Drift atau package setara yang masih terawat. Pilih satu pendekatan dan jelaskan alasannya.
- Simpan file foto secara lokal dengan path yang valid. Jangan menyimpan data gambar berukuran besar sebagai string Base64 di database.

### 5.2 Skema data minimum

Buat skema yang setidaknya dapat menyimpan:

**DetectionRecord**

- `id`: UUID yang dibuat di perangkat dan stabil untuk proses sync.
- `ownerId`: ID akun pemilik jika akun sudah terhubung; nullable untuk mode lokal.
- `resinCode`: kode 1–7 atau null jika tidak dikenali.
- `resinLabel`: singkatan, misalnya PET/PETE atau HDPE.
- `resinName`: nama material.
- `rawOcrText`: teks mentah dari OCR.
- `yoloConfidence`: confidence deteksi YOLO jika tersedia.
- `ocrConfidence`: confidence OCR jika tersedia.
- `finalConfidence`: confidence keputusan akhir jika dapat dihitung secara valid.
- `reviewStatus`: misalnya `confirmed`, `needs_review`, atau `not_detected`.
- `isManuallyCorrected`: apakah pengguna mengoreksi hasil.
- `originalModelResult`: ringkasan hasil awal model sebelum koreksi.
- `imageLocalPath`: path foto di perangkat.
- `imageCloudPath`: path cloud bila pengguna mengizinkan upload foto.
- `source`: `camera` atau `gallery`.
- `capturedAt`: timestamp UTC.
- `modelVersion`: versi model yang digunakan.
- `syncStatus`: `pending`, `synced`, atau `failed`.
- `createdAt`, `updatedAt`, dan `deletedAt` bila menggunakan soft delete.

**ResinType**

- `code`, `abbreviation`, `materialName`, `nameInIndonesian`, `description`, `commonExamples`, dan `recyclingNote`.

Buat indeks pada kolom yang sering dipakai untuk filter dan agregasi, seperti `capturedAt`, `resinCode`, `ownerId`, dan `syncStatus`.

### 5.3 Desain sinkronisasi

Gunakan pola **local-first + sync queue/outbox**:

1. Simpan atau ubah data di SQLite.
2. Masukkan operasi ke tabel antrean sinkronisasi/outbox.
3. Deteksi perubahan konektivitas dan coba sinkronisasi ketika jaringan tersedia.
4. Jangan menganggap koneksi Wi-Fi/mobile data berarti internet benar-benar bisa diakses; tangani kegagalan request.
5. Gunakan retry dengan exponential backoff dan batas yang masuk akal.
6. Gunakan UUID sebagai ID stabil dan operasi upsert/idempotent agar pengiriman ulang tidak membuat duplikat.
7. Simpan status serta pesan error sync tanpa mengganggu fungsi deteksi.
8. Terapkan strategi konflik yang terdokumentasi. Koreksi manual pengguna tidak boleh tertimpa hasil model lama saat sync.
9. Gunakan soft delete/tombstone jika penghapusan harus tersinkron antarperangkat.
10. Jangan menjalankan beberapa proses sync bersamaan untuk record yang sama.

### 5.4 Akun dan privasi cloud

- Aplikasi harus dapat dipakai tanpa login untuk menyimpan data lokal dan melakukan deteksi offline.
- Sediakan jalur untuk menghubungkan akun agar riwayat dapat disinkronkan ke cloud dan digunakan lintas perangkat. Untuk MVP, email/password dapat digunakan jika tidak ada sistem autentikasi yang sudah ditentukan.
- Sinkronisasi cloud berjalan otomatis ketika pengguna sudah terautentikasi, sinkronisasi diaktifkan, dan jaringan tersedia.
- Gunakan Supabase/PostgreSQL sebagai pilihan default jika repository belum menentukan backend lain. Bungkus akses backend di dalam `SyncService`/remote data source agar provider dapat diganti.
- Terapkan row-level security atau mekanisme otorisasi setara sehingga pengguna hanya dapat mengakses data miliknya sendiri.
- Jangan pernah memasukkan service-role key ke aplikasi mobile.
- Secara default, sinkronkan metadata hasil deteksi. **Jangan upload foto pengguna secara otomatis** kecuali pengguna memberikan persetujuan yang jelas atau mengaktifkan opsi backup foto.
- Sediakan pilihan “Sinkronisasi otomatis”, “Backup foto”, dan status sinkronisasi terakhir di halaman pengaturan.
- Jika backend belum dikonfigurasi, fitur offline tetap berjalan normal dan UI menampilkan status “Belum terhubung ke cloud”.

## 6. Rancangan UI/UX

### 6.1 Referensi visual

Gunakan gambar referensi yang dilampirkan pengguna sebagai inspirasi struktur dan kualitas visual, bukan untuk menyalin tema barber/salon. Jika agent berjalan di workspace lokal dan gambar belum ada di repository, minta pengguna menaruh gambar tersebut di `docs/design_reference.png` atau melampirkannya langsung ke sesi agent. Jangan mengasumsikan path sementara dari komputer/chat lain akan dapat diakses.

Hal yang diadaptasi dari referensi:

- onboarding dengan visual besar, judul kuat, deskripsi singkat, dan CTA yang jelas;
- beranda dengan header sapaan, kartu fitur utama, kategori/shortcut, dan konten berbentuk kartu;
- halaman detail dengan gambar besar di bagian atas, informasi penting yang terstruktur, dan tombol aksi utama di bagian bawah;
- navigasi sederhana dan bottom navigation;
- komposisi yang lapang, hierarki teks yang jelas, dan elemen dengan sudut membulat.

Ganti seluruh konten salon/barber dengan konteks identifikasi plastik. Gunakan foto/ilustrasi kemasan plastik dan simbol RIC yang relevan. Jangan menggunakan foto barber, gunting rambut, harga layanan salon, atau konten contoh yang tidak relevan.

### 6.2 Identitas visual

Arah desain: **fresh, eco-friendly, clean, modern, approachable, dan trustworthy**.

Palet awal (boleh disempurnakan, tetapi konsisten):

- Deep forest green: `#145A3A`
- Primary green: `#1F8A5B`
- Emerald: `#2DBE83`
- Soft mint: `#DDF5E8`
- Pale background: `#F6FBF7`
- Dark text: `#183126`
- Secondary text: `#718279`
- White: `#FFFFFF`

Gunakan gradasi hijau, misalnya deep forest ke emerald, secara terarah pada hero card, CTA, atau elemen sorotan. Jangan membuat semua komponen bergradasi sehingga tampilan terasa ramai.

Pedoman bentuk:

- Card radius sekitar 20–28 px.
- Button radius sekitar 16–20 px atau pill sesuai konteks.
- Input/search radius besar dan nyaman disentuh.
- Gunakan soft shadow tipis, border halus, whitespace yang cukup, dan ikon yang konsisten.
- Hindari sudut tajam, layout padat, dan warna hijau neon yang terlalu dominan.
- Pastikan kontras teks cukup dan ukuran tap target nyaman.
- Dukung ukuran layar Android dan iOS, SafeArea, serta keyboard insets.

Gunakan tipografi modern dan mudah dibaca. Simpan warna, radius, spacing, typography, serta elevation dalam design token/theme, bukan nilai acak yang tersebar.

### 6.3 Struktur halaman

#### A. Onboarding / welcome

- Ilustrasi/foto kemasan plastik dengan simbol RIC.
- Headline contoh: “Kenali Jenis Plastik, Lebih Mudah.”
- Deskripsi singkat: “Pindai kode resin pada kemasan dan pahami jenis materialnya.”
- CTA utama: “Mulai Deteksi”.
- Opsi sekunder untuk melewati onboarding.
- Maksimal beberapa slide; jangan membuat onboarding panjang.

#### B. Beranda

- Header sapaan pengguna atau “Halo!” jika belum login.
- Status perangkat: model siap digunakan dan status cloud (offline/online/sync).
- Kartu hero dengan gradasi hijau: “Identifikasi plastik dalam satu foto”.
- Dua aksi utama: “Buka Kamera” dan “Pilih dari Galeri”.
- Shortcut katalog kode resin 1–7.
- Ringkasan singkat jumlah deteksi lokal dan deteksi terbaru.
- Bagian riwayat terbaru yang dapat dibuka ke detail.

#### C. Halaman deteksi / kamera

- Preview kamera yang jelas dengan kontrol flash bila didukung.
- Tombol capture besar dan mudah dijangkau.
- Tombol galeri.
- Panduan singkat agar pengguna memotret simbol RIC dengan fokus, cahaya cukup, dan tidak terpotong.
- Overlay/bingkai panduan bersifat opsional; jangan mengklaim bahwa overlay tersebut adalah hasil deteksi YOLO sebelum proses inferensi selesai.
- Tampilkan loading/progress yang informatif ketika inferensi berlangsung.
- Tangani izin kamera ditolak, kamera tidak tersedia, file rusak, dan format tidak didukung.

#### D. Halaman hasil deteksi

- Tampilkan crop area logo RIC jika tersedia serta foto sumber.
- Tampilkan kode resin besar, singkatan, dan nama material.
- Deskripsi dan contoh penggunaan umum.
- Tampilkan status: “Terdeteksi”, “Perlu diperiksa”, atau “Kode tidak ditemukan”.
- Tampilkan confidence secara wajar jika tersedia, beserta keterangan bahwa itu estimasi model.
- Tampilkan ringkasan teks OCR yang dibaca.
- Sediakan aksi “Koreksi hasil” untuk memilih kode 1–7 secara manual.
- Sediakan aksi untuk menyimpan/menandai hasil dan kembali ke beranda.
- Jangan hanya menampilkan angka confidence tanpa menjelaskan keterbatasannya.

#### E. Riwayat

- Daftar deteksi dengan thumbnail lokal, kode resin, singkatan, tanggal, dan status review/sync.
- Search/filter berdasarkan kode resin, rentang tanggal, dan status.
- Empty state yang mengarahkan pengguna melakukan deteksi pertama.
- Detail record dapat dibuka kembali.
- Penghapusan record harus memiliki konfirmasi dan mengikuti aturan sinkronisasi.

#### F. Statistik

Tampilkan statistik yang dihitung dari record nyata di database lokal (termasuk record cloud yang sudah disinkronkan):

- total deteksi;
- distribusi deteksi per kode resin 1–7;
- persentase tiap kategori;
- tren jumlah deteksi per hari/minggu/bulan;
- kategori yang paling sering ditemukan;
- filter periode waktu.

Gunakan grafik yang mudah dibaca dan tetap memiliki tampilan kosong ketika belum ada data. Pastikan agregasi tidak menghitung record yang sama dua kali akibat sinkronisasi. Beri label bahwa statistik menggambarkan aktivitas deteksi pengguna, bukan statistik komposisi sampah di lingkungan.

#### G. Katalog jenis resin

- Grid/list 7 jenis resin dengan nomor kode yang mudah dikenali.
- Detail edukatif untuk setiap jenis.
- Tegaskan bahwa kode resin bukan jaminan penerimaan daur ulang di suatu wilayah.

#### H. Profil / pengaturan

- Status mode lokal atau akun yang terhubung.
- Pengaturan sinkronisasi otomatis.
- Pengaturan backup foto (default nonaktif).
- Status sinkronisasi terakhir dan tombol sync manual.
- Informasi versi aplikasi dan versi model.
- Opsi hapus data lokal dan/atau data cloud dengan konfirmasi yang sesuai.

### 6.4 Navigasi

Gunakan bottom navigation yang sederhana, misalnya:

- Beranda
- Deteksi
- Riwayat
- Statistik

Profil/pengaturan dapat diakses dari ikon di header atau salah satu area navigasi. Jangan menjejalkan terlalu banyak tab.

### 6.5 Micro-interaction dan state UI

Buat state UI yang jelas untuk:

- loading kamera;
- proses inferensi;
- hasil sukses;
- hasil perlu ditinjau;
- kode tidak ditemukan;
- model belum tersedia;
- permission ditolak;
- offline;
- sync pending/success/failed;
- empty history dan empty statistics;
- error database atau file.

Gunakan animasi ringan dan singkat. Hormati reduced motion bila memungkinkan. Jangan mengorbankan responsivitas demi animasi.

## 7. Kebutuhan fungsional dan acceptance criteria

Aplikasi dianggap memenuhi MVP jika seluruh kondisi berikut dapat diuji:

1. Pengguna dapat membuka aplikasi tanpa internet.
2. Pengguna dapat mengambil gambar dari kamera atau memilih gambar dari galeri.
3. Gambar diteruskan ke pipeline YOLO dan OCR melalui interface yang benar.
4. Jika aset model nyata tersedia, inferensi berjalan pada perangkat tanpa internet.
5. Jika model belum tersedia, aplikasi menyampaikan kondisi tersebut dan tidak mengarang prediksi.
6. Hasil dapat memetakan kode RIC 1–7 ke katalog yang benar.
7. Kasus hasil ambigu/konflik ditandai perlu diperiksa, bukan dipaksakan.
8. Pengguna dapat mengoreksi hasil deteksi secara manual.
9. Setiap hasil tersimpan ke database lokal dan muncul di riwayat.
10. Statistik dihitung berdasarkan data yang benar-benar tersimpan dan tidak menggandakan record.
11. Setelah jaringan tersedia dan akun cloud terhubung, antrean data tersinkronisasi otomatis.
12. Kegagalan sync tidak menghilangkan atau menghambat data lokal.
13. Data seorang pengguna tidak dapat diakses pengguna lain.
14. UI mengikuti design system hijau, rounded, dan adaptasi visual dari referensi.
15. Tidak ada crash pada kondisi izin ditolak, model tidak ada, gambar invalid, atau jaringan terputus.

## 8. Testing yang harus disiapkan

Buat test yang realistis dan relevan:

- unit test untuk normalisasi OCR dan pemetaan kode resin;
- unit test untuk keputusan confidence dan status review;
- unit test untuk aturan konflik YOLO vs OCR;
- repository test untuk insert, update, filter, agregasi statistik, dan soft delete;
- sync test untuk retry, idempotency, duplikasi, serta konflik koreksi manual;
- widget test untuk state loading, success, needs review, empty, dan error;
- integration test untuk alur pilih gambar → inferensi (mock saat test) → simpan lokal → tampil di riwayat;
- verifikasi bahwa fitur inti tetap dapat digunakan pada airplane mode setelah aplikasi dan model terpasang.

Jangan menguji integrasi cloud hanya dengan menganggap request berhasil. Sediakan test untuk timeout, offline, unauthorized, dan server error.

## 9. Dokumentasi dan hasil akhir yang harus dibuat

Buat atau perbarui:

- `README.md`: tujuan aplikasi, fitur, prasyarat, cara menjalankan, struktur folder, dan langkah build.
- `docs/architecture.md`: arsitektur, alur inferensi, dan diagram sederhana.
- `docs/model_integration.md`: format/penempatan model YOLO dan OCR, preprocessing, label map, output tensor, threshold, serta cara mengganti model.
- `docs/offline_sync.md`: skema data, antrean sync, conflict policy, autentikasi, dan konfigurasi cloud.
- `.env.example` atau konfigurasi contoh tanpa secret asli.
- `test/`: unit/widget/integration test sesuai cakupan yang sudah dibuat.

Pada akhir setiap milestone, laporkan:

1. File/fitur yang dibuat atau diubah.
2. Cara menjalankan dan menguji.
3. Hasil `flutter analyze` dan test.
4. Dependensi baru beserta alasan.
5. Hal yang belum dapat diselesaikan dan input yang masih diperlukan (misalnya file bobot YOLO, model OCR, dataset, atau kredensial cloud).

## 10. Urutan milestone implementasi

Kerjakan dengan urutan berikut kecuali audit repository menunjukkan urutan lain lebih tepat:

**Milestone 1 — Foundation & design system**

- Audit repository.
- Siapkan struktur proyek, theme hijau, typography, reusable rounded cards/buttons, routing, dan bottom navigation.
- Implementasikan onboarding dan halaman utama menggunakan data placeholder yang diberi label jelas.

**Milestone 2 — UI alur deteksi**

- Integrasi kamera dan galeri.
- Buat halaman preview, capture, loading, hasil, koreksi manual, serta error state.
- Gunakan mock inference yang secara eksplisit ditandai sebagai demo.

**Milestone 3 — Local database & history**

- Implementasikan SQLite, katalog resin, penyimpanan hasil, riwayat, filter, dan statistik lokal.

**Milestone 4 — On-device ML integration**

- Integrasikan runtime YOLO dan OCR yang sesuai dengan aset model nyata.
- Implementasikan preprocessing, ROI extraction, OCR normalization, resolver, confidence, dan status review.
- Verifikasi uji offline di perangkat/emulator yang sesuai.

**Milestone 5 — Cloud sync**

- Integrasikan autentikasi dan backend cloud.
- Implementasikan outbox, retry, idempotency, konflik, status sync, dan RLS/authorization.
- Verifikasi offline → online → sync tanpa data ganda atau hilang.

**Milestone 6 — Quality & release readiness**

- Lengkapi test, aksesibilitas, responsive layout, error handling, dokumentasi, ikon/splash, dan build Android.
- Laporkan keterbatasan yang masih ada secara jujur.

---

## 11. Instruksi mulai untuk agent

Mulai dengan **Milestone 1** setelah mengaudit repository. Jangan langsung mengasumsikan file model YOLO/OCR atau konfigurasi cloud sudah tersedia. Gunakan gambar referensi terlampir untuk menangkap bahasa visualnya: onboarding visual besar, kartu hero pada beranda, halaman detail dengan informasi yang terstruktur, tombol aksi kuat, dan sudut membulat. Adaptasikan semuanya ke tema hijau dan konteks identifikasi resin plastik.

Sebelum melakukan perubahan besar, berikan ringkasan audit serta rencana file yang akan dibuat/diubah. Setelah itu implementasikan milestone pertama secara nyata, jalankan `dart format`, `flutter analyze`, dan test yang relevan, lalu laporkan hasilnya. Lanjutkan ke milestone berikutnya secara bertahap.

**Prioritas utama:** aplikasi harus benar-benar offline-first, hasil AI tidak boleh direkayasa, data pengguna tidak boleh hilang saat sinkronisasi, dan UI harus terasa sebagai produk mobile yang matang—bukan sekadar kumpulan halaman demo.
