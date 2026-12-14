"""Нарезка листа предметов магазина (сетка 4x3).

Компоненты не всегда совпадают с ячейками: мелкая деталь предмета (кисточка,
крышка) может лежать отдельным компонентом. Поэтому части, попавшие в одну
ячейку сетки, склеиваются, а не считаются разными предметами.
"""
import os

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

SRC = (r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new'
       r'\230854c64ddf20ad145723f54f9a0fff.png')
OUT = os.path.join('assets', 'art', 'props')

COLS, ROWS = 4, 3
# Порядок как в промте: строка за строкой.
NAMES = [
    'item_collar', 'item_harness', 'item_long_leash', 'item_crate',
    'item_show_leash', 'item_treats', 'item_shampoo', 'item_vitamins',
    'item_grooming', 'item_xray', 'item_puppy_kit', 'item_kennel_panel',
]

os.makedirs(OUT, exist_ok=True)

im = Image.open(SRC).convert('RGB')
a = np.asarray(im).astype(np.int16)
flat = a.reshape(-1, 3)
q = (flat // 8 * 8)
vals, counts = np.unique(q, axis=0, return_counts=True)
bg = vals[counts.argmax()]
mask = np.abs(a - bg).sum(axis=2) > 40
lab, n = ndimage.label(mask)
objs = ndimage.find_objects(lab)

cw, ch = im.width / COLS, im.height / ROWS
cells = {}
for i, sl in enumerate(objs):
    if sl is None:
        continue
    ys, xs = sl
    area = int((lab[sl] == i + 1).sum())
    if area < 3000:
        continue
    cx = (xs.start + xs.stop) / 2.0
    cy = (ys.start + ys.stop) / 2.0
    col = min(COLS - 1, int(cx // cw))
    row = min(ROWS - 1, int(cy // ch))
    cells.setdefault((row, col), []).append((i + 1, xs.start, ys.start, xs.stop, ys.stop))

print('заполнено ячеек: %d из %d' % (len(cells), COLS * ROWS))
missing = [(r, c) for r in range(ROWS) for c in range(COLS) if (r, c) not in cells]
if missing:
    raise SystemExit('пустые ячейки: %s' % missing)

for row in range(ROWS):
    for col in range(COLS):
        parts = cells[(row, col)]
        x0 = min(p[1] for p in parts)
        y0 = min(p[2] for p in parts)
        x1 = max(p[3] for p in parts)
        y1 = max(p[4] for p in parts)
        own = np.isin(lab[y0:y1, x0:x1], [p[0] for p in parts])
        alpha = Image.fromarray((own * 255).astype(np.uint8)).filter(
            ImageFilter.GaussianBlur(0.6))
        crop = im.crop((x0, y0, x1, y1)).convert('RGBA')
        crop.putalpha(alpha)
        bbox = crop.getbbox()
        if bbox:
            crop = crop.crop(bbox)
        side = max(crop.size)
        pad = int(side * 0.08)
        square = Image.new('RGBA', (side + pad * 2, side + pad * 2), (0, 0, 0, 0))
        square.paste(crop, ((square.width - crop.width) // 2,
                            (square.height - crop.height) // 2), crop)
        square = square.resize((256, 256), Image.LANCZOS)
        name = NAMES[row * COLS + col] + '.png'
        square.save(os.path.join(OUT, name))
        print('%-24s %d частей  %dx%d -> 256x256'
              % (name, len(parts), x1 - x0, y1 - y0))
