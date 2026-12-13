#!/usr/bin/env python3
"""Compone uno spritesheet LPC standard (832x1344: 13 colonne x 21 righe di 64 px)
a partire dai livelli per-animazione dello Universal LPC Spritesheet Character Generator
(cartella spritesheets/ del repository LiberatedPixelCup).

Uso: python3 compose_lpc.py <cartella_raw> <ricetta.json> <output.png>

La ricetta elenca i livelli dal piu' arretrato al piu' avanzato:
  {"layers": [{"path": "body/bodies/male", "file": "{anim}.png"}, ...],
   "overlays": [{"output": "...", "layers": [...]}]}  # facoltativo: livelli 'oversize' (192 px)
Opzioni per livello: multiply, colorize, only, frame + source_anim, file.
"""
import json
import os
import sys

from PIL import Image

FRAME = 64
COLUMNS = 13
# Riga di partenza di ogni animazione nel layout standard (su, sinistra, giu', destra).
ROWS = {"spellcast": 0, "thrust": 4, "walk": 8, "slash": 12, "shoot": 16, "hurt": 20}
TOTAL_ROWS = 21


def load_layer(raw_dir: str, layer: dict, anim: str):
    rel = os.path.join(layer["path"], layer.get("file", "{anim}.png").format(anim=anim))
    path = os.path.join(raw_dir, rel)
    if not os.path.exists(path):
        return None
    img = Image.open(path).convert("RGBA")
    tint = layer.get("multiply")
    if tint:
        img = multiply(img, tuple(tint))
    if layer.get("colorize"):
        img = colorize(img, tuple(layer["colorize"]))
    return img


def colorize(img: Image.Image, rgb: tuple) -> Image.Image:
    """Ricolora in base alla luminosita' (per cambiare tinta a capi gia' colorati, es. il cappello del mago)."""
    r, g, b, a = img.split()
    lum = Image.merge("RGB", (r, g, b)).convert("L")
    chans = [lum.point(lambda v, c=c: min(255, v * c * 2 // 255)) for c in rgb]
    return Image.merge("RGBA", (*chans, a))


def multiply(img: Image.Image, rgb: tuple) -> Image.Image:
    """Ricolora moltiplicando i canali (per tingere mantelli, capelli, ecc.)."""
    r, g, b, a = img.split()
    r = r.point(lambda v: v * rgb[0] // 255)
    g = g.point(lambda v: v * rgb[1] // 255)
    b = b.point(lambda v: v * rgb[2] // 255)
    return Image.merge("RGBA", (r, g, b, a))


def compose(raw_dir: str, recipe: dict) -> Image.Image:
    sheet = Image.new("RGBA", (COLUMNS * FRAME, TOTAL_ROWS * FRAME), (0, 0, 0, 0))
    for anim, row in ROWS.items():
        for layer in recipe["layers"]:
            if "only" in layer and anim not in layer["only"]:
                continue
            if "frame" in layer:
                # Riusa un singolo frame (es. l'arco a riposo dalla prima colonna di shoot) per tutti i frame.
                src = load_layer(raw_dir, layer, layer.get("source_anim", anim))
                if src is None:
                    continue
                columns = {"spellcast": 7, "thrust": 8, "walk": 9, "slash": 6, "shoot": 13, "hurt": 6}[anim]
                rows = 1 if anim == "hurt" else 4
                img = Image.new("RGBA", (columns * FRAME, rows * FRAME), (0, 0, 0, 0))
                for r in range(rows):
                    cell = src.crop((layer["frame"] * FRAME, r * FRAME, (layer["frame"] + 1) * FRAME, (r + 1) * FRAME))
                    for c in range(columns):
                        img.alpha_composite(cell, (c * FRAME, r * FRAME))
            else:
                img = load_layer(raw_dir, layer, anim)
            if img is None:
                continue
            w = min(img.width, COLUMNS * FRAME)
            h = min(img.height, (TOTAL_ROWS - row) * FRAME)
            part = img.crop((0, 0, w, h))
            sheet.alpha_composite(part, (0, row * FRAME))
    return sheet


def compose_overlay(raw_dir: str, overlay: dict) -> Image.Image:
    base = None
    for layer in overlay["layers"]:
        path = os.path.join(raw_dir, layer["path"])
        img = Image.open(path).convert("RGBA")
        if layer.get("multiply"):
            img = multiply(img, tuple(layer["multiply"]))
        base = img if base is None else Image.alpha_composite(base, img)
    return base


def main() -> None:
    raw_dir, recipe_path, out = sys.argv[1], sys.argv[2], sys.argv[3]
    with open(recipe_path, encoding="utf-8") as f:
        recipe = json.load(f)
    compose(raw_dir, recipe).save(out)
    print("scritto", out)
    for overlay in recipe.get("overlays", []):
        target = os.path.join(os.path.dirname(out), overlay["output"])
        compose_overlay(raw_dir, overlay).save(target)
        print("scritto", target)


if __name__ == "__main__":
    main()
