#!/usr/bin/env bash
# Scarica dal repository dello Universal LPC Spritesheet Character Generator i livelli
# usati dalle ricette *.json di questa cartella, più CREDITS.csv con gli autori.
# Uso: tools/lpc/download_lpc.sh <cartella_raw>
set -euo pipefail
RAW="${1:?cartella di destinazione}"
BASE=https://raw.githubusercontent.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator/master
mkdir -p "$RAW"
curl -sSf -o "$RAW/CREDITS.csv" "$BASE/CREDITS.csv"
DIR="$(cd "$(dirname "$0")" && pwd)"
python3 - "$DIR" "$RAW" "$BASE" <<'PY'
import json, os, subprocess, sys, glob
d, raw, base = sys.argv[1:4]
anims = ["spellcast", "thrust", "walk", "slash", "shoot", "hurt"]
paths = set()
for recipe in glob.glob(os.path.join(d, "*.json")):
    r = json.load(open(recipe, encoding="utf-8"))
    for layer in r["layers"]:
        for a in anims:
            paths.add(os.path.join(layer["path"], layer.get("file", "{anim}.png").format(anim=a)))
    for ov in r.get("overlays", []):
        for layer in ov["layers"]:
            paths.add(layer["path"])
for p in sorted(paths):
    target = os.path.join(raw, p)
    if os.path.exists(target):
        continue
    os.makedirs(os.path.dirname(target), exist_ok=True)
    ok = subprocess.run(["curl", "-sf", "-o", target, f"{base}/spritesheets/{p}"]).returncode == 0
    print(("ok   " if ok else "--   ") + p)  # "--" = animazione non disponibile per quel livello
PY
