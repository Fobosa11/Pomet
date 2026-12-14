"""«Открыточные» кропы фонов под пропорции панели хаба.

Панель двора широкая и невысокая (~1016x400, отношение 2.54), а фоны нарисованы
9:8. При обычном STRETCH_KEEP_ASPECT_COVERED в кадр попадает случайная полоса —
то небо с деревьями, то стена травы. Поэтому полосу выбираем заранее: берём окно
нужной высоты с максимумом вертикальной детализации (дом, вольеры, забор), а не
плоское небо.
"""
import glob
import os

import numpy as np
from PIL import Image

OUT = os.path.join('assets', 'art', 'env')
TARGET_W = 1620
ASPECT = 1016.0 / 400.0  # пропорции панели в хабе


def best_band(gray, height):
    """Начало окна высотой height с максимумом вертикальной детализации."""
    energy = np.abs(np.diff(gray, axis=0)).sum(axis=1)
    h = gray.shape[0]
    if height >= h:
        return 0
    # скользящее окно
    prefix = np.concatenate([[0.0], np.cumsum(energy)])
    best, best_start = -1.0, 0
    for start in range(0, h - height):
        score = prefix[start + height] - prefix[start]
        if score > best:
            best, best_start = score, start
    return best_start


for path in sorted(glob.glob(os.path.join(OUT, 'bg_yard_*.png'))):
    if path.endswith('_card.png'):
        continue
    im = Image.open(path).convert('RGB')
    band_h = int(round(im.width / ASPECT))
    if band_h > im.height:
        band_h = im.height
    gray = np.asarray(im.convert('L')).astype(np.float32)
    start = best_band(gray, band_h)
    card = im.crop((0, start, im.width, start + band_h))
    card = card.resize((TARGET_W, int(round(TARGET_W / ASPECT))), Image.LANCZOS)
    name = os.path.basename(path)[:-4] + '_card.png'
    card.save(os.path.join(OUT, name), optimize=True)
    pct = 100.0 * start / im.height
    print('%-30s окно y %4d-%4d (%2.0f%%..%2.0f%% высоты) -> %dx%d' % (
        name, start, start + band_h, pct,
        100.0 * (start + band_h) / im.height, card.width, card.height))
