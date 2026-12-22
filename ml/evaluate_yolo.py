from __future__ import annotations

import argparse
import json
from pathlib import Path

from ultralytics import YOLO


def labels_for(image_path: Path, image_dir: Path) -> list[tuple[float, float, float, float]]:
    label = image_dir.parent / "labels" / f"{image_path.stem}.txt"
    boxes = []
    if not label.is_file():
        return boxes
    for line in label.read_text(encoding="utf-8").splitlines():
        fields = line.split()
        if len(fields) != 5:
            continue
        _, x, y, width, height = map(float, fields)
        boxes.append((x, y, width, height))
    return boxes


def iou_xywh(a: tuple[float, float, float, float], b: tuple[float, float, float, float]) -> float:
    ax, ay, aw, ah = a
    bx, by, bw, bh = b
    left, top = max(ax - aw / 2, bx - bw / 2), max(ay - ah / 2, by - bh / 2)
    right, bottom = min(ax + aw / 2, bx + bw / 2), min(ay + ah / 2, by + bh / 2)
    intersection = max(0.0, right - left) * max(0.0, bottom - top)
    union = aw * ah + bw * bh - intersection
    return intersection / union if union > 0 else 0.0


def evaluate(
    model: YOLO, image_dir: Path, thresholds: list[float], device: str,
) -> tuple[list[dict[str, float | int]], dict[str, list[dict[str, object]]]]:
    counts = {threshold: {"tp": 0, "fp": 0, "fn": 0} for threshold in thresholds}
    audit: dict[str, list[dict[str, object]]] = {"false_positives": [], "false_negatives": []}
    results = model.predict(
        source=str(image_dir), imgsz=416, batch=1,
        device=device, conf=min(thresholds), iou=0.7, stream=True, verbose=False,
    )
    for result in results:
        image = Path(result.path)
        truths = labels_for(image, image_dir)
        height, width = result.orig_shape
        predictions: list[tuple[float, float, float, float, float]] = []
        if result.boxes is not None:
            for box, confidence in zip(result.boxes.xyxy.cpu().tolist(), result.boxes.conf.cpu().tolist(), strict=True):
                left, top, right, bottom = box
                predictions.append((
                    confidence,
                    (left + right) / (2 * width),
                    (top + bottom) / (2 * height),
                    (right - left) / width,
                    (bottom - top) / height,
                ))
        for threshold in thresholds:
            available = set(range(len(truths)))
            tp = fp = 0
            selected = sorted((p for p in predictions if p[0] >= threshold), reverse=True)
            image_fp: list[tuple[float, tuple[float, float, float, float]]] = []
            for _, x, y, w, h in selected:
                candidate = (x, y, w, h)
                match = max(available, key=lambda index: iou_xywh(candidate, truths[index]), default=None)
                if match is not None and iou_xywh(candidate, truths[match]) >= 0.5:
                    available.remove(match)
                    tp += 1
                else:
                    fp += 1
                    image_fp.append((_, candidate))
            if threshold == max(thresholds):
                audit["false_positives"].extend(
                    {"image": image.name, "confidence": round(score, 5), "box_xywh_normalized": [round(v, 5) for v in box]}
                    for score, box in image_fp
                )
                audit["false_negatives"].extend(
                    {"image": image.name, "box_xywh_normalized": [round(v, 5) for v in truths[index]]}
                    for index in available
                )
            counts[threshold]["tp"] += tp
            counts[threshold]["fp"] += fp
            counts[threshold]["fn"] += len(available)

    report = []
    for threshold, values in counts.items():
        tp, fp, fn = values["tp"], values["fp"], values["fn"]
        precision = tp / (tp + fp) if tp + fp else 0.0
        recall = tp / (tp + fn) if tp + fn else 0.0
        f1 = 2 * precision * recall / (precision + recall) if precision + recall else 0.0
        report.append({"threshold": threshold, **values, "precision": precision, "recall": recall, "f1": f1})
    audit["false_positives"] = sorted(audit["false_positives"], key=lambda item: float(item["confidence"]), reverse=True)[:100]
    audit["false_negatives"] = audit["false_negatives"][:100]
    return report, audit


def main() -> None:
    parser = argparse.ArgumentParser(description="Measure fixed-confidence precision/recall and select threshold on validation")
    parser.add_argument("--weights", type=Path, required=True)
    parser.add_argument("--data", type=Path, default=Path("ml/data/yolo_ric/data.yaml"))
    parser.add_argument("--device", default="0")
    parser.add_argument("--thresholds", default="0.05,0.1,0.2,0.3,0.4,0.5,0.6,0.7,0.8")
    parser.add_argument("--skip-test", action="store_true")
    args = parser.parse_args()
    if not args.weights.is_file():
        raise SystemExit(f"Weights not found: {args.weights}")
    thresholds = [float(value) for value in args.thresholds.split(",")]
    if not thresholds or any(value <= 0 or value >= 1 for value in thresholds):
        raise SystemExit("Thresholds must be comma-separated values between 0 and 1")

    data_dir = args.data.resolve().parent
    model = YOLO(str(args.weights))
    validation, _ = evaluate(model, data_dir / "val/images", thresholds, args.device)
    selected = max(validation, key=lambda row: float(row["f1"]))
    report: dict[str, object] = {"validation_sweep_iou50": validation, "selected_threshold": selected["threshold"]}
    if not args.skip_test:
        test_metrics, test_audit = evaluate(
            model, data_dir / "test/images", [float(selected["threshold"])], args.device
        )
        report["heldout_test_at_selected_threshold_iou50"] = test_metrics[0]
        report["test_error_examples"] = test_audit
    Path("ml/model_evaluation.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
