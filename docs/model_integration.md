# Integrasi Model

Status: belum ada aset model di repository. Tidak ada runtime YOLO atau OCR yang ditambahkan sampai model nyata tersedia. `UnavailableDetectionEngine` melaporkan kondisi model missing; halaman hasil tidak mengarang prediksi.

Sebelum memilih runtime, sediakan bobot YOLO hasil ekspor beserta dokumentasi input size, tensor layout, urutan channel, normalisasi, output tensor, label map, NMS, quantization, dan versi model. OCR harus menyertakan binary/model lokal agar penggunaan pertama dan inferensi dapat berlangsung offline.

Integrasi nanti harus mengikuti alur image validation/preprocessing → YOLO → ROI crop → OCR → resolver kode resin → keputusan review. Model generik membutuhkan OCR tervalidasi untuk memilih kode. Konflik atau bukti lemah harus berstatus perlu diperiksa; model yang tidak tersedia harus menghasilkan status tidak tersedia, bukan tebakan.
