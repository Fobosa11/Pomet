"""Добавляет картинку места в верхнюю панель экранов (UTF-8 безопасно)."""
import io
import os

# файл -> (старый вызов add_top_bar, имя картинки из env/)
MAP = {
    'vet_screen.gd': ('add_top_bar(UIStrings.t("HUB_VET", "Ветеринар"))',
                      'room_office'),
    'shop_screen.gd': ('add_top_bar(UIStrings.t("HUB_SHOP", "Магазин"))',
                       'room_pantry'),
    'shows_screen.gd': ('add_top_bar(UIStrings.t("SHOWS_TITLE", "Выставки"))',
                        'room_trophy'),
    'training_screen.gd': ('add_top_bar(UIStrings.t("HUB_TRAINING", "Тренировка"))',
                           'field_training'),
    'families_screen.gd': ('add_top_bar(UIStrings.t("HUB_FAMILIES", "Семьи и продажа"))',
                           'room_kitchen'),
}

for name, (old, scene_art) in MAP.items():
    path = os.path.join('scripts', 'ui', name)
    text = io.open(path, encoding='utf-8').read()
    if scene_art in text:
        print('уже есть:', name)
        continue
    if old not in text:
        print('НЕ НАЙДЕНО в', name)
        continue
    if not os.path.exists(os.path.join('assets', 'art', 'env', scene_art + '.png')):
        raise SystemExit('нет картинки %s' % scene_art)
    new = old[:-1] + ', true, "%s")' % scene_art
    io.open(path, 'w', encoding='utf-8', newline='\n').write(text.replace(old, new, 1))
    print('%-22s -> %s' % (name, scene_art))
