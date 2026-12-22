# Integrasi model

Pipeline preprocessing, ROI, keputusan hasil, dan OCR Latin native sekarang terhubung dengan detektor YOLO11n melalui ONNX Runtime. Android memuat model dari asset lokal; inferensi tidak perlu jaringan. OCR Android memakai ML Kit Latin. iOS belum didukung karena target iOS belum disiapkan dan resource Latin ML Kit belum dipasang.

Model mendeteksi satu kelas generik `ric_logo`, bukan tujuh tipe resin. Input ONNX adalah float32 `[1,3,416,416]` RGB ternormalisasi dengan letterbox abu-abu 114; output NMS `[1,1000,6]` berisi `x1,y1,x2,y2,confidence,class_id`. Adapter mengembalikan kotak ternormalisasi dan hanya meneruskan confidence minimal 0,8 ke ROI OCR. Hasil `detected` tetap mensyaratkan OCR kode valid dengan confidence; hasil ambigu menjadi `needsReview`.

Metrik held-out pada threshold 0,8 / IoU 0,5 adalah 786 TP, 1.939 FP, 7 FN (precision 0,288, recall 0,991, F1 0,447). Threshold 0,99 menghapus seluruh deteksi, jadi tidak memberi perbaikan yang berguna. Ini belum memenuhi kualitas produksi. Aplikasi menampilkan peringatan bahwa detektor eksperimental, dan hasil yang lolos YOLO/OCR tetap meminta konfirmasi manual. Sumber data, lisensi, metode evaluasi dan error examples ada di [`ml/README.md`](../ml/README.md) dan [`ml/model_evaluation.json`](../ml/model_evaluation.json). Bobot turunan hanya untuk penggunaan nonkomersial kecuali hak terpisah diperoleh.

Adapter ONNX dan decoder tensor diuji dengan unit test. Perlu pengujian di emulator/perangkat Android untuk memastikan native runtime load, mode pesawat, latency dan memori. Sebelum penggunaan produksi, tambah hard-negative paper/metal/simbol kemasan yang terpisah dari held-out test, lalu latih ulang dan evaluasi pada sumber independen.
