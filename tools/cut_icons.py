"""Нарезка листа иконок интерфейса.

Лист пришёл сеткой 6 строк x 4 столбца (модель разложила список построчно,
а не 4x6). Сетка жёсткая, поэтому режем по ячейкам, а не по компонентам:
у иконок есть отдельные детали (блик, точка), которые иначе стали бы
самостоятельными файлами.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

SRC = (r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new'
       r'\8943fca4c9a469c8a836ccf761f49eed.png')
OUT = os.path.join('assets', 'art', 'icons')

ROWS, COLS = 6, 4
NAMES = [
    # строка 1
    'coin', 'banknote', 'basket', 'price_tag',
    # строка 2
    'bowl', 'water', 'bone', 'meat',
    # строка 3
    'stethoscope', 'pill', 'syringe', 'bandage',
    # строка 4
    'medal', 'rosette', 'ribbon', 'calendar',
    # строка 5
    'lock', 'key', 'envelope', 'letter',
    # строка 6
    'paw', 'collar', 'leash', 'home',
]

im = Image.open(SRC).convert('RGB')
a = np.asarray(im).astype(np.int16)
flat = a.reshape(-1, 3)
q = (flat // 8 * 8)
vals, counts = np.unique(q, axis=0, return_counts=True)
bg = vals[counts.argmax()]

force = '--force' in sys.argv

cw = im.width / float(COLS)
ch = im.height / float(ROWS)
made = 0
skipped = []
for row in range(ROWS):
    for col in range(COLS):
        name = 'ui_ic_%s.png' % NAMES[row * COLS + col]
        target = os.path.join(OUT, name)
        # Не перезаписываем уже работающие иконки без явного --force.
        if os.path.exists(target) and not force:
            skipped.append(name)
            continue
        x0, y0 = int(col * cw), int(row * ch)
        x1, y1 = int((col + 1) * cw), int((row + 1) * ch)
        cell = a[y0:y1, x0:x1]
        mask = np.abs(cell - bg).sum(axis=2) > 40
        lab, n = ndimage.label(mask)
        if n == 0:
            print('ПУСТО r%d c%d' % (row, col))
            continue
        # Оставляем всё непрозрачное: у иконки детали должны остаться.
        alpha = Image.fromarray((mask * 255).astype(np.uint8)).filter(
            ImageFilter.GaussianBlur(0.5))
        crop = im.crop((x0, y0, x1, y1)).convert('RGBA')
        crop.putalpha(alpha)
        bbox = crop.getbbox()
        if bbox:
            crop = crop.crop(bbox)
        side = max(crop.size)
        pad = int(side * 0.10)
        square = Image.new('RGBA', (side + pad * 2, side + pad * 2), (0, 0, 0, 0))
        square.paste(crop, ((square.width - crop.width) // 2,
                            (square.height - crop.height) // 2), crop)
        # 112 px — двойной размер 56 px под экраны высокой плотности.
        square = square.resize((112, 112), Image.LANCZOS)
        square.save(target)
        made += 1
        print('%-18s r%d c%d  %dx%d -> 112x112' % (name, row, col, x1 - x0, y1 - y0))
print('иконок сохранено:', made)
if skipped:
    print('пропущено (уже есть, нужен --force):', ', '.join(skipped))
