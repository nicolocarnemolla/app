"""Prepara le tile del bioma dalle PNG 32x32 generate (pacchetto crypt_dungeon_tiles_32px).

Le tile originali hanno un bordo trasparente e un contorno scuro: ripetute sulla mappa
formerebbero una griglia. Si tiene solo l'interno (26x26) e lo si riporta a 32x32 con
nearest neighbor. I pavimenti vengono scuriti e portati alla stessa luminosità media.

Uso: python3 tools/tiles/prepare_tiles.py <cartella_png_originali> assets/tiles/crypt
"""
import os
import sys

from PIL import Image, ImageEnhance, ImageStat

INNER = (3, 3, 29, 29)  # interno senza bordo e contorno

# nome finale -> (file sorgente, trattamento)
TILES = {
    "floor_a": ("01_floor_stone.png", "floor"),
    "floor_b": ("08_floor_worn.png", "floor"),
    "floor_moss": ("03_floor_moss.png", "floor"),
    "floor_cracked": ("04_floor_cracked.png", "floor"),
    "floor_feature": ("07_floor_ornament.png", "floor"),
    "wall_face_a": ("09_wall_straight.png", "inner"),
    "wall_face_b": ("14_wall_brick_a.png", "inner"),
    "wall_face_c": ("15_wall_brick_b.png", "inner"),
    "wall_face_moss": ("16_wall_moss.png", "inner"),
    "wall_top": ("02_floor_dark.png", "wall_top"),
    "pillar_a": ("33_column_a.png", "inner"),
    "pillar_b": ("34_column_b.png", "inner"),
    "door_closed": ("18_gate_iron.png", "inner"),
    "door_open": ("20_arch_dark.png", "inner"),
}


def inner(img: Image.Image) -> Image.Image:
    return img.crop(INNER).resize((32, 32), Image.NEAREST).convert("RGBA")


# Luminosità media e contrasto dei pavimenti: scuri e uniformi, così i personaggi restano leggibili.
FLOOR_MEAN = 62.0
FLOOR_CONTRAST = 0.7


def floor(img: Image.Image) -> Image.Image:
    out = ImageEnhance.Contrast(inner(img)).enhance(FLOOR_CONTRAST)
    mean = ImageStat.Stat(out.convert("L")).mean[0]
    return ImageEnhance.Brightness(out).enhance(FLOOR_MEAN / mean)


def main() -> None:
    src, dst = sys.argv[1], sys.argv[2]
    os.makedirs(dst, exist_ok=True)
    for name, (file, mode) in TILES.items():
        img = Image.open(os.path.join(src, file)).convert("RGBA")
        if mode == "inner":
            out = inner(img)
        elif mode == "floor":
            out = floor(img)
        elif mode == "wall_top":
            # Sommità dei muri: pietra scura e poco contrastata, si legge come massa piena.
            out = ImageEnhance.Contrast(ImageEnhance.Brightness(inner(img)).enhance(0.55)).enhance(0.8)
        else:
            out = img
        alpha = out.getchannel("A")
        if mode != "copy":
            out.putalpha(alpha.point(lambda _v: 255))
        out.save(os.path.join(dst, name + ".png"))
        print(name)


if __name__ == "__main__":
    main()
