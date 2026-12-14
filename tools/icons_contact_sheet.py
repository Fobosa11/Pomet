"""Контрольный лист нового комплекта иконок с подписями."""
import os

from PIL import Image, ImageDraw

ICONS = os.path.join('assets', 'art', 'icons')
COLS = 8
CELL, PAD, LABEL = 112, 10, 20

NAMES = [
    ['coin', 'banknote', 'reputation', 'bond', 'energy', 'health', 'food', 'water'],
    ['clean', 'sleep', 'mood', 'day', 'week', 'hourglass', 'fast_forward', 'sun'],
    ['cloudy', 'rain', 'snow', 'fog', 'storm', 'spring', 'summer', 'autumn'],
    ['back', 'home', 'search', 'filter', 'sort', 'plus', 'close'],
    ['male', 'female', 'puppy', 'teen', 'adult', 'senior', 'dna', 'pedigree'],
    ['shield', 'medal', 'cup', 'paw', 'bone', 'stethoscope', 'pill', 'syringe'],
    ['save', 'load', 'sound', 'music', 'vibration', 'language', 'accessibility', 'info'],
    ['gear', 'letter', 'envelope', 'gift', 'leash', 'collar', 'bowl', 'scales'],
    ['lock', 'toy', 'bed', 'basket', 'price_tag', 'rosette', 'ribbon', 'calendar'],
]

rows = len(NAMES)
W = COLS * (CELL + PAD) + PAD
H = rows * (CELL + LABEL + PAD) + PAD
sheet = Image.new('RGB', (W, H), (243, 235, 216))
draw = ImageDraw.Draw(sheet)

missing = []
for r, names in enumerate(NAMES):
    for c, name in enumerate(names):
        x = PAD + c * (CELL + PAD)
        y = PAD + r * (CELL + LABEL + PAD)
        path = os.path.join(ICONS, 'ui_ic_%s.png' % name)
        if not os.path.exists(path):
            missing.append(name)
            draw.text((x + 4, y + CELL // 2), 'НЕТ', fill=(166, 62, 46))
            continue
        icon = Image.open(path).convert('RGBA').resize((CELL, CELL), Image.LANCZOS)
        sheet.paste(icon, (x, y), icon)
        draw.text((x + 4, y + CELL + 3), name, fill=(61, 46, 34))

sheet.save('docs/screenshots/icons_contact_sheet.png')
print('лист:', sheet.size, 'иконок:', sum(len(r) for r in NAMES))
if missing:
    print('нет файлов:', missing)
