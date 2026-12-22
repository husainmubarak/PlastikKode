from __future__ import annotations

import argparse
from pathlib import Path

from ultralytics import YOLO


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Train and export PlastikKode RIC detector")
    parser.add_argument("--data", type=Path, required=True, help="YOLO data.yaml from a licensed RIC dataset")
    parser.add_argument("--epochs", type=int, default=100)
    parser.add_argument("--imgsz", type=int, default=416)
    parser.add_argument("--batch", type=int, default=16)
    parser.add_argument("--device", default="cpu", help="cpu, 0, or another Ultralytics device selector")
    parser.add_argument("--project", type=Path, default=Path("runs/plastikkode"))
    parser.add_argument("--name", default="ric-yolo11n")
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--weights", default="yolo11n.pt", help="Pretrained or previous checkpoint")
    parser.add_argument("--export-format", choices=("onnx", "tflite", "none"), default="onnx")
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    data = args.data.resolve()
    if not data.is_file():
        raise SystemExit(f"Dataset config not found: {data}")
    if args.epochs <= 0 or args.imgsz <= 0 or args.batch <= 0:
        raise SystemExit("epochs, imgsz, and batch must be positive")

    model = YOLO(args.weights)
    model.train(
        data=str(data),
        epochs=args.epochs,
        imgsz=args.imgsz,
        batch=args.batch,
        device=args.device,
        project=str(args.project),
        name=args.name,
        seed=args.seed,
        deterministic=True,
        pretrained=True,
        workers=4,
        plots=True,
    )

    best = Path(model.trainer.save_dir) / "weights" / "best.pt"
    if not best.is_file():
        raise SystemExit(f"Training did not produce weights: {best}")
    trained = YOLO(str(best))
    metrics = trained.val(data=str(data), split="val", imgsz=args.imgsz, device=args.device)
    print(f"VALIDATION metrics: {metrics.results_dict}")
    if args.export_format != "none":
        exported = trained.export(
            format=args.export_format,
            imgsz=args.imgsz,
            int8=False,
            nms=True,
            opset=17 if args.export_format == "onnx" else None,
        )
        print(f"Exported {args.export_format.upper()}: {exported}")
    print("Review test metrics and verify exported output tensors before copying any model into the app.")


if __name__ == "__main__":
    main()
