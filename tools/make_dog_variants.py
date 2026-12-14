"""Генерация вариантов спрайтов собак: окрас × шерсть × состояние.

Собаки в игре различаются тремя локусами фенотипа (A, L, S) и состоянием.
Рисовать каждый вариант вручную не нужно: базовый силуэт перекрашивается,
длинная шерсть добавляется расширением альфы, состояние — тоном.

Запуск: python tools/make_dog_variants.py
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import os

BASE = os.path.join('assets', 'art', 'dogs')
STAGES = ['puppy', 'teen', 'adult', 'senior']
COATS = ['tan', 'sable', 'black', 'cream']
STATES = ['', 'sick', 'happy']


def load(name: str) -> Image.Image:
    return Image.open(os.path.join(BASE, name)).convert('RGBA')


def save(img: Image.Image, name: str) -> None:
    img.save(os.path.join(BASE, name))


def _rgb(img: Image.Image):
    a = np.asarray(img).astype(np.float32)
    return a[:, :, :3], a[:, :, 3:4]


def _finish(rgb, alpha) -> Image.Image:
    out = np.concatenate([np.clip(rgb, 0, 255), alpha], axis=2).astype(np.uint8)
    return Image.fromarray(out, 'RGBA')


def _luma(rgb):
    return 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]


def recolor_black(img: Image.Image, strength: float = 0.84) -> Image.Image:
    """Чёрный окрас: почти чёрная шерсть с тёплым подпалом на светлых участках."""
    rgb, alpha = _rgb(img)
    lum = _luma(rgb)[..., None]
    body = lum * 0.26
    saddle = np.concatenate([lum * 0.30, lum * 0.24, lum * 0.18], axis=2)
    target = np.where(lum > 135, saddle, body)
    rgb2 = rgb * (1 - strength) + target * strength
    # Глаза и нос не должны «проваливаться» в чёрное.
    deep = lum < 45
    rgb2 = np.where(deep, rgb * 0.55 + 12, rgb2)
    return _finish(rgb2, alpha)


def recolor_sable(img: Image.Image) -> Image.Image:
    """Зонарный: серо-бурый, холоднее чепрачного, с тёмными кончиками."""
    rgb, alpha = _rgb(img)
    lum = _luma(rgb)[..., None]
    grey = np.concatenate([lum * 0.96, lum * 0.94, lum * 0.90], axis=2)
    rgb2 = rgb * 0.45 + grey * 0.55
    # Тёмные кончики волоса — характерная зонарность.
    rgb2 = np.where(lum > 150, rgb2 * 0.88, rgb2)
    return _finish(rgb2, alpha)


def recolor_cream(img: Image.Image) -> Image.Image:
    rgb, alpha = _rgb(img)
    lum = _luma(rgb)
    pale = np.stack([lum * 0.98 + 35, lum * 0.93 + 28, lum * 0.82 + 18], axis=2)
    mask = (lum > 55)[..., None]
    rgb2 = np.where(mask, rgb * 0.25 + pale * 0.75, rgb * 0.7 + pale * 0.3)
    return _finish(rgb2, alpha)


def make_longhair(img: Image.Image) -> Image.Image:
    """Длинная шерсть: расширяем силуэт, добавляем неровную бахрому.

    Простое размытие альфы почти не читается в мелком масштабе, поэтому
    кромка делается из нескольких смещённых копий: получается рваный
    пушистый контур, который видно даже в списке собак.
    """
    rgb, alpha = _rgb(img)
    alpha_img = Image.fromarray(np.asarray(img)[:, :, 3])
    original = np.asarray(alpha_img).astype(np.float32)

    # Неровная бахрома: круги радиусом ~9 px по контуру через каждые ~7 px.
    mask_img = alpha_img.point(lambda v: 255 if v > 110 else 0)
    edge = np.asarray(mask_img.filter(ImageFilter.FIND_EDGES)).astype(np.float32)
    ys, xs = np.nonzero(edge > 60)
    canvas = np.zeros(alpha_img.size[::-1], dtype=np.float32)
    h, w = canvas.shape
    r = 9
    for y, x in zip(ys[::7], xs[::7]):
        y0, y1 = max(0, y - r), min(h, y + r + 1)
        x0, x1 = max(0, x - r), min(w, x + r + 1)
        yy, xx = np.ogrid[y0 - y:y1 - y, x0 - x:x1 - x]
        blob = np.clip(1.0 - (yy * yy + xx * xx) / float(r * r), 0.0, 1.0) * 255.0
        np.maximum(canvas[y0:y1, x0:x1], blob, out=canvas[y0:y1, x0:x1])
    canvas_img = Image.fromarray(canvas.astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.4))
    fur = np.maximum(original, np.asarray(canvas_img).astype(np.float32) * 0.9)
    # общий контур чуть шире — шерсть добавляет объём
    grown = np.asarray(alpha_img.filter(ImageFilter.MaxFilter(5))).astype(np.float32)
    fur = np.maximum(fur, grown * 0.55)

    edge_gain = np.clip(fur - original, 0, 255) / 255.0
    blur = np.asarray(img.filter(ImageFilter.GaussianBlur(1.6))).astype(np.float32)[:, :, :3]
    rgb2 = rgb * (1 - edge_gain[..., None] * 0.30)
    fill = (fur > original + 3)[..., None]
    rgb2 = np.where(fill, blur * 0.92, rgb2)
    return _finish(rgb2, np.clip(fur, 0, 255)[..., None])


def state_sick(img: Image.Image) -> Image.Image:
    """Болезнь: приглушённые, чуть серые тона."""
    rgb, alpha = _rgb(img)
    lum = _luma(rgb)[..., None]
    grey = np.concatenate([lum, lum, lum], axis=2)
    rgb2 = rgb * 0.45 + grey * 0.55
    rgb2[:, :, 1] *= 0.95
    rgb2[:, :, 2] *= 0.95
    return _finish(rgb2, alpha)


def state_anxious(img: Image.Image) -> Image.Image:
    """Тревога: холоднее и темнее, будто собака в напряжении."""
    rgb, alpha = _rgb(img)
    rgb2 = rgb * 0.94
    rgb2[:, :, 0] *= 0.93
    rgb2[:, :, 2] *= 1.04
    return _finish(rgb2, alpha)


def state_happy(img: Image.Image) -> Image.Image:
    """Хорошее настроение: чуть теплее и светлее."""
    rgb, alpha = _rgb(img)
    rgb2 = rgb * 1.05
    rgb2[:, :, 0] *= 1.03
    rgb2[:, :, 2] *= 0.98
    return _finish(rgb2, alpha)


def main() -> None:
    painted = {
        'tan': lambda im: im,
        'sable': recolor_sable,
        'black': recolor_black,
        'cream': recolor_cream,
    }
    for stage in STAGES:
        source = load('dog_%s.png' % stage)
        for coat, paint in painted.items():
            plain = paint(source)
            save(plain, 'dog_%s_%s.png' % (stage, coat))
            longhair = make_longhair(plain)
            save(longhair, 'dog_%s_%s_long.png' % (stage, coat))
            for state, apply in (('sick', state_sick), ('happy', state_happy), ('anxious', state_anxious)):
                save(apply(plain), 'dog_%s_%s_%s.png' % (stage, coat, state))
                save(apply(longhair), 'dog_%s_%s_long_%s.png' % (stage, coat, state))

    stand = load('dog_stand.png')
    for coat, paint in painted.items():
        save(paint(stand), 'dog_stand_%s.png' % coat)
        save(make_longhair(paint(stand)), 'dog_stand_%s_long.png' % coat)
    print('variants ready in', BASE)


if __name__ == '__main__':
    main()
