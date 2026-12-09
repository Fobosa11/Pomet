# -*- coding: utf-8 -*-
"""Генератор .tres-данных, баланса и локализации для «Помёта»."""
import io, json, os, re, csv

PROJ = r"C:\Users\user\Documents\deepseek-harness\default-workspace\Pomet"

def esc(s):
    return s.replace('\\', '\\\\').replace('"', '\\"')

def sn(s):
    return '&"%s"' % esc(s)

def st(s):
    return '"%s"' % esc(s)

def arr_strname(items):
    return "Array[StringName]([%s])" % ", ".join(sn(i) for i in items)

def dict_multiline(d, indent=0):
    pad = "\t" * indent
    items = []
    for k, v in d.items():
        items.append('%s%s: %s' % (pad, st(k), v))
    return "{\n%s\n%s}" % (",\n".join(items), pad[:-1] if indent else "")

def write_tres(rel_path, script, cls, props):
    path = os.path.join(PROJ, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    lines = ['[gd_resource type="Resource" script_class="%s" load_steps=2 format=3]' % cls, ""]
    lines.append('[ext_resource type="Script" path="%s" id="1_s"]' % script)
    lines.append("")
    lines.append("[resource]")
    lines.append('script = ExtResource("1_s")')
    for key, value in props:
        lines.append("%s = %s" % (key, value))
    with io.open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    return path

# ---------------------------------------------------------------- породы
BREEDS = [
    dict(id="gsd", ru="Немецкая овчарка", en="German Shepherd", lifespan=1230, size=3,
         color="Color(0.545, 0.286, 0.169, 1)",
         desc="Универсальная рабочая линия питомника: послушание, выставки, крепкое здоровье.",
         base={"A": ["At", "a"], "B": ["B", "B"], "E": ["E", "e"], "S": ["S", "S"],
               "L": ["L", "l"], "D": ["D", "D"], "SOD1": ["N", "N"], "MDR1": ["N", "N"]},
         palettes=["sable", "black_tan", "black"]),
    dict(id="golden", ru="Золотистый ретривер", en="Golden Retriever", lifespan=1160, size=3,
         color="Color(0.78, 0.55, 0.22, 1)",
         desc="Мягкий характер, высокая обучаемость, склонность к дисплазии.",
         base={"A": ["a", "a"], "B": ["B", "B"], "E": ["E", "E"], "S": ["S", "S"],
               "L": ["L", "l"], "D": ["D", "D"], "SOD1": ["N", "N"], "MDR1": ["N", "N"]},
         palettes=["sable", "black"]),
    dict(id="labrador", ru="Лабрадор", en="Labrador Retriever", lifespan=1180, size=2,
         color="Color(0.35, 0.28, 0.2, 1)",
         desc="Ровный нрав, хорошая форма. Часто выбирают семьи с детьми.",
         base={"A": ["a", "a"], "B": ["B", "b"], "E": ["E", "e"], "S": ["S", "s"],
               "L": ["L", "L"], "D": ["D", "D"], "SOD1": ["N", "d"], "MDR1": ["N", "N"]},
         palettes=["black", "sable"]),
]

for b in BREEDS:
    genome = {}
    for locus, pair in b["base"].items():
        if locus == "SOD1":
            pair = ["N", "N"]
        genome[locus] = '[%s]' % ", ".join(st(x) for x in pair)
    write_tres(
        "data/breeds/%s.tres" % b["id"],
        "res://scripts/core/dog_breed.gd",
        "DogBreed",
        [
            ("id", sn(b["id"])),
            ("display_name", st(b["ru"])),
            ("display_name_en", st(b["en"])),
            ("description", st(b["desc"])),
            ("base_genome", dict_multiline(genome)),
            ("coat_palettes", arr_strname(b["palettes"])),
            ("base_lifespan_days", str(b["lifespan"])),
            ("size_class", str(b["size"])),
            ("accent_color", b["color"]),
        ],
    )

# ---------------------------------------------------------------- черты
TRAITS = [
    ("trait_energetic", "Энергичный", "Energetic", "energy", "energy", "Много двигается, легко возбуждается."),
    ("trait_calm", "Спокойный", "Calm", "anxiety", "sleep", "Ровно реагирует на шум и перемены."),
    ("trait_confident", "Уверенный", "Confident", "confidence", "shield", "Не боится новых мест и людей."),
    ("trait_trainable", "Обучаемый", "Trainable", "trainability", "cup", "Быстро понимает команды."),
    ("trait_affectionate", "Ласковый", "Affectionate", "affection", "bond", "Ищет контакт с человеком."),
    ("trait_anxious", "Тревожный", "Anxious", "anxiety", "mood", "Остро реагирует на стресс."),
    ("trait_curious", "Любопытный", "Curious", "confidence", "search", "Всё исследует носом."),
    ("trait_stubborn", "Упрямый", "Stubborn", "trainability", "bolt" if False else "lock", "Не любит повторять за другими."),
    ("trait_gentle", "Мягкий", "Gentle", "affection", "bond", "Осторожен в игре, терпим к детям."),
    ("trait_playful", "Игривый", "Playful", "energy", "toy", "Превращает в игру любой предмет."),
]
for tid, ru, en, scale, icon, desc in TRAITS:
    write_tres(
        "data/traits/%s.tres" % tid,
        "res://scripts/core/trait_def.gd",
        "TraitDef",
        [
            ("id", sn(tid)),
            ("display_name", st(ru)),
            ("display_name_en", st(en)),
            ("description", st(desc)),
            ("scale", sn(scale)),
            ("icon", sn(icon)),
        ],
    )

# ---------------------------------------------------------------- команды
COMMANDS = [
    ("cmd_heel", "Рядом", "Heel", 1, "teen", "leash"),
    ("cmd_sit", "Сидеть", "Sit", 1, "teen", "medal"),
    ("cmd_down", "Лежать", "Down", 1, "teen", "bed"),
    ("cmd_stand", "Стоять", "Stand", 1, "teen", "medal"),
    ("cmd_fetch", "Апорт", "Fetch", 2, "adult", "ball" if False else "toy"),
    ("cmd_hurdle", "Барьер", "Hurdle", 3, "adult", "toy"),
    ("cmd_seek", "Ищи", "Seek", 2, "adult", "search"),
    ("cmd_speak", "Голос", "Speak", 1, "teen", "mood"),
    ("cmd_place", "Место", "Place", 2, "adult", "home"),
]
for cid, ru, en, diff, stage, icon in COMMANDS:
    write_tres(
        "data/commands/%s.tres" % cid,
        "res://scripts/core/command_def.gd",
        "CommandDef",
        [
            ("id", sn(cid)),
            ("display_name", st(ru)),
            ("display_name_en", st(en)),
            ("difficulty", str(diff)),
            ("required_stage", sn(stage)),
            ("icon", sn(icon)),
        ],
    )

# ---------------------------------------------------------------- товары
ITEMS = [
    ("item_collar_leather", "Кожаный ошейник", "Leather collar", 1500, "gear", ""),
    ("item_harness", "Шлейка", "Harness", 2600, "gear", ""),
    ("item_long_leash", "Длинный поводок", "Long leash", 1800, "gear", ""),
    ("item_crate", "Переноска", "Crate", 4200, "gear", ""),
    ("item_show_leash", "Выставочный поводок", "Show leash", 5200, "show", ""),
    ("item_grooming_kit", "Груминг-набор", "Grooming kit", 3600, "care", ""),
    ("item_puppy_kit", "Набор для щенков", "Puppy kit", 2400, "care", ""),
    ("item_xray", "Рентген-обследование", "X-ray screening", 6000, "care", "event_hd_screening"),
]
for iid, ru, en, price, cat, ev in ITEMS:
    write_tres(
        "data/items/%s.tres" % iid,
        "res://scripts/core/item_def.gd",
        "ItemDef",
        [
            ("id", sn(iid)),
            ("display_name", st(ru)),
            ("display_name_en", st(en)),
            ("price", str(price)),
            ("category", sn(cat)),
            ("spawns_event", sn(ev) if ev else '&""'),
        ],
    )

# ---------------------------------------------------------------- события
EVENTS = [
    ("event_letter_family", "Письмо от семьи", "Письмо от семьи, которая забрала щенка год назад.",
     "letter", 3.0, 30, {"reputation": 1}),
    ("event_vet_checkup", "Плановый осмотр", "Ветеринар напоминает о плановом осмотре.",
     "stethoscope", 2.0, 20, {}),
    ("event_rainy_day", "Дождливый день", "Дождь: прогулки короче, настроение ниже.",
     "rain", 4.0, 3, {"mood": -3}),
    ("event_puppy_show", "Объявлена выставка", "В городе объявлена выставка собак.",
     "cup", 2.0, 30, {"reputation": 2}),
]
for eid, ru, en, icon, weight, cooldown, effects in EVENTS:
    eff = ", ".join('%s: %s' % (st(k), v) for k, v in effects.items())
    write_tres(
        "data/events/%s.tres" % eid,
        "res://scripts/core/event_def.gd",
        "EventDef",
        [
            ("id", sn(eid)),
            ("title", st(ru)),
            ("body", st(en)),
            ("icon", sn(icon)),
            ("weight", str(weight)),
            ("cooldown_days", str(cooldown)),
            ("effects", "{%s}" % eff),
        ],
    )

# ---------------------------------------------------------------- семьи
FAMILIES = [
    ("fam_young_couple", "Молодая пара", 2, 0, 1, 3, 0.6, "home"),
    ("fam_family_kids", "Семья с детьми", 2, 2, 2, 2, 0.8, "home"),
    ("fam_senior", "Пожилой человек", 1, 0, 3, 1, 0.9, "bed"),
    ("fam_athlete", "Спортсмен", 2, 0, 3, 3, 0.4, "toy"),
]
for fid, ru, housing, kids, exp, activity, tol, icon in FAMILIES:
    write_tres(
        "data/families/%s.tres" % fid,
        "res://scripts/core/family_template.gd",
        "FamilyTemplate",
        [
            ("id", sn(fid)),
            ("display_name", st(ru)),
            ("housing", str(housing)),
            ("children", str(kids)),
            ("experience", str(exp)),
            ("activity", str(activity)),
            ("tolerance", str(tol)),
            ("icon", sn(icon)),
        ],
    )

# ---------------------------------------------------------------- баланс
BALANCE = {
    "version": 1,
    "start": {"credits": 12000, "reputation": 0, "food_days": 14},
    "costs": {
        "food_per_dog_day": 40,
        "vet_visit": 600,
        "vaccination": 900,
        "breeding_min": 3000,
        "breeding_max": 8000,
        "show_entry": 1000,
    },
    "income": {
        "puppy_pet": 8000,
        "puppy_breed": 18000,
        "puppy_show": 30000,
        "training_course": 1200,
        "show_prize_min": 2000,
        "show_prize_max": 15000,
    },
    "rules": {"debt_floor": -3000, "tutorial_days": 10},
    "genetics": {
        "litter_min": 4,
        "litter_max": 9,
        "pregnancy_days": 63,
        "mutation_chance": 0.005,
        "coi_warn": 0.10,
        "coi_severe": 0.25,
        "coi_block": 0.40,
    },
}
os.makedirs(os.path.join(PROJ, "data", "balance"), exist_ok=True)
with io.open(os.path.join(PROJ, "data", "balance", "economy.json"), "w", encoding="utf-8", newline="\n") as f:
    json.dump(BALANCE, f, ensure_ascii=False, indent=2)
    f.write("\n")

# ---------------------------------------------------------------- локализация
EN = {
    "GAME_TITLE": "Pomet", "GAME_SUBTITLE": "a quiet kennel of German Shepherds",
    "MENU_CONTINUE": "Continue", "MENU_NEW": "New game", "MENU_SETTINGS": "Settings",
    "MENU_OFFLINE": "Fully offline - no ads, no purchases",
    "MENU_LAST_SAVE": "Day %d · %d dogs",
    "HUB_KENNEL": "Kennel", "HUB_DOGS_COUNT": "%d dogs", "HUB_NO_DOGS": "The kennel is empty for now.",
    "HUB_FREE_SLOT": "Free kennel", "WEATHER_CLEAR": "Clear", "WEATHER_CLOUDY": "Cloudy", "WEATHER_RAIN": "Rain", "WEATHER_WIND": "Wind",
    "HUB_DOGS_ONE": "%d dog", "HUB_DOGS_FEW": "%d dogs", "HUB_DOGS_MANY": "%d dogs",
    "HUB_NEXT_DAY": "Next · Day %d", "HUB_BREEDING": "Breeding", "HUB_TRAINING": "Training",
    "HUB_VET": "Vet", "HUB_FAMILIES": "Families", "HUB_EVENTS": "Events", "HUB_SHOP": "Shop",
    "SEX_MALE": "Male", "SEX_FEMALE": "Female",
    "STAGE_PUPPY": "Puppy", "STAGE_TEEN": "Teen", "STAGE_ADULT": "Adult", "STAGE_SENIOR": "Senior",
    "COND_HAPPY": "content", "COND_CALM": "calm", "COND_TIRED": "tired",
    "COND_ANXIOUS": "anxious", "COND_SICK": "unwell",
    "AGE_WEEKS": "%d wk", "AGE_MONTHS": "%d mo", "AGE_YEARS": "%d yr",
    "SEASON_SPRING": "Spring", "SEASON_SUMMER": "Summer", "SEASON_AUTUMN": "Autumn", "SEASON_WINTER": "Winter",
    "HUD_DATE": "Day %d · %s, week %d",
    "DOG_AGE": "Age: %s", "DOG_TRAITS": "Temperament", "DOG_STATE": "Condition",
    "DOG_GENETICS": "Genetics", "DOG_COI": "COI: %s", "DOG_HD": "hip dysplasia",
    "DOG_DM_CLEAR": "DM: clear", "DOG_DM_RISK": "DM: at risk",
    "DOG_TRAIN": "Train", "DOG_VET": "Vet", "DOG_BREED": "Breed",
    "STAT_HEALTH": "Health", "STAT_MOOD": "Mood", "STAT_ENERGY": "Energy",
    "STAT_BOND": "Bond", "STAT_STRESS": "Stress",
    "QUAL_GOOD": "good", "QUAL_MID": "fair", "QUAL_LOW": "low",
    "COAT_LONG": "long coat", "COAT_WHITE": "white markings",
    "SET_SOUND": "Sound", "SET_MASTER": "Master", "SET_MUSIC": "Music", "SET_SFX": "Effects",
    "SET_LANGUAGE": "Language", "SET_ACCESS": "Accessibility",
    "SET_REDUCE_MOTION": "Reduce motion", "SET_COLORBLIND": "Colour-blind mode",
    "SET_TEXT_SCALE": "Text size", "SET_SAVES": "Saves", "SET_AUTOSAVE": "Autosave",
    "SET_SLOT": "Slot", "SET_SLOT_EMPTY": "empty", "SET_SLOT_INFO": "Day %d · %d dogs",
    "SET_SAVE": "Save", "SET_LOAD": "Load", "SET_SAVED": "Saved",
    "SOON": "This section arrives in a later milestone",
    "COMMON_BACK": "Back", "ERROR_SAVE_DAMAGED": "Save is damaged",
    "ERROR_NO_DOG": "Dog not found",
}

keys = {}
pat = re.compile(r'UIStrings\.t(?:f)?\("([A-Z0-9_]+)",\s*"([^"]*)"')
for root, _dirs, files in os.walk(os.path.join(PROJ, "scripts")):
    for fn in files:
        if not fn.endswith(".gd"):
            continue
        text = io.open(os.path.join(root, fn), encoding="utf-8").read()
        for key, fallback in pat.findall(text):
            keys.setdefault(key, fallback)

# Добавляем ключи, собранные динамически (стадии/состояния/сезоны уже есть в коде).
for key, ru in [
    ("SEASON_SPRING", "Весна"), ("SEASON_SUMMER", "Лето"),
    ("SEASON_AUTUMN", "Осень"), ("SEASON_WINTER", "Зима"),
    ("STAGE_PUPPY", "Щенок"), ("STAGE_TEEN", "Подросток"),
    ("STAGE_ADULT", "Взрослая"), ("STAGE_SENIOR", "Пожилой"),
    ("COND_HAPPY", "в порядке"), ("COND_CALM", "спокоен"), ("COND_TIRED", "устал"),
    ("COND_ANXIOUS", "тревожно"), ("COND_SICK", "болеет"),
    ("DOG_NAME_EVA", "Ева"), ("DOG_NAME_BART", "Барт"),
    ("HUB_FREE_SLOT", "Свободный вольер"), ("HUB_DOGS_ONE", "%d собака"),
    ("WEATHER_CLEAR", "Ясно"), ("WEATHER_CLOUDY", "Облачно"), ("WEATHER_RAIN", "Дождь"), ("WEATHER_WIND", "Ветер"), ("HUB_DOGS_FEW", "%d собаки"), ("HUB_DOGS_MANY", "%d собак"),
]:
    keys.setdefault(key, ru)

os.makedirs(os.path.join(PROJ, "localization"), exist_ok=True)
with io.open(os.path.join(PROJ, "localization", "strings.csv"), "w", encoding="utf-8", newline="\n") as f:
    writer = csv.writer(f, lineterminator="\n")
    writer.writerow(["keys", "ru", "en"])
    for key in sorted(keys):
        ru = keys[key]
        en = EN.get(key, ru)
        writer.writerow([key, ru, en])

print("breeds=%d traits=%d commands=%d items=%d events=%d families=%d keys=%d"
      % (len(BREEDS), len(TRAITS), len(COMMANDS), len(ITEMS), len(EVENTS), len(FAMILIES), len(keys)))
