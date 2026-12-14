"""Прописывает art= в .tres предметов магазина (соответствие id -> файл)."""
import io
import os

ITEMS = os.path.join('data', 'items')
# id предмета -> имя файла в assets/art/props (без .png)
MAP = {
    'item_collar_leather': 'item_collar',
    'item_harness': 'item_harness',
    'item_long_leash': 'item_long_leash',
    'item_crate': 'item_crate',
    'item_show_leash': 'item_show_leash',
    'item_treats': 'item_treats',
    'item_shampoo': 'item_shampoo',
    'item_vitamins': 'item_vitamins',
    'item_grooming_kit': 'item_grooming',
    'item_xray': 'item_xray',
    'item_puppy_kit': 'item_puppy_kit',
    'item_kennel_ext': 'item_kennel_panel',
}

for item_id, art in sorted(MAP.items()):
    path = os.path.join(ITEMS, item_id + '.tres')
    text = io.open(path, encoding='utf-8').read()
    if 'art = ' in text:
        print('уже есть:', item_id)
        continue
    if not os.path.exists(os.path.join('assets', 'art', 'props', art + '.png')):
        raise SystemExit('нет файла для %s: %s' % (item_id, art))
    text = text.rstrip('\n') + '\nart = &"%s"\n' % art
    io.open(path, 'w', encoding='utf-8', newline='\n').write(text)
    print('%-22s -> %s' % (item_id, art))
