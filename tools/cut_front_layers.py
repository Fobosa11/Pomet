"""Передний план двора (вариант A) из листа с УЖЕ удалённым фоном.

Photoroom-версия даёт настоящую альфу, поэтому не нужно ни вырезать по белизне
(зимний снег пропадал), ни заливать силуэт вручную. Сезон по-прежнему
определяется по цвету: если порядок не совпал с промтом — падаем.
"""
import colorsys
import os

import numpy as np
from PIL import Image

BORDERS = (r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new\VFX'
           r'\Четыре сезонных природных бордюра-Photoroom.png')
OUT = os.path.join('assets', 'art', 'env')
TARGET_W = 1620
PROMPT_ORDER = ['summer', 'autumn', 'winter', 'spring']

os.makedirs(OUT, exist_ok=True)


def bands(mask, min_gap=6, min_len=10):
    profile = mask.sum(axis=1)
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


def guess_season(rgb, alpha):
    px = rgb[alpha] / 255.0
    if px.size == 0:
        return '?'
    sat = np.where(px.max(axis=1) > 0,
                   (px.max(axis=1) - px.min(axis=1)) / np.maximum(px.max(axis=1), 1e-6), 0)
    val = px.max(axis=1)
    hues = []
    for r, g, b in px[::5]:
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        if s > 0.12 and v > 0.15:
            hues.append(h * 360.0)
    hues = np.array(hues) if hues else np.array([0.0])
    orange = ((hues >= 0) & (hues < 45)).mean()
    green = ((hues >= 70) & (hues < 165)).mean()
    pink = ((hues >= 260) & (hues < 345)).mean()
    if val.mean() > 0.85 and sat.mean() < 0.2:
        return 'winter'
    if orange > 0.6:
        return 'autumn'
    if green > 0.2 and pink > 0.02:
        return 'spring'
    return 'summer'


im = Image.open(BORDERS).convert('RGBA')
arr = np.asarray(im)
rgb = arr[:, :, :3].astype(np.float32)
alpha_full = arr[:, :, 3]
solid = alpha_full > 24
spans = bands(solid)
if len(spans) != 4:
    raise SystemExit('ожидалось 4 полосы, найдено %d' % len(spans))

found = []
for i, (y0, y1) in enumerate(spans):
    season = guess_season(rgb[y0:y1], solid[y0:y1])
    found.append(season)
    mark = '' if season == PROMPT_ORDER[i] else '  <-- не совпало с промтом'
    print('полоса %d -> %-7s (промт: %-6s)%s' % (i + 1, season, PROMPT_ORDER[i], mark))

if sorted(found) != sorted(PROMPT_ORDER) or found != PROMPT_ORDER:
    raise SystemExit('сезоны не совпали с промтом, проверьте вручную: %s' % found)

for i, (y0, y1) in enumerate(spans):
    season = found[i]
    strip = Image.fromarray(arr[y0:y1], 'RGBA')
    bbox = strip.getbbox()
    if bbox:
        strip = strip.crop(bbox)
    scale = TARGET_W / float(strip.width)
    new_h = max(1, int(round(strip.height * scale)))
    strip = strip.resize((TARGET_W, new_h), Image.LANCZOS)
    name = 'front_%s.png' % season
    strip.save(os.path.join(OUT, name), optimize=True)
    print('%-18s -> %dx%d' % (name, TARGET_W, new_h))
