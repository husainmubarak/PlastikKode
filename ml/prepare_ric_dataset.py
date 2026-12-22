from __future__ import annotations

import argparse
import csv
import hashlib
import random
import re
import shutil
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image


CLASS_TOKENS = {"PET01", "PEHD02", "HDPE02", "PVC03", "PELD04", "LDPE04", "PP05", "PS06", "OTHER07"}


def object_id(name: str) -> int | None:
    match = re.match(r"(?:negative_)?(\d+)_", name, flags=re.IGNORECASE)
    return int(match.group(1)) if match else None


def is_ric(name: str) -> bool:
    parts = Path(name).stem.split("_")
    return any(re.fullmatch(token, part, flags=re.IGNORECASE) for token in CLASS_TOKENS for part in parts)


def image_hash(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, default=Path("ml/data/recycling-symbols/Dataset_RecyclingSymbols"))
    parser.add_argument("--output", type=Path, default=Path("ml/data/yolo_ric"))
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()
    source = args.source.resolve()
    output = args.output.resolve()
    kaggle_images = source / "KaggleDataset/SevenPlastics_ReducedFlattened"
    kaggle_csv = source / "KaggleDataset/Bbox_SevenPlastics_ReducedFlattened.csv"
    video_root = source / "Our_dataset/Dataset_v1.2"
    triangle_csv = source / "Our_dataset/triangle_bounding_boxes.csv"
    test_ids_path = source / "test_sessions.npy"
    for required in [kaggle_images, kaggle_csv, video_root, triangle_csv, test_ids_path]:
        if not required.exists():
            raise SystemExit(f"Missing dataset source: {required}")

    test_ids = set(int(value) for value in np.load(test_ids_path, allow_pickle=False).tolist())
    rng = random.Random(args.seed)
    output.mkdir(parents=True, exist_ok=True)
    for split in ("train", "val", "test"):
        for kind in ("images", "labels"):
            folder = output / split / kind
            if folder.exists():
                shutil.rmtree(folder)
            folder.mkdir(parents=True, exist_ok=True)

    kaggle_rows: list[tuple[Path, tuple[int, int, int, int, int, int]]] = []
    with kaggle_csv.open(encoding="utf-8-sig", newline="") as handle:
        for row in csv.reader(handle):
            if len(row) < 8 or row[0].lower() != "triangle":
                continue
            image_path = kaggle_images / row[5]
            if image_path.is_file():
                kaggle_rows.append((image_path, tuple(int(value) for value in row[1:5]) + tuple(int(value) for value in row[6:8])))
    if not kaggle_rows:
        raise SystemExit("No annotated RIC images found in the SevenPlastics source.")

    # The imported SevenPlastics export has one placeholder object ID, so use
    # a deterministic per-class image split. The final test set is from a
    # separate video dataset and grouped by the source's held-out object IDs.
    train_rows: list[tuple[Path, tuple[int, int, int, int, int, int]]] = []
    val_rows: list[tuple[Path, tuple[int, int, int, int, int, int]]] = []
    by_class: dict[str, list[tuple[Path, tuple[int, int, int, int, int, int]]]] = {}
    for item in kaggle_rows:
        name = item[0].stem.upper()
        token = next((part for part in name.split("_") if part in CLASS_TOKENS), "unknown")
        by_class.setdefault(token, []).append(item)
    for items in by_class.values():
        rng.shuffle(items)
        val_count = max(1, round(len(items) * .15))
        val_rows.extend(items[:val_count])
        train_rows.extend(items[val_count:])

    # Add labeled non-plastic recycling-symbol frames from training objects as
    # hard negatives. Keep all held-out object IDs completely out of train/val.
    video_ids = sorted(
        {
            object_id(path.name)
            for path in (video_root / "Positive").glob("*.jpg")
            if object_id(path.name) is not None and object_id(path.name) not in test_ids
        }
    )
    rng.shuffle(video_ids)
    video_val_ids = set(video_ids[: max(1, round(len(video_ids) * .2))])
    video_train_ids = set(video_ids) - video_val_ids
    video_negative_counts = {"train": 0, "val": 0}
    for path in (video_root / "Positive").glob("*.jpg"):
        oid = object_id(path.name)
        if oid not in video_train_ids | video_val_ids or is_ric(path.name):
            continue
        split = "val" if oid in video_val_ids else "train"
        row = (path, None)
        if split == "val":
            val_rows.append(row)  # type: ignore[arg-type]
        else:
            train_rows.append(row)  # type: ignore[arg-type]
        video_negative_counts[split] += 1

    # The dataset's dedicated Negative folder contains frames without an RIC
    # at all. Include only non-test objects so the official held-out IDs stay
    # untouched. These negatives are especially important for avoiding a
    # frame-wide detection on text and other package graphics.
    for path in (video_root / "Negative").glob("*.jpg"):
        oid = object_id(path.name)
        if oid not in video_train_ids | video_val_ids:
            continue
        split = "val" if oid in video_val_ids else "train"
        row = (path, None)
        if split == "val":
            val_rows.append(row)  # type: ignore[arg-type]
        else:
            train_rows.append(row)  # type: ignore[arg-type]
        video_negative_counts[split] += 1

    def write_item(split: str, source_path: Path, box: tuple[int, int, int, int, int, int] | None, index: int) -> None:
        target_name = f"{index:06d}_{source_path.name}"
        image_target = output / split / "images" / target_name
        label_target = output / split / "labels" / f"{image_target.stem}.txt"
        shutil.copy2(source_path, image_target)
        if box is None:
            label_target.write_text("", encoding="utf-8")
            return
        x, y, width, height, image_width, image_height = box
        with Image.open(source_path) as image:
            actual_width, actual_height = image.size
        # CSV coordinates are in their declared image coordinate space. Scale
        # safely if the downloaded file's dimensions differ from metadata.
        x *= actual_width / image_width
        y *= actual_height / image_height
        width *= actual_width / image_width
        height *= actual_height / image_height
        x = max(0.0, min(x, actual_width - 1))
        y = max(0.0, min(y, actual_height - 1))
        width = max(1.0, min(width, actual_width - x))
        height = max(1.0, min(height, actual_height - y))
        xc = (x + width / 2) / actual_width
        yc = (y + height / 2) / actual_height
        wn = width / actual_width
        hn = height / actual_height
        label_target.write_text(f"0 {xc:.8f} {yc:.8f} {wn:.8f} {hn:.8f}\n", encoding="utf-8")

    for index, (path, box) in enumerate(train_rows):
        write_item("train", path, box, index)
    for index, (path, box) in enumerate(val_rows):
        write_item("val", path, box, index)

    # Test on the dataset authors' held-out object IDs, with their provided
    # triangle boxes. Only explicitly annotated RIC boxes become positives.
    test_box_rows: dict[str, tuple[int, int, int, int, int, int]] = {}
    with triangle_csv.open(encoding="utf-8-sig", newline="") as handle:
        for row in csv.reader(handle):
            if len(row) < 8 or row[0].lower() != "triangle":
                continue
            name = row[5]
            if object_id(name) not in test_ids or not is_ric(name):
                continue
            image_path = video_root / "Positive" / name
            if image_path.is_file():
                test_box_rows[name] = tuple(int(value) for value in row[1:5]) + tuple(int(value) for value in row[6:8])
    test_images: dict[str, tuple[Path, tuple[int, int, int, int, int, int] | None]] = {}
    for name, box in test_box_rows.items():
        test_images[name] = (video_root / "Positive" / name, box)
    # Definite negatives from held-out objects, including non-RIC recycling
    # symbols (Positive folder) and background frames (Negative folder).
    for folder in ("Negative", "Positive"):
        for path in (video_root / folder).glob("*.jpg"):
            if object_id(path.name) not in test_ids:
                continue
            if folder == "Negative" or not is_ric(path.name):
                test_images[path.name] = (path, None)
    if not test_box_rows:
        raise SystemExit("No held-out annotated test objects matched the source test split.")

    # Remove exact duplicates within the test manifest before materialization.
    seen: set[str] = set()
    test_count = 0
    test_positive = 0
    test_negative = 0
    for name, (path, box) in sorted(test_images.items()):
        digest = image_hash(path)
        if digest in seen:
            continue
        seen.add(digest)
        write_item("test", path, box, test_count)
        test_count += 1
        if box is None:
            test_negative += 1
        else:
            test_positive += 1

    data_yaml = output / "data.yaml"
    data_yaml.write_text(
        f"path: {output.as_posix()}\ntrain: train/images\nval: val/images\ntest: test/images\nnc: 1\nnames: [ric_logo]\n",
        encoding="utf-8",
    )
    print(f"train: {len(train_rows)} annotated images")
    print(f"val: {len(val_rows)} annotated images")
    print(f"hard-negative non-plastic symbols: {video_negative_counts}")
    print(f"test: {test_positive} annotated RIC, {test_negative} held-out negatives")
    print(f"data: {data_yaml}")


if __name__ == "__main__":
    main()
