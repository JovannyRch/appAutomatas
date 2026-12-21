"""Gráficos de Google Play para Autómatas.

Uso: python3 tool/make_store_assets.py <carpeta_con_capturas>
La carpeta debe tener las capturas crudas de 1080x1920 (1_home.png, ...).
Escribe en tool/store/: feature_graphic.png (1024x500), icon_512.png y
screenshot_N.png (1080x1920) con un título sobre el degradado de la marca.
"""

import shutil
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_icon import BLUE_BOTTOM, BLUE_TOP, glyph  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "tool/store"
FONTS = Path.home() / "development/flutter/bin/cache/artifacts/material_fonts"
BOLD = str(FONTS / "Roboto-Bold.ttf")
REGULAR = str(FONTS / "Roboto-Regular.ttf")

SCREENS = [
    ("1_home", "Escribe una expresión regular", "y obtén su autómata mínimo"),
    ("2_results", "Diagrama, resumen y tabla", "del AFD mínimo"),
    ("3_steps", "Cada paso, explicado", "de AFN-ε a AFD mínimo"),
    ("5_sim_end", "Simula cadenas", "símbolo por símbolo"),
    ("6_builder", "Convierte tus propios autómatas", "AFD, AFN o AFN-ε"),
]


def gradient(w: int, h: int) -> Image.Image:
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        d.line((0, y, w, y), fill=tuple(round(a + (b - a) * t) for a, b in zip(BLUE_TOP, BLUE_BOTTOM)))
    return img


def rounded(im: Image.Image, radius: int) -> Image.Image:
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.width - 1, im.height - 1), radius, fill=255)
    out = im.convert("RGBA")
    out.putalpha(mask)
    return out


def centered(d: ImageDraw.ImageDraw, y: int, text: str, font, fill, width: int) -> None:
    w = d.textlength(text, font=font)
    d.text(((width - w) / 2, y), text, font=font, fill=fill)


def screenshot(src: Path, title: str, subtitle: str) -> Image.Image:
    W, H = 1080, 1920
    canvas = gradient(W, H).convert("RGBA")
    d = ImageDraw.Draw(canvas)
    centered(d, 150, title, ImageFont.truetype(BOLD, 62), "white", W)
    centered(d, 238, subtitle, ImageFont.truetype(REGULAR, 44), (225, 235, 255), W)

    shot = Image.open(src).convert("RGB")
    sw = 860
    shot = shot.resize((sw, round(shot.height * sw / shot.width)), Image.LANCZOS)
    x, y = (W - sw) // 2, 360
    # Marco tipo teléfono: borde oscuro y esquinas redondeadas.
    bezel = 16
    frame = Image.new("RGBA", (sw + 2 * bezel, shot.height + 2 * bezel), (17, 17, 17, 255))
    frame = rounded(frame, 64)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (x - bezel, y - bezel + 24, x + sw + bezel, y + shot.height + bezel + 24), 64, fill=(10, 30, 90, 110)
    )
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(28)))
    canvas.alpha_composite(frame, (x - bezel, y - bezel))
    canvas.alpha_composite(rounded(shot, 50), (x, y))
    return canvas.convert("RGB")


def feature_graphic() -> Image.Image:
    W, H = 1024, 500
    canvas = gradient(W, H).convert("RGBA")
    g = glyph(560)
    canvas.alpha_composite(g, (W - 560 + 40, (H - 560) // 2))
    d = ImageDraw.Draw(canvas)
    d.text((64, 150), "Autómatas", font=ImageFont.truetype(BOLD, 92), fill="white")
    sub = ImageFont.truetype(REGULAR, 36)
    d.text((68, 268), "De expresión regular", font=sub, fill=(225, 235, 255))
    d.text((68, 314), "a AFD mínimo, paso a paso", font=sub, fill=(225, 235, 255))
    return canvas.convert("RGB")


def main() -> None:
    src = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    feature_graphic().save(OUT / "feature_graphic.png")
    shutil.copy(ROOT / "tool/icon/play_store_512.png", OUT / "icon_512.png")
    for i, (name, title, subtitle) in enumerate(SCREENS, 1):
        screenshot(src / f"{name}.png", title, subtitle).save(OUT / f"screenshot_{i}.png")


if __name__ == "__main__":
    main()
