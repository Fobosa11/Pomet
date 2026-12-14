"""Прописывает person= в события: какой персонаж показан в карточке."""
import glob
import io
import os

# событие -> файл из assets/art/people
MAP = {
    'event_buyer_letter': 'char_family_kids',
    'event_kennel_cough': 'staff_vet',
    'event_letter_family': 'char_couple',
    'event_puppy_show': 'char_boy_cheer',
    'event_rainy_day': 'char_courier',
    'event_storm_shelter': 'char_farmer',
    'event_vet_checkup': 'staff_vet',
}

people = {os.path.basename(p)[:-4] for p in glob.glob('assets/art/people/*.png')}

for path in sorted(glob.glob('data/events/*.tres')):
    event_id = os.path.basename(path)[:-5]
    text = io.open(path, encoding='utf-8').read()
    if 'person = ' in text:
        print('уже есть:', event_id)
        continue
    person = MAP.get(event_id)
    if person is None:
        print('НЕТ ПЕРСОНАЖА для', event_id)
        continue
    if person not in people:
        raise SystemExit('нет файла %s.png' % person)
    text = text.rstrip('\n') + '\nperson = &"%s"\n' % person
    io.open(path, 'w', encoding='utf-8', newline='\n').write(text)
    print('%-22s -> %s' % (event_id, person))
