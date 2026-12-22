# PlastikKode model development

## YOLO RIC candidate detector

The current prototype was trained from the University of Bologna **Recycling Symbols Dataset** (Dataset v1.2 / SevenPlastics subset). The source dataset is licensed **CC BY-NC 4.0**; keep the derived weights and any deployment non-commercial unless separate commercial rights are obtained. Source page and terms: [MI@BioLab](https://miatbiolab.csr.unibo.it/datasets/the-recycling-symbols-dataset/). Downloaded source files and extracted images are intentionally ignored by Git.

`prepare_ric_dataset.py` creates one `ric_logo` detection class from the available triangle annotations and constructs object/session-separated train and validation data. The independent test set follows the dataset authors' held-out `test_sessions.npy` object IDs and includes 793 annotated RIC images plus 6,906 definite non-RIC/background images. Annotation coverage is partial, so these results are a prototype gate, not a production accuracy claim.

### Current run

- Base: YOLO11n pretrained checkpoint, 416 px, CUDA RTX 3050 Laptop.
- Training: 40 incremental epochs from the first 80-epoch run, adding 499 non-RIC hard-negative samples grouped by object between train and validation.
- Held-out test: 7,699 images; 793 annotated RIC instances.
- Precision: 0.327; recall: 0.985; mAP50: 0.477; mAP50-95: 0.426.
- Result JSON: `model_evaluation.json`.
- Checkpoints and ONNX export are under the ignored `runs/` directory.

The high recall with low precision means this checkpoint still produces too many false positives for automatic resin identification. Do not enable it in the app yet. It is a real detector candidate, not a resin-code classifier: OCR must read the number/text within a detected RIC region, and the app must abstain when the evidence is ambiguous.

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
- Improve annotation coverage and hard-negative diversity, then evaluate on a second independent real-world set.
- Tune a confidence threshold using validation data and report precision/recall at that operating point.
- Verify ONNX output and benchmark cold start, inference time and memory on Android hardware.
- Only then bundle a model and enable the detector in the Flutter pipeline.
