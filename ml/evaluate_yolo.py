from __future__ import annotations

import argparse
import json
from pathlib import Path

from ultralytics import YOLO


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--weights", type=Path, required=True)
    parser.add_argument("--data", type=Path, default=Path("ml/data/yolo_ric/data.yaml"))
    parser.add_argument("--device", default="0")
    args = parser.parse_args()
    if not args.weights.is_file():
        raise SystemExit(f"Weights not found: {args.weights}")
    model = YOLO(str(args.weights))
    metrics = model.val(
        data=str(args.data.resolve()), split="test", imgsz=416, batch=16,
        device=args.device, plots=True, project="runs/plastikkode_eval", name="heldout",
    )
    results = {key: float(value) for key, value in metrics.results_dict.items()}
    print(json.dumps(results, indent=2))
    out = Path("ml/model_evaluation.json")
    out.write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
