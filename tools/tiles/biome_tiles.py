#!/usr/bin/env python3
"""Genera i tile provvisori dei biomi 2-5 ricolorando quelli delle Cripte.
Ogni bioma ha una mappa di colori: la luminosita' del tile originale viene rimappata su un gradiente
(ombra -> luce) e il muschio originale (pixel verdastri) su un colore d'accento.
Uso: python3 tools/tiles/biome_tiles.py   (dalla radice del progetto)
Per usare tile disegnate a mano basta sostituire le PNG in assets/tiles/<bioma>/."""
import colorsys
import os

from PIL import Image

SRC = "assets/tiles/crypt"
BIOMES = {
    # nome: (ombra, luce, accento, saturazione mantenuta del colore originale)
    "forest": ((18, 26, 16), (88, 104, 66), (70, 120, 45), 0.15),
    "mines": ((26, 18, 14), (112, 84, 64), (230, 110, 30), 0.1),
    "swamp": ((12, 22, 22), (72, 94, 84), (95, 140, 60), 0.15),
    "tower": ((16, 10, 20), (96, 78, 100), (170, 40, 50), 0.1),
}


def lerp(a: tuple, b: tuple, t: float) -> tuple:
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def recolor(img: Image.Image, dark: tuple, light: tuple, accent: tuple, keep: float) -> Image.Image:
    img = img.convert("RGBA")
    out = Image.new("RGBA", img.size)
    src = img.load()
    dst = out.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = src[x, y]
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            mossy = 0.18 < h < 0.45 and s > 0.18
            base = lerp(dark, light, min(1.0, l * 1.6))
            if mossy:
                base = lerp(base, lerp((0, 0, 0), accent, min(1.0, l * 2.2)), 0.85)
            mixed = tuple(int(base[i] * (1 - keep) + (r, g, b)[i] * keep) for i in range(3))
            dst[x, y] = (*mixed, a)
    return out


def main() -> None:
    for biome, (dark, light, accent, keep) in BIOMES.items():
        target = os.path.join("assets/tiles", biome)
        os.makedirs(target, exist_ok=True)
        for name in sorted(os.listdir(SRC)):
            if not name.endswith(".png"):
                continue
            img = Image.open(os.path.join(SRC, name))
            recolor(img, dark, light, accent, keep).save(os.path.join(target, name))
        print("scritto", target)


if __name__ == "__main__":
    main()
