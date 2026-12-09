# -*- coding: utf-8 -*-
"""Собирает docs/asset-manifest.csv по фактическим файлам assets/art.

Запуск: python tools/generate_manifest.py
"""
import csv
import io
import os

from PIL import Image

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(PROJ, "assets", "art")

WATERCOLOR = "ui_kennel_kit_watercolor_sheet.png"
ICONS = "ui_icons_sheet_ru.jpg"
GEMINI = "gemini-white-sheet (user, 2026-12-09)"
DOGS = "dog-white-sheet-34ffe073 (user, 2026-12-09)"
PROCEDURAL = "procedural (tools/generate_ui.py)"

# Пропсы и окружение, нарезанные из белых листов пользователя.
FROM_GEMINI = {
    "props/aviary", "props/bowl_metal", "props/bowl_food", "props/bowl_wood",
    "props/bowl_water", "props/ball_tooth", "props/rope_toy", "props/bone",
    "props/bone_chew", "props/ring_toy", "props/tire", "props/hurdle",
    "props/ramp", "props/cones", "props/stove", "props/cabinet",
    "props/truck", "props/well", "props/tree_spring", "props/tree_summer",
    "props/tree_autumn", "props/tree_winter", "props/dog_bed", "props/cup_gold",
    "props/cup_silver", "props/rosette", "props/fence", "props/gate",
    "props/bicycle", "props/scales", "props/table", "props/armchair",
    "props/photo_frame", "props/photo_frame_small", "props/bush_1",
    "props/bush_2", "props/bush_3", "props/flowerbed", "props/firewood",
    "props/first_aid", "props/rug", "props/medal_rosette",
    "props/kennel_1", "props/kennel_2", "props/kennel_3",
}

PROCEDURAL_FILES = {
    "ui/btn_wood", "ui/paper_bg", "ui/vignette", "ui/slider_grabber",
}


def source_of(category: str, stem: str) -> str:
    if category == "dogs":
        return DOGS
    if category == "people":
        return GEMINI
    if category == "icons":
        return ICONS
    if stem in PROCEDURAL_FILES:
        return PROCEDURAL
    if stem == "env/bg_farm":
        return WATERCOLOR
    if category == "env":
        return GEMINI
    if stem in FROM_GEMINI:
        return GEMINI
    return WATERCOLOR


def main() -> None:
    rows = []
    for root, _dirs, files in os.walk(ART):
        for fn in sorted(files):
            if not fn.endswith(".png"):
                continue
            path = os.path.join(root, fn)
            rel = os.path.relpath(path, ART).replace(os.sep, "/")
            stem = rel[:-4]
            category = rel.split("/")[0]
            with Image.open(path) as im:
                w, h = im.size
            rows.append([rel, category, source_of(category, stem), w, h,
                         os.path.getsize(path)])
    rows.sort(key=lambda r: r[0])

    out = os.path.join(PROJ, "docs", "asset-manifest.csv")
    with io.open(out, "w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["file", "category", "source", "width", "height", "bytes"])
        writer.writerows(rows)
    print("assets:", len(rows))


if __name__ == "__main__":
    main()
