#!/usr/bin/env python3
"""Spigoli delle terre per lo scenario «Invocazione Elementale» (Feather & Flame).
Uno spigolo è un incrocio di 3 o più terre, oppure di terre e Oceano/bordo della plancia.
Scrive dati/spigoli_base.json con, per ogni plancia, posizione (coordinate della plancia),
terre che vi si toccano, se tocca l'Oceano e se sta sul bordo della plancia."""
import json, math, os
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union

RADICE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOL = 0.012
d = json.load(open(os.path.join(RADICE, "dati", "isole_base.json")))["isole"]
out = {}
for L, isola in d.items():
    lands = {t["n"]: Polygon(t["poligono"]).buffer(0) for t in isola["terre"]}
    bordo = unary_union([p.buffer(0.004) for p in lands.values()]).exterior
    cand = []
    for n, p in lands.items():
        if n == 0:
            continue
        for v in p.exterior.coords:
            pt = Point(v)
            S = {m for m, q in lands.items() if m != 0 and q.distance(pt) < TOL}
            oceano = lands[0].distance(pt) < TOL
            sul_bordo = bordo.distance(pt) < TOL
            if len(S) + (1 if (oceano or sul_bordo) else 0) >= 3:
                cand.append((v, S, oceano, sul_bordo))
    cl = []
    for v, S, oc, bo in cand:
        for c in cl:
            if math.dist(c["v"], v) < 0.025:
                c["S"] |= S; c["oceano"] |= oc; c["bordo"] |= bo; c["pts"].append(v)
                break
        else:
            cl.append({"v": v, "S": set(S), "oceano": oc, "bordo": bo, "pts": [v]})
    lista = []
    for c in cl:
        xs = [p[0] for p in c["pts"]]; ys = [p[1] for p in c["pts"]]
        lista.append({"pos": [round(sum(xs) / len(xs), 4), round(sum(ys) / len(ys), 4)], "terre": sorted(c["S"]),
                      "oceano": c["oceano"], "bordo": c["bordo"] and not c["oceano"]})
    out[L] = lista
json.dump({"nota": "Generato da tools/spigoli.py", "spigoli": out}, open(os.path.join(RADICE, "dati", "spigoli_base.json"), "w"), ensure_ascii=False, indent=1)
print({k: len(v) for k, v in out.items()})
