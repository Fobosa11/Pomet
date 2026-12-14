"""Передний план двора (вариант A): 4 полосы из листа бордюров.

Сезон определяется по цвету, а не по позиции: зима — снег (высокая яркость,
низкая насыщенность), осень — оранжевый, весна/лето — зелёный (весна с розовым).
Скрипт проверяет, что порядок совпал с промтом, и падает, если нет, — иначе
трава легла бы на зимний двор.
"""
import colorsys
import os

import numpy as np
from PIL import Image, ImageFilter

BORDERS = (r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new\VFX'
           r'\Четыре сезонных природных бордюра.png')
OUT = os.path.join('assets', 'art', 'env')
TARGET_W = 1620
PROMPT_ORDER = ['summer', 'autumn', 'winter', 'spring']

os.makedirs(OUT, exist_ok=True)


def runs(profile, min_gap=6, min_len=10):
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


def guess_season(strip, mask):
    px = strip[mask] / 255.0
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


im = Image.open(BORDERS).convert('RGB')
a = np.asarray(im).astype(np.float32)
white = a.min(axis=2) > 244
bands = runs((~white).sum(axis=1))
if len(bands) != 4:
    raise SystemExit('ожидалось 4 полосы, найдено %d' % len(bands))

found = []
for i, (y0, y1) in enumerate(bands):
    season = guess_season(a[y0:y1], ~white[y0:y1])
    found.append(season)
    print('полоса %d -> %-7s (по промту %s)' % (i + 1, season, PROMPT_ORDER[i]))
    if season != PROMPT_ORDER[i]:
        print('   ВНИМАНИЕ: не совпало с порядком промта')

if sorted(found) != sorted(PROMPT_ORDER):
    raise SystemExit('сезоны определены неоднозначно: %s' % found)

if found != PROMPT_ORDER:
    raise SystemExit('порядок сезонов не совпал, нужно проверить вручную: %s' % found)

for i, (y0, y1) in enumerate(bands):
    season = found[i]
    strip = a[y0:y1]
    not_white = strip.min(axis=2) < 244

    # Режем не по белизне, а по силуэту: для каждого столбца находим верхнюю
    # точку полосы и заливаем всё ниже. Иначе белый снег (и блики на траве)
    # совпадает с фоном и превращается в дыры.
    height, width = not_white.shape
    col_top = np.full(width, -1, dtype=np.int32)
    for c in range(width):
        nz = np.nonzero(not_white[:, c])[0]
        if nz.size:
            col_top[c] = int(nz[0])
    valid = col_top >= 0
    if not valid.any():
        print('   полоса %d пуста, пропущена' % (i + 1))
        continue
    first = int(col_top[valid].min())
    # Столбцы без содержимого наследуют соседнюю высоту, чтобы не рвать полосу.
    for c in range(width):
        if col_top[c] < 0:
            col_top[c] = first

    alpha = np.zeros((height, width), dtype=np.float32)
    rows = np.arange(height)[:, None]
    alpha[rows >= col_top[None, :]] = 1.0
    alpha_img = Image.fromarray((alpha * 255).astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(1.2))
    rgb = Image.fromarray(strip.astype(np.uint8), 'RGB').convert('RGBA')
    rgb.putalpha(alpha_img)

    # Обрезаем пустое сверху, низ оставляем прижатым к краю.
    top_cut = max(0, first - 6)
    rgb = rgb.crop((0, top_cut, width, height))
    scale = TARGET_W / float(rgb.width)
    new_h = max(1, int(round(rgb.height * scale)))
    rgb = rgb.resize((TARGET_W, new_h), Image.LANCZOS)
    name = 'front_%s.png' % season
    rgb.save(os.path.join(OUT, name), optimize=True)
    print('%-18s %dx%d -> %dx%d' % (name, width, height - top_cut, TARGET_W, new_h))
