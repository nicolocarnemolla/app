#!/usr/bin/env python3
"""Estrae da CREDITS.csv (generatore LPC) autori, licenze e link dei livelli usati nelle ricette.
Uso: python3 credits.py <CREDITS.csv> <ricetta.json>... > crediti.txt"""
import csv
import json
import sys


def main() -> None:
    rows = list(csv.DictReader(open(sys.argv[1], encoding="utf-8"), skipinitialspace=True))
    for recipe_path in sys.argv[2:]:
        recipe = json.load(open(recipe_path, encoding="utf-8"))
        prefixes = [l["path"] for l in recipe["layers"]]
        for ov in recipe.get("overlays", []):
            prefixes += ["/".join(l["path"].split("/")[:-1]) for l in ov["layers"]]
        name = recipe_path.rsplit("/", 1)[-1].replace(".json", "")
        print(f"== {name} ==")
        for prefix in prefixes:
            match = [r for r in rows if r["filename"].strip().startswith(prefix.rstrip("/") + "/")]
            if not match:
                continue
            authors, licenses, urls = [], [], []
            for r in match:
                for a in r["authors"].split(","):
                    if a.strip() and a.strip() not in authors:
                        authors.append(a.strip())
                for l in r["licenses"].split(","):
                    if l.strip() and l.strip() not in licenses:
                        licenses.append(l.strip())
                for u in r["urls"].split(","):
                    if u.strip() and u.strip() not in urls:
                        urls.append(u.strip())
            print(f"- {prefix}")
            print(f"  Autori: {', '.join(authors)}")
            print(f"  Licenze: {', '.join(licenses)}")
            for u in urls:
                print(f"  {u}")
        print()


if __name__ == "__main__":
    main()
