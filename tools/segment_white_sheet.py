# -*- coding: utf-8 -*-
"""Нарезка белых листов заказчика на PNG с альфой.

Лист должен быть на белом фоне. Скрипт находит связные «не-белые» компоненты,
для каждого берёт СВОЮ маску (поэтому соседняя фигура, попавшая в bbox,
остаётся прозрачной), обрезает по альфе и кладёт рядом контактный лист
с номерами — по нему удобно составлять карту имён.

Пример:
    python tools/segment_white_sheet.py sheet.png out_dir sheet_name --min-area 6000
"""
import argparse
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage


def segment(src: str, out_dir: str, name: str, min_area: int = 4000,
            white_threshold: int = 14, feather: float = 0.7, pad: int = 3) -> list:
    os.makedirs(out_dir, exist_ok=True)
    img = Image.open(src).convert("RGB")
    arr = np.asarray(img).astype(np.int16)
    dist = 255 - arr.min(axis=2)
    mask = dist > white_threshold
    labels, count = ndimage.label(mask)

    found = []
    for idx in range(1, count + 1):
        ys, xs = np.where(labels == idx)
        if ys.size < min_area:
            continue
        found.append((int(xs.min()), int(ys.min()), int(xs.max()) + 1,
                      int(ys.max()) + 1, idx))
    found.sort(key=lambda b: (b[1] // 60, b[0]))

    items = []
    for i, (x0, y0, x1, y1, idx) in enumerate(found):
        x0p, y0p = max(0, x0 - pad), max(0, y0 - pad)
        x1p, y1p = min(img.width, x1 + pad), min(img.height, y1 + pad)
        own = (labels[y0p:y1p, x0p:x1p] == idx)
        alpha = Image.fromarray((own * 255).astype(np.uint8))
        if feather:
            alpha = alpha.filter(ImageFilter.GaussianBlur(feather))
        rgba = img.crop((x0p, y0p, x1p, y1p)).convert("RGBA")
        rgba.putalpha(alpha)
        bbox = rgba.getbbox()
        if bbox:
            rgba = rgba.crop(bbox)
        rel = "%s_%03d.png" % (name, i + 1)
        rgba.save(os.path.join(out_dir, rel))
        items.append({"file": rel, "w": rgba.width, "h": rgba.height})

    with open(os.path.join(out_dir, name + "_index.json"), "w", encoding="utf-8") as f:
        json.dump(items, f, ensure_ascii=False, indent=1)

    cols = 8
    cw, ch = 190, 210
    rows = (len(items) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cw, rows * ch), (120, 150, 130))
    draw = ImageDraw.Draw(sheet)
    for i, item in enumerate(items):
        im = Image.open(os.path.join(out_dir, item["file"]))
        im.thumbnail((cw - 16, ch - 44), Image.LANCZOS)
        draw.text(((i % cols) * cw + 8, (i // cols) * ch + 6), str(i + 1),
                  fill=(20, 20, 20))
        sheet.paste(im, ((i % cols) * cw + 8, (i // cols) * ch + 28), im)
    sheet.save(os.path.join(out_dir, name + "_contact.png"))
    print(name, len(items), "components ->", out_dir)
    return items


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("src")
    parser.add_argument("out_dir")
    parser.add_argument("name")
    parser.add_argument("--min-area", type=int, default=4000)
    parser.add_argument("--white-threshold", type=int, default=14)
    args = parser.parse_args()
    segment(args.src, args.out_dir, args.name, args.min_area,
            args.white_threshold)


if __name__ == "__main__":
    main()
