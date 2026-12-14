# Промты на недостающие ассеты

Версия 1.0. Составлено под то, как ассеты режутся в проекте: **строгая сетка,
чистый фон, порядок ячеек фиксирован**. Если модель нарушит эти три правила,
нарезка не сработает — а не «выйдет чуть хуже».

Общие правила для всех листов ниже:

| Требование | Зачем |
|---|---|
| Фон **#FFFFFF** или **#000000** (указано в каждом промте) | порог отделения объекта от фона |
| Сетка с равными ячейками | подпись файлов делается по позиции |
| Зазор между объектами | иначе два объекта склеятся в один компонент |
| Без текста, рамок, теней на фоне | рамку рисует интерфейс |
| Порядок как в промте | я не читаю смысл, я режу по позиции |

---

## 1. Фоны двора (главный пробел)

Сейчас в проекте `env/house_spring.png` — **143×155** px и растягивается на ~1016 px,
то есть в 7 раз. Нужны 8 фонов 2160×1920.

**Важно:** фоны нельзя рисовать одним листом на 4 сезона. Каждый занимает весь
экран, поэтому это **8 отдельных файлов**. И в фоне **не должно быть собак,
людей и интерфейса** — они рисуются отдельными спрайтами поверх.

### Базовый промт (подставить сезон и освещение)

```text
Cozy 2D game background of a German Shepherd kennel yard, front view, slightly
elevated camera. Square 2048x2048 master, composed so that cropping to 2160x1920
(9:8, slightly wider than tall) loses nothing: keep 140 px of plain sky at the top
and 140 px of foreground ground at the bottom free of key details.

LAYOUT: a low wooden house with a dark gable roof on the right side; three wooden
kennels with wire runs and open doors on the left; a stone well in the middle
distance; a wide dirt path from the bottom center toward the house; birch and oak
trees behind the fence; flowerbeds along the path; a wooden fence along both edges.

STYLE: warm hand-painted gouache and watercolor, soft visible brush strokes, subtle
paper grain, gentle outlines, semi-realistic proportions, muted cozy farm palette,
soft diffuse warm light from the upper left, soft long shadows, no harsh contrast.
Painterly children's-book illustration, Spiritfarer-like softness.

NO characters: no dogs, no puppies, no people, no birds. No text, no letters, no
numbers, no signs with writing, no UI, no frames, no watermark, no vignette, no
drop shadows on the edges. Nothing cut off at the borders.
```

Модификаторы — меняется только этот блок, остальное выше дословно:

| Файл | Добавить в конец промта |
|---|---|
| `bg_yard_summer_day` | `SEASON: high summer, lush green grass, full green crowns, warm ochre and cream palette, bright but soft midday light, bees and dust motes in the air.` |
| `bg_yard_summer_evening` | `SEASON: summer evening, golden hour, sun low behind the house, long orange shadows, warm light spilling from the house windows, first stars, ochre and amber palette.` |
| `bg_yard_autumn_day` | `SEASON: mid autumn, terracotta and gold leaves, fallen leaves on the path, dry grass, pumpkins by the kennels, low soft sun, terracotta and gold palette.` |
| `bg_yard_autumn_evening` | `SEASON: autumn evening, deep amber sky, bare branches, warm lamp glow at the house door, terracotta and brown palette, misty air.` |
| `bg_yard_winter_day` | `SEASON: winter, fresh snow on roofs, fences and path, bare trees, soft overcast light, sepia and dusty blue palette, gentle snowfall.` |
| `bg_yard_winter_evening` | `SEASON: winter twilight, deep blue snow, warm yellow window light, smoke from the chimney, sepia and dusty blue palette, calm night sky.` |
| `bg_yard_spring_day` | `SEASON: early spring, fresh light green grass, blossom on the trees, small puddles, flowerbeds in bloom, fresh green and soft pink palette, clear gentle light.` |
| `bg_yard_spring_evening` | `SEASON: spring evening, pink and peach sky, blossom lit warm, lights on in the house, fresh green and rose palette, soft purple shadows.` |

### Negative prompt

```text
text, letters, numbers, signs, writing, logo, watermark, signature, dogs, puppies,
people, humans, hands, birds, cats, UI elements, buttons, panels, frame, border,
vignette, harsh black outlines, high contrast, photorealistic, 3D render, neon
colors, darkness, horror mood, blood, sharp geometric shapes, cut-off objects at
the image borders
```

### Слои для параллакса

Здесь важна не красота кадра, а **согласованность слоёв**: если небо, дом и трава
нарисованы по отдельности разными генерациями, у них разойдутся палитра, свет и
масштаб, и при движении это видно сразу. Поэтому оба варианта ниже — **один лист
на все слои**, чтобы модель видела сцену целиком.

Два варианта. Первый даёт глубину за час и почти не может испортиться. Второй —
полный параллакс по ТЗ §2, но требует переделать восемь уже готовых фонов.

#### Вариант A — передний план (рекомендую)

К готовому фоновому рисунку добавляется **только передняя полоса** травы, снега
или листвы. Она сдвигается быстрее фона, поэтому двор сразу «оживает». Швов нет:
полоса лежит поверх и имеет прозрачный верх.

Один лист, 4 строки — по сезону, чтобы стиль совпал:

```text
Square 2048x2048 sheet on a pure flat white background #FFFFFF: four separate
foreground ground strips for a cozy German Shepherd kennel yard, one per row, in a
strict 4-row grid of equal 2048x512 cells. In every cell the strip occupies ONLY
the bottom 210 px, spans the full cell width, and touches the bottom edge of the
cell. Everything above each strip is pure white.

Row 1: tall summer grass blades with a few white daisies and one small stone
Row 2: autumn grass with fallen terracotta and gold leaves, a few dry twigs
Row 3: winter snow drift with dry grass poking through, small snow mounds
Row 4: spring grass with tiny puddles, blossom petals and a few crocuses

The top edge of each strip is irregular and organic — individual blades and leaves
break the silhouette, no straight horizontal line.
Style: warm hand-painted gouache and watercolor, soft visible brush strokes, muted
cozy farm palette, same light from the upper left as the yard backgrounds.

Pure white everywhere above the strips. No shadows cast on the white, no gradient,
no vignette. No text, no numbers, no labels, no frames, no grid lines, no dogs, no
people, no buildings, no trees.
```

Что я сделаю: вырежу каждую полосу по белизне, поставлю в низ экрана и привяжу к
параллаксу — сдвиг вверх-вниз на 10–18 px при прокрутке и при смене дня.

#### Вариант B — полный параллакс (3 слоя)

Три плоскости: небо с дальними холмами (медленно), дом с вольерами и колодцем
(средне), трава (быстро). **Базовый фон тогда должен стать только небом** —
иначе дом нарисуется дважды. Значит, восемь готовых фонов остаются для меню и как
запасной вариант, а двор переезжает на слои.

Тот же приём — один лист на 4 строки, чтобы свет и палитра были общими:

```text
Square 2048x2048 sheet on a pure flat white background #FFFFFF: a complete cozy
German Shepherd kennel yard scene split into FOUR horizontal layers, one per row,
in a strict 4-row grid of equal 2048x512 cells. All four rows show the SAME scene
assembled from the same parts, so their scale and palette must match exactly.

Row 1 — SKY LAYER, fills its whole cell edge to edge: soft gradient sky, distant
blue-gray hills on the horizon, far tree line silhouette. No buildings, no fence,
no foreground ground, no white gaps.
Row 2 — MIDGROUND LAYER, objects only, on pure white: a low wooden house with a dark
gable roof, three wooden kennels with wire runs, a stone well, two large birch
trees, a wooden fence section. All objects STAND ON the bottom edge of the cell,
their bases touching it, so the layer can be aligned by that line. At least 50 px
of white between separate objects. Nothing touches the left or right edge.
Row 3 — FOREGROUND LAYER, on pure white: a full-width strip of grass, flowerbed and
small path stones, occupying only the bottom 180 px of the cell, touching the
bottom edge, irregular top edge.
Row 4 — EMPTY: leave the whole cell pure white.

Style: warm hand-painted gouache and watercolor, soft visible brush strokes,
muted cozy farm palette, one consistent light from the upper left, soft shadows.
Child's-book illustration, Spiritfarer-like softness.

Pure white #FFFFFF everywhere outside the described objects. No text, no numbers,
no labels, no frames, no grid lines, no dogs, no puppies, no people, no birds, no
UI elements. Nothing cut off at the cell borders except where the layer is meant to
continue (the sky fills its cell; ground strips touch the bottom).
```

Повторить 4 раза — `summer`, `autumn`, `winter`, `spring` — и добавить в конец
строку сезона из таблицы выше.

**Честное предупреждение про вариант B.** Даже на одном листе модель редко
попадает в точное совпадение масштаба между строками 1 и 2. Я проверю это
автоматически: найду линию горизонта на небе, нижнюю границу объектов среднего
плана и сравню их x-позиции. Если расхождение больше ~6 %, честно скажу и
предложу подрезать вручную, а не выдам «готово». Риск окупается: полный
параллакс — это три плоскости против одной.

## 2. VFX (11 эффектов по ТЗ, нарезано 12)

VFX — это **кадры анимации**, а не одна картинка. Поэтому лист: одна строка =
один эффект, 6 кадров слева направо.

Фон **чисто чёрный**: эффекты рисуются светлыми, и я накладываю их в режиме
сложения. На белом фоне искры и снег вырезать нельзя — они полупрозрачные.

Три листа по 4 эффекта: сетка **6 столбцов × 4 строки**, ячейка ~341×341.

### Лист 1 — пыль, сердечки, искры, конфетти

```text
Square 2048x2048 sprite sheet on a pure flat black background #000000: 4 particle
effects, one per row, each effect as a horizontal animation sequence of exactly 6
frames. Strict grid: 6 columns by 4 rows, every cell exactly 341x341 px. Each frame
centered in its cell, same scale within a row.

Row 1: DUST PUFF — a small soft beige-gray dust cloud expanding and fading, 6 frames
Row 2: HEARTS — three small warm pink hand-drawn hearts floating up and fading
Row 3: SPARKS — tiny warm golden sparks scattering outward and fading
Row 4: CONFETTI — small paper confetti pieces in warm ochre, terracotta and cream
        tumbling down

Shapes drawn in soft hand-painted gouache style on pure black. Only the effect
itself is visible; everything else is pure black #000000. No text, no numbers, no
labels, no frames, no grid lines, no background, no glow boxes, no vignette.
Each row reads left to right as an animation loop.
```

### Лист 2 — грязь, вода, шерсть, снег

```text
Square 2048x2048 sprite sheet on a pure flat black background #000000: 4 particle
effects, one per row, each as a horizontal sequence of exactly 6 frames. Strict
grid 6 columns by 4 rows, cells 341x341 px, each frame centered.

Row 1: MUD SPLASH — brown droplets bursting up and falling, 6 frames
Row 2: WATER SPLASH — pale blue-white droplets splashing outward, 6 frames
Row 3: FUR TUFTS — small light tufts of dog fur drifting and settling, 6 frames
Row 4: SNOWFLAKES — a cluster of soft white snowflakes falling and drifting

Hand-painted gouache shapes on pure black. Everything outside the effect is pure
black #000000. No text, no labels, no frames, no grid lines, no background scenery.
```

### Лист 3 — мухи, сон, восклицание, вопрос

```text
Square 2048x2048 sprite sheet on a pure flat black background #000000: 4 small
comic effects, one per row, sequences of exactly 6 frames, strict grid 6 columns by
4 rows, cells 341x341 px, each frame centered.

Row 1: FLIES — two small dark buzzing flies circling, 6 frames
Row 2: SLEEP Z — letter Z shapes floating up and fading, 6 frames
Row 3: EXCLAMATION — a bold warm-brown exclamation mark popping in with a slight
        squash and settle, 6 frames
Row 4: QUESTION — a bold warm-brown question mark wobbling in place, 6 frames

Hand-painted gouache, thick friendly strokes, on pure black. No text other than the
single Z, exclamation and question glyphs themselves. No labels, no frames, no grid
lines, no background.
```

---

## 2.5. Полный комплект иконок интерфейса (64 шт.)

Фон вы удаляете сами (Photoroom), поэтому главное правило промта — **внутри
иконок не должно быть белого**. Всё белое будет вырезано вместе с фоном:
блики, заливки, «стекло» лупы. Только тёмные линии и тёплые акценты.

Ещё два требования, без которых комплект не соберётся:

- **Толстые линии, без волосяных.** Удаление фона и уменьшение до 56 px съедают
  тонкие штрихи.
- **Без теней и градиентов.** Они дают полупрозрачную кайму, которая после
  удаления фона выглядит грязью.

Лист 1 — ресурсы, время, погода, навигация (8 столбцов × 4 строки = 32):

```text
Square 2048x2048 icon sheet on a pure flat white background #FFFFFF: 32 game
interface icons in a strict 8-column by 4-row grid of equal 256x256 cells. One
icon per cell, centered, occupying about 70% of the cell, identical line weight
and identical visual scale in every cell.

STYLE: bold hand-drawn ink icons, dark warm brown #3D2E22, thick confident strokes
with slightly soft ends, one warm accent color per icon only where noted (brass
#C98B33, terracotta #8B3F2B, muted green #6D8F4E). NO white anywhere inside an
icon: no highlights, no fills, no gloss. No gradients, no shadows, no outline
glow, no 3D. Flat, two colors maximum per icon. Must stay readable at 56 px.

Row 1: coin with a bone mark (brass accent); banknote; reputation as a small star
       in a laurel; bond as a heart with a paw; energy as a bolt; health as a
       heart with a cross; food as a filled bowl; water as a drop with a wave
Row 2: clean as bubbles and a brush; sleep as a crescent moon and one Z;
       mood as a smiling dog muzzle; day as a single calendar page; week as seven
       small squares; hourglass; fast-forward as double triangle; sun
Row 3: cloudy as two overlapping clouds; rain as a cloud with three drops; snow as
       a cloud with three flakes; fog as a cloud with three flat lines; storm as a
       cloud with a bolt; spring as a blossom sprig; summer as a green leaf;
       autumn as a maple leaf
Row 4: back as a left arrow; home as a house; search as a magnifier; filter as a
       funnel; sort as three lines of decreasing length; plus; close as an X

Pure white #FFFFFF everywhere outside the icons. At least 24 px of empty white
between neighbours. Nothing touches the cell edge. No text, no numbers, no labels,
no frames, no grid lines, no watermark, no drop shadows.
```

Лист 2 — собака, система, содержимое (8 × 4 = 32):

```text
Square 2048x2048 icon sheet on a pure flat white background #FFFFFF: 32 game
interface icons in a strict 8-column by 4-row grid of equal 256x256 cells. One
icon per cell, centered, about 70% of the cell, same line weight and same scale
in every cell.

STYLE: bold hand-drawn ink icons, dark warm brown #3D2E22, thick strokes, one warm
accent color only where noted (brass, terracotta, muted green). NO white anywhere
inside an icon — no highlights, no fills, no gloss. No gradients, no shadows, no
3D. Flat, two colors maximum. Readable at 56 px.

Row 1: male as a Mars symbol; female as a Venus symbol; puppy as a small dog head
       with big ears; teen as a taller dog head; adult as a full dog head; senior
       as a dog head with a slight beard; dna as a double helix; pedigree as a
       small tree of nodes
Row 2: shield with a check; medal on a ribbon; cup as a trophy; paw print;
       bone; stethoscope; pill capsule; syringe
Row 3: save as a floppy disk; load as an open folder with an arrow; sound as a
       speaker with waves; music as two notes; vibration as a phone with waves;
       language as a globe with a letter; accessibility as a person in a circle;
       info as an i in a circle
Row 4: gear; letter as a folded sheet; envelope; gift box with a ribbon;
       leash as a loop; collar as a ring with a tag; bowl; scales as a balance

Pure white #FFFFFF everywhere outside the icons. At least 24 px between
neighbours. Nothing touches the cell edge. No text, no numbers, no labels, no
frames, no grid lines, no watermark.

NOTE: the glyphs i, X, Z inside the info, close and sleep icons are part of the
icon itself and are expected; no other letters anywhere.
```

### Negative prompt (общий для обоих листов)

```text
white fill inside icons, white highlights, glass, transparent areas inside icons,
gradients, drop shadow, glow, 3D render, photorealism, photorealistic, thin hairline
strokes, colour photography, multiple colours, busy detail, text, letters, words,
numbers, labels, watermark, signature, frame, border, rounded card, grid lines,
overlapping icons, cropped icon, off-centre icon, varying icon size
```

### Что я сделаю с листами

Нарежу по сетке 8×4 и подпишу файлы **по позиции**, имена — как в игре
(`ui_ic_<имя>.png`). Перед нарезкой проверю: заполнены ли все 32 ячейки, нет ли
иконок, вылезших за границы, и не осталось ли белых заливок внутри (по доле
светлых пикселей внутри контура). Если какая-то ячейка пустая или содержит две
иконки — скажу номер, а не буду угадывать.

Старые 74 иконки не удаляю: новые лягут рядом, и я сверю, какие имена совпали.
Заменю только те, что реально используются в коде.

## 3. Иконка приложения и логотип

Иконка — единственный ассет, без которого приложение нельзя опубликовать.

```text
Square 1024x1024 mobile app icon, single centered subject: a calm adult German
Shepherd head in three-quarter view, warm sable and cream gouache painting, sitting
inside a soft cream paper circle with a thin brass ring, over a muted terracotta
background with subtle paper grain.

Composition: subject fills about 70% of the canvas, centered, with 15% empty margin
on all sides. Must stay readable and recognizable when scaled down to 48x48 px:
bold simple silhouette, strong value contrast between the dog head and the
background, no fine detail near the edges.

Style: warm hand-painted gouache and watercolor, visible brush texture, soft
rounded shapes, cozy children's-book illustration, warm earthy palette.

No text, no letters, no numbers, no logo, no watermark, no border frame, no
rounded-corner mask (the store applies it), no multiple variants, no realistic
photo, no 3D render, no harsh black outlines, no gradient mesh, no busy background.
```

Логотип — **3 отдельных файла**, не лист: у них разные пропорции.

```text
Horizontal logo lockup on a transparent-looking plain cream background: the word
"ПОМЁТ" set in a warm hand-drawn serif, dark ink brown, with a small brass paw
print to the left. Flat lettering, no perspective, no shadow, no outline, generous
letter spacing, readable at 200 px wide. No other text, no tagline, no frame.
```

Для вертикальной версии — то же, но `word stacked in two lines`. Для знака —
`just the brass paw print inside a thin ring, centered, no text`.

---

## 4. Прощальные письма (иллюстрация)

В игре письма показываются только текстом: панель «Письма» выводит строку
«Письма из семьи», а сюжетной картинки к ним нет. По арт-листу §3.7 это позиция 11
— «Письма на столе (эпилог)», и она же закрывает сцену прощания, когда семья
забирает щенка.

Нужен **один файл**, а не лист: он показывается целиком, поэтому сетка и
прозрачность не нужны. Важнее композиция: письма лежат в нижней половине, чтобы
верх оставался воздухом и текст интерфейса не спорил с рисунком.

```text
Warm painterly illustration for a cozy game: a wooden desk by a window in a kennel
house, seen from a slight angle. On the desk lie three opened handwritten letters,
one with a small brass paw-print seal, a worn leather collar with a brass tag, a
framed black-and-white paw photograph, a cup of tea going cold, dried flowers in a
small jar, and a folded cream envelope. Soft afternoon light falls from the window
on the left, dust motes in the air, a hint of green yard blurred outside the glass.

COMPOSITION: square 2048x2048. The letters and collar occupy the LOWER HALF, the
upper third stays calm and open — wall, window frame, soft light — so interface
text can sit there without fighting the picture. Nothing important within 120 px of
any edge.

STYLE: warm hand-painted gouache and watercolor, visible soft brush strokes, subtle
paper grain, muted cozy palette of cream, ochre, terracotta and faded green, gentle
outlines, soft diffuse light, no harsh shadows. Children's-book illustration,
Spiritfarer-like warmth. Quiet, tender, a little sad but not dark.

NO people, no hands, no dogs. No text on the letters — they are unreadable
handwriting without letters or words. No legible writing anywhere. No UI, no
frames, no watermark, no vignette, no border.
```

### Negative prompt

```text
legible text, letters, words, alphabet, handwriting that can be read, stamps, logos,
people, hands, dogs, puppies, cats, dark mood, horror, blood, harsh shadows, high
contrast, neon colors, photorealistic, 3D render, frame, border, vignette, watermark,
signature, busy background, objects cut off at the borders
```

### Если нужна вторая картинка — сама сцена прощания

Для момента, когда семья увозит щенка (арт-лист §3.7, позиция 6), тот же стиль,
но с людьми. Её я режу как обычный спрайт-лист на белом, поэтому формат другой:

```text
Square 2048x2048 scene on a pure flat white background #FFFFFF: a farewell moment
at a kennel gate — a young couple kneeling, the woman holding a small German
Shepherd puppy, the man with a leash and a folded blanket. Warm hand-painted
gouache, soft brush strokes, cream and ochre palette, gentle light from the left,
quiet tender mood. The figures occupy the lower two thirds, centered, with at least
80 px of empty white above and on both sides. No text, no letters, no logos, no
frames, no shadows cast on the white, no background scenery.
```

## 6. Аудио: музыка, эмбиент, SFX

Аудио генерируется текстовыми промтами в Suno / Udio / Stable Audio / ElevenLabs
SFX. Формат важен так же, как сетка для картинок: **на машине нет ffmpeg и
аудио-библиотек**, поэтому конвертировать нечем. Просите генератор сразу на
**OGG Vorbis**; если он умеет только WAV — присылайте WAV, я подниму как есть
(файлы будут тяжелее), а сожмём позже.

### Общие требования к файлам

| Параметр | Музыка | Эмбиент | SFX |
|---|---|---|---|
| Формат | OGG Vorbis q4 | OGG Vorbis q4 | OGG Vorbis q5 |
| Длина | 60–90 с, **бесшовный луп** | 30–60 с, бесшовный луп | 0.15–1.5 с |
| Каналы | стерео | стерео | моно |
| Уровень | −16 LUFS, пик −1.5 dBFS | −20 LUFS | пик −6 dBFS |
| Тишина по краям | нет | нет | **нет** (обрезать ведущую тишину) |
| Голос | без вокала и без «э-э» | без вокала | — |

Бесшовный луп — главное. Требуйте: «seamless loop, tail wraps to the start, no
fade-in, no fade-out, no build-up, steady texture». Если генератор добавляет
затухание в конце, луп щёлкнет через каждые 90 секунд.

### 4 трека по сезонам

Общая рамка (подставить сезон):

```text
Instrumental background music for a cozy kennel-management game. Calm, warm,
acoustic, no vocals, no drums, no percussion hits, no dramatic build-ups.
Soft felt piano, nylon guitar, warm strings, light woodwind, brushed texture.
Steady dynamics from start to end. Seamless loop, 80 seconds, tail wraps to the
start, no intro, no outro, no fade-in, no fade-out, no key change, no sudden
silence. Mix at -16 LUFS, true peak -1.5 dBFS. Stereo.

Season: {SEASON}
```

| Файл | `{SEASON}` |
|---|---|
| `season_spring` | `early spring morning: light, airy, gentle optimism, major key, 72 BPM, birdsong-like woodwind ornaments, fresh and quiet` |
| `season_summer` | `high summer afternoon: warm and lazy, slow 66 BPM, soft guitar and brushed strings, bees-and-sunlight feeling, contented` |
| `season_autumn` | `autumn evening: bittersweet, minor-major mix, 60 BPM, low strings and felt piano, falling-leaf warmth, nostalgic but safe` |
| `season_winter` | `winter at the stove: sparse, intimate, 56 BPM, piano with long reverb tail and soft low strings, quiet and still, a little sleepy` |

Плюс отдельный трек для меню:

```text
Instrumental title-screen music for a cozy kennel game. 75 seconds, seamless
loop, warm felt piano and soft strings, gentle and inviting, no vocals, no drums,
no build-up, steady from the first second. -16 LUFS, true peak -1.5 dBFS.
File name: menu.
```

### 4 эмбиента (шина Ambience)

```text
Seamless ambient loop for a cozy kennel game, no music, no voices, no sudden
events, steady texture, 40 seconds, tail wraps to the start, no fade-in or
fade-out. -20 LUFS, stereo.

Variation: {PLACE}
```

| Файл | `{PLACE}` |
|---|---|
| `yard` | `spring farmyard: distant birds, a light breeze in leaves, very far-off dog bark once or twice, wooden fence creak` |
| `house` | `inside a wooden farmhouse: clock ticking softly, fire crackling low, occasional wood creak, muffled outside wind` |
| `rain` | `rain on a wooden roof and window, steady medium rain, no thunder, cozy and muffled` |
| `snow` | `snowy winter day: soft wind, muffled silence, faint crunch of snow far away, no music` |

### 40 SFX

Список собран под реальные действия игры (ТЗ §10.2: лай, шаги, миска, дверь,
щенки, ветприборы, UI). Промт-шаблон:

```text
Single game sound effect, clean, close-miked, no music, no reverb wash, no voice.
Duration {LEN}. Mono. Peak -6 dBFS. No leading silence. Style: warm, naturalistic,
soft-edged, cozy game — not cartoonish, not harsh.

Sound: {DESC}
```

| № | Имя файла | `{DESC}` | `{LEN}` |
|---|---|---|---|
| 1 | `ui_click` | soft wooden button click | 0.12 s |
| 2 | `ui_back` | softer, lower wooden click for going back | 0.15 s |
| 3 | `ui_toggle` | small toggle switch, wooden | 0.18 s |
| 4 | `buy` | coins placed on a wooden counter, warm and light | 0.6 s |
| 5 | `deny` | short wooden knock, two dull taps, negative | 0.35 s |
| 6 | `day` | page turn plus a soft clock tick, end of day | 1.0 s |
| 7 | `heal` | clean medical cloth and a small metal instrument set down | 0.8 s |
| 8 | `train` | short whistle and a single clap, encouraging | 0.7 s |
| 9 | `show_perfect` | bright brass ring and a light crowd murmur | 1.2 s |
| 10 | `show_good` | single brass ring, softer | 1.0 s |
| 11 | `show_miss` | dull muted thud, no reward | 0.8 s |
| 12 | `dog_bark` | one clear German Shepherd bark, medium distance | 0.6 s |
| 13 | `dog_whine` | soft short whine, worried | 0.9 s |
| 14 | `dog_pant` | happy panting close to the mic | 1.2 s |
| 15 | `dog_eat` | dog eating dry food from a ceramic bowl | 1.5 s |
| 16 | `dog_drink` | dog lapping water from a metal bowl | 1.2 s |
| 17 | `dog_steps` | dog claws on wooden floor, four steps | 1.0 s |
| 18 | `dog_shake` | dog shaking off, ears flapping | 0.8 s |
| 19 | `puppy_whimper` | very small puppy whimper, high and soft | 0.7 s |
| 20 | `puppy_play` | two small puppies tumbling, soft scuffle | 1.4 s |
| 21 | `door_open` | wooden door opening with a light hinge creak | 1.0 s |
| 22 | `door_close` | wooden door closing, soft latch | 0.8 s |
| 23 | `gate_open` | metal gate latch and swing | 1.1 s |
| 24 | `bowl_fill` | dry kibble poured into a ceramic bowl | 1.0 s |
| 25 | `collar_clip` | metal buckle snapping shut on leather | 0.4 s |
| 26 | `leash_attach` | carabiner clipping onto a collar ring | 0.35 s |
| 27 | `brush_groom` | soft brush strokes through thick dog fur | 1.2 s |
| 28 | `water_pour` | water poured into a metal bowl | 1.3 s |
| 29 | `food_pour` | kibble poured into a sack, dry rustle | 1.1 s |
| 30 | `paper_letter` | thick paper unfolding | 1.0 s |
| 31 | `envelope_open` | paper envelope tearing open gently | 0.9 s |
| 32 | `pen_write` | fountain pen writing on paper, short | 1.2 s |
| 33 | `camera_shutter` | old film camera shutter, one shot | 0.3 s |
| 34 | `rain_start` | rain beginning on a wooden roof, short swell then steady | 1.5 s |
| 35 | `thunder_far` | distant thunder, low and soft, not scary | 2.0 s |
| 36 | `snow_step` | boot and paw steps in fresh snow | 1.0 s |
| 37 | `wind_gust` | short gust of wind through a yard | 1.4 s |
| 38 | `leaves_rustle` | dry leaves rustling, autumn | 1.2 s |
| 39 | `vet_heartbeat` | stethoscope heartbeat, calm and regular | 1.5 s |
| 40 | `vet_tool_metal` | small steel instrument picked up from a tray | 0.6 s |

### Куда класть

```
assets/audio/music/   menu.ogg, season_spring.ogg, season_summer.ogg,
                      season_autumn.ogg, season_winter.ogg
assets/audio/sfx/     <имя>.ogg  (40 файлов из таблицы)
assets/audio/ambience/ yard.ogg, house.ogg, rain.ogg, snow.ogg
```

Имена менять нельзя: код ищет их по этим строкам (`play_sfx("buy")`,
`play_music("season_autumn")`). Лишние файлы подхватываются без правок.

### Что я сделаю при получении

1. Проверю длительность, каналы и пики (клиппинг видно по сэмплам у 0 dBFS).
2. Проверю бесшовность лупа: стык конца и начала по разнице амплитуды — щелчок
   будет слышен, если разрыв больше, чем обычный шаг сигнала.
3. Обрежу ведущую тишину у SFX, если она есть: иначе звук отстаёт от нажатия.
4. Прогоню импорт в Godot и проверю, что `AudioService` видит файлы.

Эмбиент потребует небольшой доработки кода: метод `play_ambience()` в
`AudioService` пока не написан, шина есть.

## 7. Что мне понадобится на входе

Когда пришлёте файлы, я жду:

| Лист | Размер | Фон | Сетка |
|---|---|---|---|
| Фоны двора | 2048×2048 на файл | любой (фон и есть картинка) | нет, 8 отдельных файлов |
| Слои параллакса | 2048×2048 | **чисто-белый** | 4×3, ячейка 512 |
| Передний план | 2048×2048 | **чисто-белый** | 4 строки по горизонтали |
| VFX ×3 | 2048×2048 | **чисто-чёрный** | 6×4, ячейка 341 |
| Иконка | 1024×1024 | любой | нет |
| Логотип | по 3 файлам | **кремовый, без прозрачности не страшно** | нет |

Приёмка та же, что я делал для лиц и предметов: проверяю фон, число компонентов,
попадание в сетку и только потом режу. Если сетка «поедет» — скажу, какие ячейки
бракованные, до того как вы потратите попытки на перерисовку.
