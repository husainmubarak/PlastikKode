# PlastikKode model development

## YOLO RIC candidate detector

The current prototype was trained from the University of Bologna **Recycling Symbols Dataset** (Dataset v1.2 / SevenPlastics subset). The source dataset is licensed **CC BY-NC 4.0**; keep the derived weights and any deployment non-commercial unless separate commercial rights are obtained. Source page and terms: [MI@BioLab](https://miatbiolab.csr.unibo.it/datasets/the-recycling-symbols-dataset/). Downloaded source files and extracted images are intentionally ignored by Git.

`prepare_ric_dataset.py` creates one `ric_logo` detection class from the available triangle annotations and constructs object/session-separated train and validation data. The independent test set follows the dataset authors' held-out `test_sessions.npy` object IDs and includes 793 annotated RIC images plus 6,906 definite non-RIC/background images. Annotation coverage is partial, so these results are a prototype gate, not a production accuracy claim.

### Current run

- Base: YOLO11n pretrained checkpoint, 416 px, CUDA RTX 3050 Laptop.
- Training: 40 incremental epochs from the first 80-epoch run, adding 499 non-RIC hard-negative samples grouped by object between train and validation.
- Held-out test at confidence 0.8 / IoU 0.5: 7,699 images; 786 true positives, 1,939 false positives and 7 false negatives (precision 0.288, recall 0.991, F1 0.447).
- The same fixed-threshold evaluator selected 0.8 on validation (66 TP, 16 FP, 2 FN; precision 0.805, recall 0.971, F1 0.880). The large validation-to-test gap shows that the validation set does not represent held-out symbol/session diversity well enough.
- Earlier threshold-agnostic Ultralytics test metrics: precision 0.327, recall 0.985, mAP50 0.477, mAP50-95 0.426.
- Result JSON: `model_evaluation.json`, including top false-positive and false-negative examples.
- Training checkpoints and the source ONNX export are under the ignored `runs/` directory. The exported ONNX used by Flutter is bundled at `assets/models/ric_yolo11n.onnx`.

The high recall with low precision means this checkpoint still produces too many false positives for automatic resin identification. Sample errors include paper (`PAP20`) and iron (`FE40`) recycling marks, with predictions spanning much of the frame. The app now loads it as an experimental detector and requires manual confirmation even when OCR agrees. The dedicated `Negative` folder only contains held-out test object IDs, so those images were deliberately not moved into training. New representative paper/metal and packaging-symbol negatives are required. It is a real detector candidate, not a resin-code classifier: OCR must read the number/text within a detected RIC region, and ambiguous evidence must require review.

### Reproduce

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r ml/requirements.txt
python ml/prepare_ric_dataset.py --source ml/data/recycling-symbols/Dataset_RecyclingSymbols --output ml/data/yolo_ric
python ml/train_yolo.py --data ml/data/yolo_ric/data.yaml --device 0 --epochs 80 --imgsz 416 --batch 8 --name ric-yolo11n
python ml/train_yolo.py --data ml/data/yolo_ric/data.yaml --weights runs/detect/runs/plastikkode/ric-yolo11n/weights/best.pt --device 0 --epochs 40 --imgsz 416 --batch 8 --name ric-yolo11n-hardneg
python ml/evaluate_yolo.py --weights runs/detect/runs/plastikkode/ric-yolo11n-hardneg/weights/best.pt --device 0
```

The training script now exports ONNX by default because Ultralytics' TFLite/LiteRT exporter does not support Windows. Use `--export-format none` to skip export or `--export-format tflite` on a supported Linux/macOS host. Check exported tensor names, shapes, preprocessing and output decoding before writing an app adapter.

## OCR

The app's OCR adapter uses native on-device Latin text recognition. It is not trained on the recycling dataset. Android Latin recognition is available through ML Kit; iOS resource bundling/build validation is still required.

## Next acceptance work

- Inspect false positives and missed RICs by material, angle, size, contrast, embossing and clutter.
- Improve annotation coverage and hard-negative diversity with separate object IDs, then evaluate on a second independent real-world set.
- Tune a confidence threshold using validation data and report precision/recall at that operating point.
- Verify ONNX output and benchmark cold start, inference time and memory on Android hardware.
- Only then bundle a model and enable the detector in the Flutter pipeline.
