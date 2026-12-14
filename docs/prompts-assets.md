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

### Слои для параллакса (по желанию, после фонов)

ТЗ §2 просит 2–3 слоя. Если нужен настоящий параллакс, второй заход — объекты
среднего и переднего плана отдельно, на **чистом белом**, чтобы я вырезал их по
белизне:

```text
Square 2048x2048 object sheet on a pure flat white background #FFFFFF: separate
kennel-yard objects for a parallax midground layer, arranged in a strict 4-column
by 3-row grid of equal 512x512 cells, one object per cell, centered, same scale in
every cell, three-quarter front view, no ground, no shadows on the background.

Row 1: wooden kennel with open wire door
Row 2: stone well with a wooden roof
Row 3: wooden fence section with a gate
Row 4: birch tree, full crown

Pure white everywhere else. No texture, no gradients, no vignette. At least 60 px
of empty white between objects. Nothing touches the cell edge.
Style: warm gouache and watercolor, soft edges, muted cozy palette, matching the
kennel-yard background.
No text, no numbers, no labels, no frames, no grid lines, no dogs, no people.
```

Передний план отдельным листом (трава/снег/листья по сезону), тоже на белом:

```text
Square 2048x2048 sheet on pure flat white background #FFFFFF: four separate
foreground ground strips for a cozy kennel yard, one per row, each strip spanning
the full width of its cell and 300 px tall, aligned to the bottom of the cell.
Row 1: fresh summer grass with small daisies
Row 2: autumn grass with fallen terracotta leaves
Row 3: snow drift with a few dry twigs
Row 4: spring grass with tiny puddles and blossom petals
Style: warm gouache, soft brush strokes. Pure white above each strip.
No text, no shadows, no frames, no dogs, no people.
```

---

## 2. VFX (11 эффектов)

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

## 4. Что мне понадобится на входе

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
