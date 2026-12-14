"""Нарезка нового комплекта иконок (2 листа, фон уже удалён).

Режем по фактическим центрам иконок в каждой строке: лист 1 в последней строке
содержит 7 иконок на 8 слотов, поэтому жёсткая сетка разрезала бы их мимо.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

BASE = r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new\ui'
OUT = os.path.join('assets', 'art', 'icons')
SIZE = 112

NAMES = {
    '1.png': [
        ['coin', 'banknote', 'reputation', 'bond', 'energy', 'health', 'food', 'water'],
        ['clean', 'sleep', 'mood', 'day', 'week', 'hourglass', 'fast_forward', 'sun'],
        ['cloudy', 'rain', 'snow', 'fog', 'storm', 'spring', 'summer', 'autumn'],
        ['back', 'home', 'search', 'filter', 'sort', 'plus', 'close'],
    ],
    '2.png': [
        ['male', 'female', 'puppy', 'teen', 'adult', 'senior', 'dna', 'pedigree'],
        ['shield', 'medal', 'cup', 'paw', 'bone', 'stethoscope', 'pill', 'syringe'],
        ['save', 'load', 'sound', 'music', 'vibration', 'language', 'accessibility', 'info'],
        ['gear', 'letter', 'envelope', 'gift', 'leash', 'collar', 'bowl', 'scales'],
    ],
}

os.makedirs(OUT, exist_ok=True)


def runs(mask, min_gap=6, min_len=15):
    on = mask > 0
    spans, st = [], None
    for i, v in enumerate(on):
        if v and st is None:
            st = i
        elif not v and st is not None:
            spans.append((st, i))
            st = None
    if st is not None:
        spans.append((st, len(on)))
    merged = []
    for s, e in spans:
        if merged and s - merged[-1][1] < min_gap:
            merged[-1] = (merged[-1][0], e)
        else:
            merged.append((s, e))
    return [b for b in merged if b[1] - b[0] >= min_len]


def icon_boxes(solid):
    """Центры иконок по строкам."""
    rows = runs(solid.sum(axis=1))
    out = []
    for (y0, y1) in rows:
        band = solid[y0:y1]
        lab, n = ndimage.label(band)
        parts = []
        for i in range(1, n + 1):
            ys, xs = np.where(lab == i)
            if ys.size < 40:
                continue
            parts.append([xs.min(), xs.max()])
        parts.sort()
        merged = []
        for p in parts:
            if merged and p[0] - merged[-1][1] < 14:
                merged[-1][1] = max(merged[-1][1], p[1])
            else:
                merged.append(list(p))
        out.append((y0, y1, [(m[0] + m[1]) // 2 for m in merged]))
    return out


made = 0
for filename, rows in NAMES.items():
    path = os.path.join(BASE, filename)
    im = Image.open(path).convert('RGBA')
    arr = np.asarray(im)
    solid = arr[:, :, 3] > 24
    boxes = icon_boxes(solid)
    if len(boxes) != len(rows):
        raise SystemExit('%s: строк %d, а имён %d' % (filename, len(boxes), len(rows)))
    print('=== %s ===' % filename)
    for ri, (y0, y1, centers) in enumerate(boxes):
        if len(centers) != len(rows[ri]):
            raise SystemExit('%s строка %d: иконок %d, имён %d' % (
                filename, ri, len(centers), len(rows[ri])))
        # границы ячеек — середины между центрами
        bounds = [0]
        for i in range(len(centers) - 1):
            bounds.append((centers[i] + centers[i + 1]) // 2)
        bounds.append(im.width)
        for ci, name in enumerate(rows[ri]):
            x0, x1 = bounds[ci], bounds[ci + 1]
            cell = im.crop((x0, y0, x1, y1))
            bbox = cell.getbbox()
            if bbox:
                cell = cell.crop(bbox)
            cov = 100.0 * (np.asarray(cell)[:, :, 3] > 24).mean()
            side = max(cell.size)
            pad = int(side * 0.12)
            square = Image.new('RGBA', (side + pad * 2, side + pad * 2), (0, 0, 0, 0))
            square.paste(cell, ((square.width - cell.width) // 2,
                                (square.height - cell.height) // 2), cell)
            square = square.resize((SIZE, SIZE), Image.LANCZOS)
            square.save(os.path.join(OUT, 'ui_ic_%s.png' % name), optimize=True)
            made += 1
            flag = '' if cov > 1.5 else '  <-- ПУСТО?'
            print('   r%d c%d %-16s заполненность %4.1f%%%s' % (ri, ci, name, cov, flag))

print('иконок сохранено:', made)
