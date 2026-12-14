"""Готовит сборки к меньшему весу:

1. Исключает из экспорта документацию, тесты и инструменты —
   иначе скриншоты из docs/ (25 МБ) попадают внутрь pck.
2. Включает lossy-сжатие текстур (compress/mode=1, quality 0.9):
   видимый PSNR ~39.6 dB, вес ~16% от PNG.

Вернуть как было: git checkout -- export_presets.cfg "assets/art/**/*.import"
и переимпортировать.
"""
import glob
import io
import os
import re

# --- 1. пресеты ---
presets = 'export_presets.cfg'
text = io.open(presets, encoding='utf-8').read()
if 'docs/*' not in text:
    text = text.replace(
        'exclude_filter=""',
        'exclude_filter="docs/*, tools/*, tests/*, build/*"')
    io.open(presets, 'w', encoding='utf-8', newline='\n').write(text)
    print('пресеты: исключены docs/, tools/, tests/, build/')
else:
    print('пресеты: исключения уже есть')

# --- 2. режим импорта текстур ---
count = 0
for path in glob.glob('assets/art/**/*.png.import', recursive=True):
    src = io.open(path, encoding='utf-8').read()
    new = re.sub(r'compress/mode=\d', 'compress/mode=1', src)
    new = re.sub(r'compress/lossy_quality=[0-9.]+', 'compress/lossy_quality=0.9', new)
    if new != src:
        io.open(path, 'w', encoding='utf-8', newline='\n').write(new)
        count += 1

print('текстур переведено на lossy: %d' % count)
