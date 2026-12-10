"""Genera el ícono de Autómatas: dos estados blancos sobre azul.

Flecha de inicio → estado → estado final (doble círculo), el símbolo
mínimo de un autómata.

Misma identidad que BoolLab (JovaSoft): glifo blanco sobre el degradado
azul #488CF8 → #2563EB.

Uso: python3 tool/make_icon.py
Produce los íconos de Android (heredados, adaptativos y monocromo), el
ícono de 512 px para Google Play y el de 1024 px (sin transparencia) que
flutter_launcher_icons usa para iOS, en tool/icon/.
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
OUT = ROOT / "tool/icon"

BLUE_TOP = (72, 140, 248)  # un poco más claro que #3b82f6
BLUE_BOTTOM = (37, 99, 235)  # #2563eb
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)
SS = 4  # sobremuestreo para bordes suaves


def glyph(size: int) -> Image.Image:
    """Diagrama en un lienzo de 108 unidades (el del ícono adaptativo).

    Todo queda dentro del círculo seguro de 66 unidades de diámetro.
    """
    big = size * SS
    u = big / 108
    img = Image.new("RGBA", (big, big), CLEAR)
    d = ImageDraw.Draw(img)
    stroke = 3.0

    def ring(cx, cy, r, w=stroke):
        d.ellipse(((cx - r) * u, (cy - r) * u, (cx + r) * u, (cy + r) * u), fill=WHITE)
        d.ellipse(
            ((cx - r + w) * u, (cy - r + w) * u, (cx + r - w) * u, (cy + r - w) * u),
            fill=CLEAR,
        )

    def line(x1, y1, x2, y2):
        d.line((x1 * u, y1 * u, x2 * u, y2 * u), fill=WHITE, width=round(stroke * u))
        for x, y in ((x1, y1), (x2, y2)):
            r = stroke / 2
            d.ellipse(((x - r) * u, (y - r) * u, (x + r) * u, (y + r) * u), fill=WHITE)

    def head(tx, ty, angle, length=9.5, spread=0.5):
        pts = [(tx * u, ty * u)]
        for s in (-spread, spread):
            pts.append(
                (
                    (tx - length * math.cos(angle + s)) * u,
                    (ty - length * math.sin(angle + s)) * u,
                )
            )
        d.polygon(pts, fill=WHITE)

    # Composición centrada en (54, 54), dentro del círculo seguro (21..87).
    y = 54
    q0, q1 = (39.5, y), (70.5, y)
    r = 11.0
    w = 3.0
    # Flecha de inicio hacia q0.
    line(22.5, y, q0[0] - r - 4.6, y)
    head(q0[0] - r - 0.6, y, 0, length=6.0, spread=0.55)
    # Estado inicial q0.
    ring(*q0, r, w=w)
    # Transición q0 → q1 (arranca dentro del anillo para no dejar bulto).
    line(q0[0] + r - w / 2, y, q1[0] - r - 4.6, y)
    head(q1[0] - r - 0.6, y, 0, length=6.0, spread=0.55)
    # Estado final q1: doble círculo con hueco y centro abiertos.
    ring(*q1, r, w=w)
    ring(*q1, r - w - 1.8, w=2.2)

    return img.resize((size, size), Image.LANCZOS)


def background(size: int) -> Image.Image:
    img = Image.new("RGBA", (size, size))
    d = ImageDraw.Draw(img)
    for y in range(size):
        t = y / max(1, size - 1)
        color = tuple(round(a + (b - a) * t) for a, b in zip(BLUE_TOP, BLUE_BOTTOM))
        d.line((0, y, size, y), fill=color + (255,))
    return img


def full_icon(size: int, rounded: bool) -> Image.Image:
    """Ícono completo: muestra la zona visible (72 de 108 unidades)."""
    canvas = size * 108 // 72
    fg = glyph(canvas)
    offset = (canvas - size) // 2
    icon = background(size)
    icon.alpha_composite(fg.crop((offset, offset, offset + size, offset + size)))
    if not rounded:
        return icon
    mask = Image.new("L", (size * SS, size * SS), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size * SS - 1, size * SS - 1), radius=size * SS * 0.22, fill=255
    )
    icon.putalpha(mask.resize((size, size), Image.LANCZOS))
    return icon


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, scale in densities.items():
        folder = RES / f"mipmap-{name}"
        folder.mkdir(exist_ok=True)
        full_icon(round(48 * scale), rounded=True).save(folder / "ic_launcher.png")
        glyph(round(108 * scale)).save(folder / "ic_launcher_foreground.png")

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n"
    )
    (RES / "drawable").mkdir(exist_ok=True)
    (RES / "drawable/ic_launcher_background.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<shape xmlns:android="http://schemas.android.com/apk/res/android">\n'
        "    <gradient\n"
        '        android:angle="270"\n'
        '        android:startColor="#488CF8"\n'
        '        android:endColor="#2563EB" />\n'
        "</shape>\n"
    )

    full_icon(512, rounded=False).save(OUT / "play_store_512.png")
    full_icon(1024, rounded=False).convert("RGB").save(OUT / "app_store_1024.png")
    full_icon(1024, rounded=True).save(OUT / "preview_1024.png")
    preview = Image.new("RGBA", (760, 200), (245, 245, 245, 255))
    x = 20
    for s in (192, 144, 96, 72, 48):
        preview.alpha_composite(full_icon(s, rounded=True), (x, (200 - s) // 2))
        x += s + 24
    preview.save(OUT / "preview_sizes.png")


if __name__ == "__main__":
    main()
