# PlastikKode model asset

`ric_yolo11n.onnx` is the locally trained YOLO11n generic RIC-logo detector. It is a detector, not a resin-code classifier; on-device Latin OCR resolves the text in detected regions. Training source: [The Recycling Symbols Dataset by MI@BioLab](https://miatbiolab.csr.unibo.it/datasets/the-recycling-symbols-dataset/), CC BY-NC 4.0. This derived model and the app build containing it are for non-commercial use unless separate rights are obtained.

ONNX contract: input `images`, float32 `[1, 3, 416, 416]`, RGB, values in `[0, 1]`, letterboxed with 114 gray. Output `output0`, float32 `[1, 1000, 6]`, rows `[x1, y1, x2, y2, confidence, class_id]` after NMS. Class 0 is `ric_logo`. Runtime filters at confidence 0.8 and maps boxes back from letterboxed input coordinates.

Held-out fixed-threshold performance is precision 0.288, recall 0.991, F1 0.447 at threshold 0.8 / IoU 0.5. False positives remain frequent; app results need user review.
