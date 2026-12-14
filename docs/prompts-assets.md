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
