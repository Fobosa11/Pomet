"""Фоны двора: кроп до 9:8 и масштаб до 1620x1440.

Почему не 2160x1920 из арт-листа: шесть из восьми исходников пришли по
1024x1024. Сохранение в 2160 добавляет 4.4x пикселей без единой новой
детали — это только вес (49 МБ против 28 МБ) и VRAM. 1620x1440 при
отрисовке на 1080x1920 даёт запас 1.5x на параллакс и остаётся резче,
потому что апскейл меньше. Если появятся исходники 2160+, вернуть
TARGET_W = 2160 одной строкой.
"""
import glob
import os

from PIL import Image, ImageFilter

SRC_DIRS = [r'C:\Users\user\Downloads\Pomet_Godot_UI_Template\new\front']
OUT = os.path.join('assets', 'art', 'env')
TARGET_W, TARGET_H = 1620, 1440

os.makedirs(OUT, exist_ok=True)

for src_dir in SRC_DIRS:
    for path in sorted(glob.glob(os.path.join(src_dir, '*'))):
        base = os.path.splitext(os.path.basename(path))[0]
        if not base.startswith('bg_yard_'):
            continue
        im = Image.open(path).convert('RGB')
        # Кроп по центру до соотношения 9:8.
        want_h = int(round(im.width * TARGET_H / float(TARGET_W)))
        if im.height > want_h:
            top = (im.height - want_h) // 2
            im = im.crop((0, top, im.width, top + want_h))
        elif im.height < want_h:
            want_w = int(round(im.height * TARGET_W / float(TARGET_H)))
            left = (im.width - want_w) // 2
            im = im.crop((left, 0, left + want_w, im.height))
        scale = TARGET_W / float(im.width)
        resized = im.resize((TARGET_W, TARGET_H), Image.LANCZOS)
        if scale > 1.5:
            # Апскейл вдвое: мягкий unsharp, чтобы вернуть края.
            resized = resized.filter(
                ImageFilter.UnsharpMask(radius=2.2, percent=95, threshold=3))
        name = base + '.png'
        resized.save(os.path.join(OUT, name), optimize=True)
        size_mb = os.path.getsize(os.path.join(OUT, name)) / 1048576.0
        print('%-28s -> %dx%d  x%.2f  %.1f MB' % (
            name, TARGET_W, TARGET_H, scale, size_mb))
