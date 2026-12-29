#!/usr/bin/env python3
"""Controlla che ogni carattere dei testi dell'interfaccia esista nei font del gioco
(niente quadratini al posto dei simboli). Uso: python3 tools/controlla_glifi.py"""
import re, json, glob, sys
from fontTools.ttLib import TTFont

FONT = ["assets/font/Philosopher-Regular.ttf", "assets/font/Cinzel.ttf"]
cmaps = {f: set(TTFont(f).getBestCmap().keys()) for f in FONT}
testi = []
for f in glob.glob("scripts/**/*.gd", recursive=True):
    for m in re.finditer(r'"((?:[^"\\]|\\.)*)"', open(f, encoding="utf-8").read()):
        testi.append((f, m.group(1)))
for f in ["dati/spiriti_base.json", "dati/poteri_base.json", "dati/mazzi_base.json"]:
    d = json.load(open(f, encoding="utf-8"))
    def visita(x):
        if isinstance(x, dict):
            for k, v in x.items():
                if k in ("nome", "nome_breve", "nome_en") and isinstance(v, str):
                    testi.append((f, v))
                visita(v)
        elif isinstance(x, list):
            for v in x:
                visita(v)
    visita(d)
errori = 0
for f, cmap in cmaps.items():
    mancanti = {}
    for origine, t in testi:
        for ch in t:
            if ord(ch) >= 32 and ord(ch) not in cmap:
                mancanti.setdefault(ch, origine)
    for ch, origine in mancanti.items():
        print(f"{f}: manca il glifo {ch!r} (U+{ord(ch):04X}) usato in {origine}")
        errori += 1
print("glifi OK" if errori == 0 else f"{errori} glifi mancanti")
sys.exit(1 if errori else 0)
