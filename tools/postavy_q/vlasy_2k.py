"""Textury vlasu vesnicanu ve vyssim rozliseni (Misa 29. 11. podle VF Bench: vlasy pod 2048 = „papir“, tenke prameny
mizi). Ze zdrojovych TGA 4096 (UE4 NPC pack zip nebo rozbalena slozka zen) vyrobi PNG <rozliseni> pro vlasy
(Hair_Albedo*, Hair_Normal*) do slozky muz_npc.json vlasy_textura.slozka (vedle tex1k), muz_npc.py je pak vezme misto 1K.
  python3 -I tools/postavy_q/vlasy_2k.py <zdroj.zip | slozka> <cil>
"""
import json
import os
import sys
import zipfile

from PIL import Image

ZDROJ, CIL = sys.argv[1], sys.argv[2]
VT = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "muz_npc.json")))["vlasy_textura"]
R = int(VT["rozliseni"])
os.makedirs(CIL, exist_ok=True)


def je_vlas(n):
    b = os.path.basename(n)
    return n.lower().endswith(".tga") and "_Hair_" in b and ("Albedo" in b or "Normal" in b)


def uloz(f, jm):
    im = Image.open(f)
    im = im.convert("RGBA" if "Albedo" in jm else "RGB")
    im.resize((R, R), Image.LANCZOS).save(os.path.join(CIL, jm + ".png"))
    print("VLASY_2K", jm)


if ZDROJ.endswith(".zip"):
    z = zipfile.ZipFile(ZDROJ)
    for n in z.namelist():
        if "/UE4_Models/" in n and je_vlas(n):
            uloz(z.open(n), os.path.basename(n)[:-4])
else:
    for d, _, fs in os.walk(ZDROJ):
        for f in fs:
            p = os.path.join(d, f)
            if je_vlas(p):
                uloz(p, f[:-4])
