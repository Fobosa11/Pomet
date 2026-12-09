# -*- coding: utf-8 -*-
"""Процедурные UI-ассеты: деревянная кнопка без текста, бумажный фон, виньетка."""
import io, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PROJ = r"C:\Users\user\Documents\deepseek-harness\default-workspace\Pomet"
ART = os.path.join(PROJ, "assets", "art")
rng = np.random.default_rng(11)


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def wood_button(w=256, h=136, radius=30):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    top = (243, 221, 175)
    bottom = (214, 170, 108)
    grad = Image.new("RGB", (w, h))
    px = grad.load()
    for y in range(h):
        c = lerp(top, bottom, y / max(1, h - 1))
        for x in range(w):
            px[x, y] = c
    # древесные волокна
    grain = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grain)
    for i in range(16):
        y = rng.integers(6, h - 6)
        amp = rng.normal(0, 1.6)
        pts = []
        for x in range(0, w + 8, 8):
            pts.append((x, y + amp * np.sin(x / rng.uniform(28, 60))))
        gd.line(pts, fill=(150, 108, 60, int(rng.integers(12, 30))), width=1)
    grad = Image.alpha_composite(grad.convert("RGBA"), grain)
    # зерно
    arr = np.array(grad).astype(np.float32)
    arr[:, :, :3] += rng.normal(0, 3.0, (h, w, 3))
    grad = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    mask = Image.new("L", (w * 2, h * 2), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w * 2 - 1, h * 2 - 1), radius=radius * 2, fill=255)
    mask = mask.resize((w, h), Image.LANCZOS)
    img.paste(grad, (0, 0), mask)

    # рамка: тёмный контур + светлая внутренняя подсветка
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((2, 2, w - 3, h - 3), radius=radius, outline=(107, 68, 35, 235), width=4)
    d.rounded_rectangle((7, 7, w - 8, h - 27), radius=radius - 5, outline=(253, 241, 210, 110), width=3)
    d.rounded_rectangle((6, 6, w - 7, h - 7), radius=radius - 4, outline=(138, 90, 47, 150), width=2)
    return img


def paper(size=512, base=(247, 236, 212)):
    a = np.ones((size, size, 3), dtype=np.float32) * np.array(base, dtype=np.float32)
    a += rng.normal(0, 6.5, (size, size, 1))
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for _ in range(90):
        x, y = rng.integers(0, size), rng.integers(0, size)
        ln = rng.integers(10, 70)
        ang = rng.normal(0, 0.5)
        c = tuple(int(v) for v in np.clip(np.array(base) + rng.normal(0, 12, 3), 0, 255))
        d.line([(x, y), (int(x + ln * np.cos(ang)), int(y + ln * np.sin(ang)))], fill=c, width=1)
    return Image.blend(im, im.filter(ImageFilter.GaussianBlur(0.7)), 0.55)


def vignette(size=(540, 960)):
    w, h = size
    y, x = np.ogrid[:h, :w]
    cx, cy = w / 2, h / 2
    dist = np.sqrt(((x - cx) / cx) ** 2 + ((y - cy) / cy) ** 2)
    alpha = np.clip((dist - 1.05) * 0.55, 0, 0.42) * 255
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, 0:3] = (72, 48, 26)
    rgba[:, :, 3] = alpha.astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def grabber(size=48):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((2, 2, size - 3, size - 3), fill=(201, 139, 51, 255), outline=(97, 61, 30, 255), width=3)
    d.ellipse((9, 9, size - 10, size - 10), fill=(232, 185, 116, 255), outline=(139, 90, 47, 200), width=2)
    d.ellipse((16, 14, size - 22, 24), fill=(255, 240, 206, 90))
    return img


os.makedirs(os.path.join(ART, "ui"), exist_ok=True)
wood_button().save(os.path.join(ART, "ui", "btn_wood.png"))
paper().save(os.path.join(ART, "ui", "paper_bg.png"))
vignette().save(os.path.join(ART, "ui", "vignette.png"))
grabber().save(os.path.join(ART, "ui", "slider_grabber.png"))
print("ok", [f for f in os.listdir(os.path.join(ART, "ui")) if f.endswith(".png")])
