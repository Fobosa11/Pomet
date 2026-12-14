"""Нарезка листа лиц 4x4 (окрас по столбцам, эмоция по строкам)."""
import os

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

SRC = (r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new'
       r'\975ca34eda35ba6cd3c0e3d4f371651e.png')
OUT = os.path.join('assets', 'art', 'dogs', 'faces')
COATS = ['sable', 'tan', 'black', 'cream']
EMOTIONS = ['calm', 'happy', 'anxious', 'sick']

os.makedirs(OUT, exist_ok=True)
im = Image.open(SRC).convert('RGB')
a = np.asarray(im).astype(np.int16)
bg = np.array([248, 248, 248])
mask = np.abs(a - bg).sum(axis=2) > 40
lab, n = ndimage.label(mask)
objs = ndimage.find_objects(lab)

heads = []
for i, sl in enumerate(objs):
    if sl is None:
        continue
    ys, xs = sl
    area = int((lab[sl] == i + 1).sum())
    if area < 20000:
        continue
    heads.append((xs.start, ys.start, xs.stop - xs.start, ys.stop - ys.start, i + 1))
# Порядок: сверху вниз, слева направо.
heads.sort(key=lambda t: (t[1] // 400, t[0]))
if len(heads) != 16:
    raise SystemExit('ожидалось 16 голов, найдено %d' % len(heads))

for idx, (x, y, w, h, lbl) in enumerate(heads):
    row, col = divmod(idx, 4)
    coat, emotion = COATS[col], EMOTIONS[row]
    own = (lab[y:y + h, x:x + w] == lbl)
    alpha = Image.fromarray((own * 255).astype(np.uint8))
    alpha = alpha.filter(ImageFilter.GaussianBlur(0.6))
    crop = im.crop((x, y, x + w, y + h)).convert('RGBA')
    crop.putalpha(alpha)
    bbox = crop.getbbox()
    if bbox:
        crop = crop.crop(bbox)
    # Квадрат с полями: лица должны стоять ровно в списках.
    side = max(crop.size)
    pad = int(side * 0.06)
    square = Image.new('RGBA', (side + pad * 2, side + pad * 2), (0, 0, 0, 0))
    square.paste(crop, ((square.width - crop.width) // 2,
                        (square.height - crop.height) // 2), crop)
    square = square.resize((512, 512), Image.LANCZOS)
    name = 'face_%s_%s.png' % (coat, emotion)
    square.save(os.path.join(OUT, name))
    print('%-26s %dx%d -> %s' % (name, w, h, square.size))
print('heads:', len(heads))
