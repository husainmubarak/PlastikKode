# Integrasi model

Pipeline preprocessing, ROI, resin-code resolver, keputusan hasil, dan OCR Latin native tersedia. Android memakai ML Kit Latin yang dibundel. OCR bukan model yang dilatih dari dataset RIC. iOS belum siap sampai resource Latin ML Kit dimasukkan ke target Xcode dan diuji.

YOLO11n sudah dilatih sebagai detektor satu kelas `ric_logo` dan diekspor ONNX. Dataset, lisensi, split, instruksi reproduksi, dan metrik dicatat di [`ml/README.md`](../ml/README.md). Pada held-out test (7.699 gambar, 793 anotasi RIC), precision 0,327, recall 0,985, mAP50 0,477 dan mAP50-95 0,426. Precision ini belum cukup untuk mengaktifkan prediksi resin otomatis; model tetap tidak dipasang ke aplikasi. Pipeline tetap mengembalikan `modelUnavailable` saat model/runtime belum siap, sehingga tidak menghasilkan prediksi palsu.

Langkah integrasi berikutnya adalah memperbaiki false positive dengan anotasi yang lebih lengkap dan hard negatives yang beragam, mengukur precision/recall pada threshold operasi dari validation set, lalu memverifikasi tensor ONNX dan benchmark offline di Android. Setelah kualitas memadai, detector adapter harus memetakan bounding box ke koordinat ternormalisasi dan mengirim ROI ke OCR; hasil ambigu harus meminta review.
