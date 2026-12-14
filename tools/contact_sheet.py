"""Контрольный лист: 12 предметов с подписями + новые иконки."""
import os

from PIL import Image, ImageDraw

PROPS = [
    ('item_collar', '1 ошейник'), ('item_harness', '2 шлея'),
    ('item_long_leash', '3 длинный поводок'), ('item_crate', '4 клетка'),
    ('item_show_leash', '5 выставочный поводок'), ('item_treats', '6 лакомства'),
    ('item_shampoo', '7 шампунь'), ('item_vitamins', '8 витамины'),
    ('item_grooming', '9 груминг'), ('item_xray', '10 рентген'),
    ('item_puppy_kit', '11 набор щенка'), ('item_kennel_panel', '12 вольер'),
]
ICONS = ['basket', 'price_tag', 'bone', 'meat', 'pill', 'syringe',
         'bandage', 'rosette', 'ribbon', 'calendar', 'key', 'paw']

CELL, PAD, LABEL = 220, 14, 26
COLS = 4
rows = (len(PROPS) + COLS - 1) // COLS
W = COLS * (CELL + PAD) + PAD
H = rows * (CELL + LABEL + PAD) + PAD + 120
sheet = Image.new('RGB', (W, H), (243, 235, 216))
draw = ImageDraw.Draw(sheet)

for i, (name, label) in enumerate(PROPS):
    col, row = i % COLS, i // COLS
    x = PAD + col * (CELL + PAD)
    y = PAD + row * (CELL + LABEL + PAD)
    path = 'assets/art/props/%s.png' % name
    icon = Image.open(path).convert('RGBA').resize((CELL, CELL), Image.LANCZOS)
    sheet.paste(icon, (x, y), icon)
    draw.text((x + 6, y + CELL + 4), label, fill=(61, 46, 34))

# Полоса новых иконок снизу.
strip_y = rows * (CELL + LABEL + PAD) + PAD
draw.text((PAD, strip_y), 'Новые иконки:', fill=(61, 46, 34))
for i, name in enumerate(ICONS):
    x = PAD + i * 76
    y = strip_y + 30
    icon = Image.open('assets/art/icons/ui_ic_%s.png' % name).convert('RGBA')
    icon = icon.resize((64, 64), Image.LANCZOS)
    sheet.paste(icon, (x, y), icon)

sheet.save('docs/screenshots/items_contact_sheet.png')
print('saved docs/screenshots/items_contact_sheet.png', sheet.size)
