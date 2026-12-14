"""Контрольные листы: 8 фонов двора и 12 эффектов по кадрам."""
import glob
import os

from PIL import Image, ImageDraw

THUMB_W, THUMB_H = 320, 284  # 9:8
PAD, LABEL = 12, 22
COLS = 4

# --- фоны ---
files = sorted(glob.glob('assets/art/env/bg_yard_*.png'))
rows = (len(files) + COLS - 1) // COLS
W = COLS * (THUMB_W + PAD) + PAD
H = rows * (THUMB_H + LABEL + PAD) + PAD
sheet = Image.new('RGB', (W, H), (243, 235, 216))
draw = ImageDraw.Draw(sheet)
for i, path in enumerate(files):
    col, row = i % COLS, i // COLS
    x = PAD + col * (THUMB_W + PAD)
    y = PAD + row * (THUMB_H + LABEL + PAD)
    im = Image.open(path).convert('RGB').resize((THUMB_W, THUMB_H), Image.LANCZOS)
    sheet.paste(im, (x, y))
    draw.text((x + 4, y + THUMB_H + 4),
              os.path.basename(path)[:-4].replace('bg_yard_', ''), fill=(61, 46, 34))
sheet.save('docs/screenshots/backgrounds_contact_sheet.png')
print('фоны:', sheet.size, len(files))

# --- VFX ---
effects = ['dust', 'hearts', 'sparks', 'confetti', 'mud', 'water',
           'fur', 'snow', 'flies', 'sleep', 'exclamation', 'question']
CELL = 96
vW = 1 * PAD + 150 + 6 * (CELL + 4)
vH = PAD + len(effects) * (CELL + 6)
vsheet = Image.new('RGB', (vW, vH), (38, 38, 38))
vdraw = ImageDraw.Draw(vsheet)
vdraw.text((PAD, 2), 'эффект -> кадры 1..6', fill=(240, 230, 210))
for i, effect in enumerate(effects):
    y = PAD + 18 + i * (CELL + 6)
    vdraw.text((PAD, y + CELL // 2 - 6), effect, fill=(240, 230, 210))
    for n in range(1, 7):
        path = 'assets/art/vfx/vfx_%s_%02d.png' % (effect, n)
        x = PAD + 150 + (n - 1) * (CELL + 4)
        if not os.path.exists(path):
            continue
        frame = Image.open(path).convert('RGBA').resize((CELL, CELL), Image.LANCZOS)
        vsheet.paste(frame, (x, y), frame)
vsheet.save('docs/screenshots/vfx_contact_sheet.png')
print('эффекты:', vsheet.size)

# --- передний план: полосы на шахматке, чтобы видеть прозрачность ---
fronts = sorted(glob.glob('assets/art/env/front_*.png'))
if fronts:
    FW = 820
    fH = sum(int(FW * Image.open(p).height / Image.open(p).width) + 26 for p in fronts) + PAD
    fsheet = Image.new('RGB', (FW + 2 * PAD, fH), (243, 235, 216))
    fdraw = ImageDraw.Draw(fsheet)
    y = PAD
    for path in fronts:
        im = Image.open(path).convert('RGBA')
        h = int(FW * im.height / im.width)
        im = im.resize((FW, h), Image.LANCZOS)
        # шахматка
        for cy in range(0, h, 16):
            for cx in range(0, FW, 16):
                if ((cx // 16) + (cy // 16)) % 2 == 0:
                    fdraw.rectangle([PAD + cx, y + cy, PAD + cx + 15, y + cy + 15],
                                    fill=(205, 195, 178))
        fsheet.paste(im, (PAD, y), im)
        fdraw.text((PAD + 4, y + h + 4),
                   os.path.basename(path)[:-4].replace('front_', 'передний план: '),
                   fill=(61, 46, 34))
        y += h + 26
    fsheet.save('docs/screenshots/front_contact_sheet.png')
    print('передний план:', fsheet.size)
