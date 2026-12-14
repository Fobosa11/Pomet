"""VFX: нарезка листов на кадры. Фон чёрный, объекты светлые.

Лист: 6 равных столбцов, 4 строки-полосы (в листах есть поля сверху/снизу,
поэтому строки ищутся по вертикальной проекции, а не делением на 4).
Кадр = ячейка, альфа строится по удалённости от чёрного, чтобы тёмные
эффекты (мухи) не исчезли.
"""
import glob
import os

import numpy as np
from PIL import Image

BASE = r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new\VFX'
OUT = os.path.join('assets', 'art', 'vfx')
COLS = 6

SHEETS = {
    'Лист1.jpeg': ['dust', 'hearts', 'sparks', 'confetti'],
    'Лист2.jpeg': ['mud', 'water', 'fur', 'snow'],
    'Лист3.jpeg': ['flies', 'sleep', 'exclamation', 'question'],
}

os.makedirs(OUT, exist_ok=True)


def bands(profile, min_gap=8, min_len=20):
    on = profile > 0
    spans, start = [], None
    for i, v in enumerate(on):
        if v and start is None:
            start = i
        elif not v and start is not None:
            spans.append((start, i))
            start = None
    if start is not None:
        spans.append((start, len(on)))
    merged = []
    for s, e in spans:
        if merged and s - merged[-1][1] < min_gap:
            merged[-1] = (merged[-1][0], e)
        else:
            merged.append((s, e))
    return [b for b in merged if b[1] - b[0] >= min_len]


made = 0
for filename, effects in SHEETS.items():
    path = os.path.join(BASE, filename)
    im = Image.open(path).convert('RGB')
    a = np.asarray(im).astype(np.float32)
    mask = a.max(axis=2) > 30
    rows = bands(mask.sum(axis=1))
    if len(rows) != 4:
        raise SystemExit('%s: ожидалось 4 строки, найдено %d' % (filename, len(rows)))
    col_w = im.width / float(COLS)
    for r, (y0, y1) in enumerate(rows):
        effect = effects[r]
        for c in range(COLS):
            x0 = int(round(c * col_w))
            x1 = int(round((c + 1) * col_w))
            sub = a[y0:y1, x0:x1]
            alpha = np.clip((sub.max(axis=2) - 24.0) / 72.0, 0.0, 1.0)
            if alpha.max() < 0.2:
                print('   ПУСТО %s кадр %d' % (effect, c + 1))
                continue
            rgb = sub.astype(np.uint8)
            rgba = np.dstack([rgb, (alpha * 255).astype(np.uint8)])
            frame = Image.fromarray(rgba, 'RGBA')
            bbox = frame.getbbox()
            if bbox:
                frame = frame.crop(bbox)
            side = max(frame.size)
            pad = int(side * 0.10)
            square = Image.new('RGBA', (side + pad * 2, side + pad * 2), (0, 0, 0, 0))
            square.paste(frame, ((square.width - frame.width) // 2,
                                 (square.height - frame.height) // 2), frame)
            square = square.resize((256, 256), Image.LANCZOS)
            name = 'vfx_%s_%02d.png' % (effect, c + 1)
            square.save(os.path.join(OUT, name))
            made += 1
        print('%-14s 6 кадров' % effect)

print('кадров сохранено:', made)
