"""Нарезка листов лиц собак (взрослые и щенки): сетка 4x4.

Окрас задаётся столбцом, эмоция — строкой. Порядок ячеек проверяется по
среднему цвету шерсти: если столбцы перепутаны, скрипт падает, а не
подписывает чёрную собаку кремовой.

Запуск: python tools/cut_faces.py
"""
import os

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

DOWNLOAD = r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new'
OUT = os.path.join('assets', 'art', 'dogs', 'faces')

# (файл, префикс имени, ожидаемые средние яркости столбцов)
SHEETS = [
    ('975ca34eda35ba6cd3c0e3d4f371651e.png', 'face', None),
    ('2f9f14defcb9255371dfd11a55648a49.png', 'face_puppy', None),
]
COATS = ['sable', 'tan', 'black', 'cream']
EMOTIONS = ['calm', 'happy', 'anxious', 'sick']

os.makedirs(OUT, exist_ok=True)


def cut_sheet(filename: str, prefix: str) -> list:
    path = os.path.join(DOWNLOAD, filename)
    im = Image.open(path).convert('RGB')
    a = np.asarray(im).astype(np.int16)
    flat = a.reshape(-1, 3)
    q = (flat // 8 * 8)
    vals, counts = np.unique(q, axis=0, return_counts=True)
    bg = vals[counts.argmax()]
    mask = np.abs(a - bg).sum(axis=2) > 40
    lab, n = ndimage.label(mask)
    objs = ndimage.find_objects(lab)

    heads = []
    for i, sl in enumerate(objs):
        if sl is None:
            continue
        ys, xs = sl
        if int((lab[sl] == i + 1).sum()) < 20000:
            continue
        heads.append((xs.start, ys.start, xs.stop - xs.start, ys.stop - ys.start, i + 1))
    if len(heads) != 16:
        raise SystemExit('%s: ожидалось 16 голов, найдено %d' % (filename, len(heads)))
    heads.sort(key=lambda t: (round(t[1] / (im.height / 4.0)), t[0]))

    # Проверка раскладки: в каждом столбце окрас должен быть однородным,
    # а столбцы — различаться по яркости (зонарный/чепрачный/чёрный/кремовый).
    luma_by_col = {}
    for idx, (x, y, w, h, lbl) in enumerate(heads):
        own = lab[y:y + h, x:x + w] == lbl
        px = a[y:y + h, x:x + w][own]
        col = idx % 4
        luma_by_col.setdefault(col, []).append(float(px.mean()))
    means = [np.mean(luma_by_col[c]) for c in range(4)]
    if not (means[2] < means[1] < means[0] < means[3]):
        raise SystemExit('%s: столбцы не в порядке окрасок: %s'
                         % (filename, [round(m) for m in means]))

    saved = []
    for idx, (x, y, w, h, lbl) in enumerate(heads):
        row, col = divmod(idx, 4)
        own = (lab[y:y + h, x:x + w] == lbl)
        alpha = Image.fromarray((own * 255).astype(np.uint8))
        alpha = alpha.filter(ImageFilter.GaussianBlur(0.6))
        crop = im.crop((x, y, x + w, y + h)).convert('RGBA')
        crop.putalpha(alpha)
        bbox = crop.getbbox()
        if bbox:
            crop = crop.crop(bbox)
        side = max(crop.size)
        pad = int(side * 0.06)
        square = Image.new('RGBA', (side + pad * 2, side + pad * 2), (0, 0, 0, 0))
        square.paste(crop, ((square.width - crop.width) // 2,
                            (square.height - crop.height) // 2), crop)
        square = square.resize((512, 512), Image.LANCZOS)
        name = '%s_%s_%s.png' % (prefix, COATS[col], EMOTIONS[row])
        square.save(os.path.join(OUT, name))
        saved.append(name)
    return saved


total = 0
for filename, prefix, _ in SHEETS:
    names = cut_sheet(filename, prefix)
    total += len(names)
    print('%s -> %d лиц (%s ... %s)' % (prefix, len(names), names[0], names[-1]))
print('всего лиц:', total)
