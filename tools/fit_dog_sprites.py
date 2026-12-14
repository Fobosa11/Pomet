"""Приводит варианты спрайтов собак к игровому размеру.

Карточка собаки показывает спрайт в 360 px по ширине; с запасом на экраны
высокой плотности берём 720 px. Всё, что крупнее, только занимает память
телефона и вес APK.
"""
from PIL import Image
import os
import glob

BASE = os.path.join('assets', 'art', 'dogs')
MAX_SIDE = 512

total_before = 0
total_after = 0
touched = 0
for path in sorted(glob.glob(os.path.join(BASE, '*.png'))):
    before = os.path.getsize(path)
    total_before += before
    with Image.open(path) as im:
        im = im.convert('RGBA')
        longest = max(im.size)
        if longest <= MAX_SIDE:
            # Уже в размере: не перезаписываем, иначе git видит шум в бинарниках.
            total_after += before
            continue
        scale = MAX_SIDE / longest
        new_size = (max(1, round(im.width * scale)), max(1, round(im.height * scale)))
        im = im.resize(new_size, Image.LANCZOS)
        im.save(path, optimize=True)
        touched += 1
    total_after += os.path.getsize(path)

print('resized=%d  before=%.1f MB  after=%.1f MB' % (
    touched, total_before / 1048576, total_after / 1048576))
