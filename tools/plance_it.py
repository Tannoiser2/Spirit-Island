#!/usr/bin/env python3
"""Plance degli Spiriti in italiano con la grafica originale.

- Titoli, etichette della Crescita e delle tracce, intestazioni degli Innati, nomi:
  trovati con l'OCR (tesseract) e sostituiti col dizionario qui sotto.
- Testi dei livelli degli Innati e regole speciali: riquadri indicati a mano per ogni plancia
  (dati/plance_it.json), cancellati e riscritti con le icone, come le carte.

Uscita: assets/spiriti_it/<spirito>/plancia.webp
Uso: python3 tools/plance_it.py [spirito ...]
"""
import difflib
import json
import os
import re
import subprocess
import sys
import tempfile

import cv2
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import carte_it as C  # noqa: E402

RADICE = C.RADICE
TESTO_BI = os.path.join(C.FONT, "Philosopher-BoldItalic.ttf")

# frase inglese (prima riga) -> (italiano, stile, righe da cancellare sotto)
DIZ = {
    "growth (pick one)": ("CRESCITA (SCEGLINE UNA)", "titolo", 0),
    "growth (pick two)": ("CRESCITA (SCEGLINE DUE)", "titolo", 0),
    "cost": ("Costo", "etichetta", 0),
    "animal": ("Animale", "etichetta", 0),
    "5 and reclaim one": ("5 e recuperane una", "etichetta", 0),
    "growth": ("CRESCITA", "titolo", 0),
    "always...": ("SEMPRE...", "sotto", 0),
    "plus pick one:": ("E INOLTRE SCEGLINE UNA:", "sotto", 0),
    "presence": ("PRESENZA", "titolo", 0),
    "innate powers": ("POTERI INNATI", "titolo", 0),
    "special rules": ("REGOLE SPECIALI", "titolo", 0),
    "reclaim cards": ("Recupera le carte", "etichetta", 0),
    "gain power": ("Guadagna carta Potere", "etichetta", 1),
    "gain energy": ("Guadagna Energia", "etichetta", 0),
    "add a presence": ("Aggiungi una Presenza", "etichetta", 0),
    "reclaim one": ("Recuperane una", "etichetta", 0),
    "energy/turn": ("Energia/Turno", "etichetta", 0),
    "card plays": ("Carte giocabili", "etichetta", 0),
    "plant": ("Pianta", "etichetta", 0),
    "air": ("Aria", "etichetta", 0),
    "moon": ("Luna", "etichetta", 0),
    "any": ("Qualsiasi", "etichetta", 0),
    "water": ("Acqua", "etichetta", 0),
    "earth": ("Terra", "etichetta", 0),
    "fire": ("Fuoco", "etichetta", 0),
    "sun": ("Sole", "etichetta", 0),
    "+1 card play": ("+1 carta giocabile in questo turno", "etichetta", 1),
    "speed": ("VELOCITÀ", "fascia", 0),
    "range": ("GITTATA", "fascia", 0),
    "target land": ("TERRA BERSAGLIO", "fascia", 0),
    "target": ("BERSAGLIO", "fascia", 0),
}
# etichette su due righe che dipendono dallo Spirito: (prima riga, seconda riga inglese) -> italiano
DIZ2 = {
    ("add a presence to", "jungle or wetland"): "Aggiungi una Presenza in Giungla o Palude",
    ("add a presence to", "land with dahan"): "Aggiungi una Presenza in una terra con Dahan",
    ("add a presence to", "land with dahan or invaders"): "Aggiungi una Presenza in una terra con Dahan o Invasori",
    ("add a presence to", "coastal land"): "Aggiungi una Presenza in una terra Costiera",
    ("gather 1 presence", "into each ocean"): "Raduna 1 Presenza in OGNI Oceano",
    ("push 1 presence", "from each ocean"): "Spingi 1 Presenza da OGNI Oceano",
    ("add a presence", "in any ocean"): "Aggiungi una Presenza in un Oceano",
}
CELLA = {"any": "QUALSIASI", "invaders": "INVASORI", "coastal": "COSTIERA"}


def ocr(img_rgb):
    with tempfile.TemporaryDirectory() as d:
        p = os.path.join(d, "b.png")
        Image.fromarray(img_rgb).convert("L").resize((img_rgb.shape[1] * 2, img_rgb.shape[0] * 2)).save(p)
        tsv = subprocess.run(["tesseract", p, "-", "--psm", "11", "tsv"], capture_output=True, text=True).stdout
    parole = []
    for riga in tsv.splitlines()[1:]:
        c = riga.split("\t")
        if len(c) < 12 or not c[11].strip():
            continue
        parole.append({"t": c[11].strip(), "x": int(c[6]) // 2, "y": int(c[7]) // 2,
                       "w": int(c[8]) // 2, "h": int(c[9]) // 2, "c": float(c[10])})
    return parole


def norm(t):
    return re.sub(r"[^a-z0-9/+().:]", "", t.lower())


def gruppi(parole):
    """Unisce parole sulla stessa riga e vicine."""
    ps = sorted(parole, key=lambda p: p["x"])
    righe = []
    for p in ps:
        for g in righe:
            u = g[-1]
            cy = u["y"] + u["h"] / 2
            if abs((p["y"] + p["h"] / 2) - cy) < max(5, u["h"] * 0.45) and 0 <= p["x"] - (u["x"] + u["w"]) < max(9, u["h"] * 0.7):
                g.append(p)
                break
        else:
            righe.append([p])
    out = []
    for g in righe:
        x0 = min(p["x"] for p in g)
        y0 = min(p["y"] for p in g)
        x1 = max(p["x"] + p["w"] for p in g)
        y1 = max(p["y"] + p["h"] for p in g)
        out.append({"testo": " ".join(p["t"] for p in g), "box": [x0, y0, x1, y1], "conf": min(p["c"] for p in g)})
    return out


def trova(frase, chiavi, soglia=0.84):
    n = norm(frase)
    migliore, mv = None, 0
    for k in chiavi:
        v = difflib.SequenceMatcher(None, n, norm(k)).ratio()
        if v > mv:
            migliore, mv = k, v
    return migliore if mv >= soglia else None


def maschera_lettere(bgr, box, scuro=True, alt_max=18):
    """Pixel delle lettere nel riquadro: componenti piccole scure (o chiare)."""
    x0, y0, x1, y1 = box
    reg = bgr[y0:y1, x0:x1]
    lum = cv2.cvtColor(reg, cv2.COLOR_BGR2GRAY)
    bw = (lum < 115) if scuro else (lum > 200)
    n, lab, st, _ = cv2.connectedComponentsWithStats(bw.astype(np.uint8), 8)
    m = np.zeros(bgr.shape[:2], bool)
    for i in range(1, n):
        if st[i, cv2.CC_STAT_HEIGHT] <= alt_max:
            m[y0:y1, x0:x1] |= lab == i
    return m


def scrivi_adattato(img, testo, f_percorso, cx, y, larghezza, dim, colore, righe_max=2, bordo=None, peso=None):
    d = ImageDraw.Draw(img)
    while dim > 8:
        f = C.font(f_percorso, dim, peso)
        parole = testo.split()
        righe, riga = [], ""
        for p in parole:
            prova = (riga + " " + p).strip()
            if riga and f.getlength(prova) > larghezza:
                righe.append(riga)
                riga = p
            else:
                riga = prova
        righe.append(riga)
        if len(righe) <= righe_max and all(f.getlength(r) <= larghezza for r in righe):
            break
        dim -= 1
    for r in righe:
        lt = f.getlength(r)
        d.text((cx - lt / 2, y), r, font=f, fill=colore, stroke_width=1 if bordo else 0, stroke_fill=bordo)
        y += dim * 1.05
    return y


def disegna_sx(img, testo, x0, x1, y0, y1, dim_max=22, dim_min=12, centra_v=True):
    """Testo allineato a sinistra (Innati e regole), con icone e corsivi."""
    for dim in range(dim_max, dim_min - 1, -1):
        righe, fonti = C.impagina(testo, x1 - x0, dim)
        il = dim * 1.22
        if len(righe) * il <= y1 - y0:
            break
    h = len(righe) * il
    y = y0 + ((y1 - y0 - h) / 2 if centra_v else 0)
    d = ImageDraw.Draw(img)
    for riga in righe:
        x = x0
        for p in riga:
            tipo, v, st = p
            w = C.misura(p, dim, fonti)
            if tipo == "i":
                ic = C.icona(v, dim * 1.18)
                img.alpha_composite(ic, (round(x + 1), round(y + dim * 0.52 - ic.height / 2 + dim * 0.08)))
            elif tipo == "p":
                d.text((x, y), v, font=C.fonte(fonti, st), fill=C.INCHIOSTRO)
            x += w
        y += il
    return y


def bozza(sid, cfg, spirito):
    """Prima stesura delle etichette con l'OCR (da rivedere a mano in dati/plance_it.json)."""
    sorg = os.path.join(RADICE, "assets", "spiriti", sid, "plancia.webp")
    rgb = np.asarray(Image.open(sorg).convert("RGB"))
    bgr = cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)
    H, W = bgr.shape[:2]
    parole = ocr(rgb)
    gs = gruppi([p for p in parole if p["c"] >= 0])
    scritte = []   # (testo, stile, box, ...)
    m = np.zeros((H, W), bool)

    nome_en = spirito["nome_en"].upper()
    innati = {i["nome_en"].upper(): i.get("nome", i["nome_en"]).upper() for i in spirito["innati"]}
    zone_testo = [tuple(r["box"]) for r in cfg.get("innati", [])] + [tuple(cfg["regole"]["box"])]

    def in_zone(box):
        cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
        return any(z[0] <= cx <= z[2] and z[1] <= cy <= z[3] for z in zone_testo)

    usati = set()
    for i, g in enumerate(gs):
        if i in usati or in_zone(g["box"]):
            continue
        t = g["testo"]
        x0, y0, x1, y1 = g["box"]
        # nome dello Spirito (bianco, grande)
        if x0 < 560 and (y1 - y0) >= 18 and trova(t, [nome_en], 0.6):
            box = [x0 - 6, y0 - 6, min(W, x1 + 8), y1 + 6]
            m |= maschera_lettere(bgr, box, scuro=False, alt_max=60)
            scritte.append((spirito["nome"].upper(), "nome", box))
            continue
        k = trova(t, innati.keys(), 0.7)
        if k and (y1 - y0) < 22:
            box = [x0 - 3, y0 - 3, x1 + 4, y1 + 4]
            m |= maschera_lettere(bgr, box, True, 24)
            scritte.append((innati[k], "innato", box))
            continue
        k = trova(t, CELLA.keys(), 0.8)
        if k and x0 > 540 and norm(t) in (norm(k), norm(k) + "."):
            box = [x0 - 4, y0 - 4, x1 + 4, y1 + 4]
            # solo nelle celle bianche delle intestazioni degli Innati (sotto la fascia scura)
            if bgr[y0:y1, x0:x1].mean() > 120 and y0 > 380:
                m |= maschera_lettere(bgr, box, True, 22)
                scritte.append((CELLA[k], "cella", box))
                continue
        # etichette su due righe che dipendono dallo Spirito
        trovato2 = False
        for j, g2 in enumerate(gs):
            if j == i or j in usati:
                continue
            a, b = g2["box"], g["box"]
            if 0 <= a[1] - b[3] <= 8 and abs((a[0] + a[2]) / 2 - (b[0] + b[2]) / 2) < 40:
                for (r1, r2), it in DIZ2.items():
                    if trova(t, [r1], 0.86) and trova(g2["testo"], [r2], 0.75):
                        box = [min(a[0], b[0]) - 3, b[1] - 3, max(a[2], b[2]) + 3, a[3] + 3]
                        m |= maschera_lettere(bgr, box, True, 18)
                        scritte.append((it, "etichetta", box))
                        usati.add(j)
                        trovato2 = True
                        break
            if trovato2:
                break
        if trovato2:
            continue
        k = trova(t, DIZ.keys(), 0.86)
        if not k:
            continue
        it, stile, sotto = DIZ[k]
        if stile in ("etichetta",) and (y1 - y0) > 22:
            continue
        if stile == "titolo" and (y1 - y0) < 17:
            continue
        hb = y1 - y0
        box = [x0 - 3, y0 - 3, x1 + 3, y1 + 3 + sotto * (hb + 4)]
        if sotto:
            box[0] -= 8
            box[2] += 8
        chiaro = stile == "fascia"
        m |= maschera_lettere(bgr, box, not chiaro, 30 if stile == "titolo" else 18)
        scritte.append((it, stile, box))

    return [[b[0], b[1], b[2], b[3], t, st] for t, st, b in scritte]


def rendi(sid, cfg, spirito):
    sorg = os.path.join(RADICE, "assets", "spiriti", sid, "plancia.webp")
    rgb = np.asarray(Image.open(sorg).convert("RGB"))
    bgr = cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)
    H, W = bgr.shape[:2]
    m = np.zeros((H, W), bool)
    scritte = []
    for x0, y0, x1, y1, t, st in cfg["etichette"]:
        box = [x0, y0, x1, y1]
        if st == "nome":
            m |= maschera_lettere(bgr, box, scuro=False, alt_max=60)
        elif st == "fascia":
            m |= maschera_lettere(bgr, box, False, 18)
        else:
            m |= maschera_lettere(bgr, box, True, 30 if st == "titolo" else 22)
        scritte.append((t, st, box))
    # testi degli Innati e regole: tutto il riquadro
    for r in cfg.get("innati", []) + [cfg["regole"]]:
        x0, y0, x1, y1 = r["box"]
        m[y0:y1, x0:x1] |= C.maschera_scura(bgr[y0:y1, x0:x1], 125, 125)
    # righe di testo che vanno a capo sotto gli Elementi: si cancella solo lo scuro, senza scriverci
    for (x0, y0, x1, y1) in cfg.get("cancella_scuro", []):
        m[y0:y1, x0:x1] |= C.maschera_scura(bgr[y0:y1, x0:x1], 125, 125)
    bgr = C.cancella(bgr, m, 4)
    # zone chiare da ripulire a mano (icone che la maschera scura non prende)
    for (px0, py0, px1, py1) in cfg.get("pulisci", []):
        bordo = np.concatenate([bgr[py0 - 3:py0, px0:px1].reshape(-1, 3), bgr[py1:py1 + 3, px0:px1].reshape(-1, 3)])
        bgr[py0:py1, px0:px1] = np.median(bordo, axis=0).astype(np.uint8)
    img = Image.fromarray(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)).convert("RGBA")

    marrone = (52, 34, 22)
    for testo, stile, box in scritte:
        x0, y0, x1, y1 = box
        cx = (x0 + x1) / 2
        w = x1 - x0
        if stile == "nome":
            f = C.font(C.TITOLO_FONT, 34, 400)
            dim = 40
            while dim > 16:
                f = C.font(C.TITOLO_FONT, dim, 400)
                if f.getlength(testo) <= cfg.get("nome_max", 520):
                    break
                dim -= 1
            d = ImageDraw.Draw(img)
            d.text((x0 + 6, (y0 + y1) / 2 - dim * 0.62), testo, font=f, fill=(250, 250, 245), stroke_width=2, stroke_fill=(30, 40, 50))
        elif stile == "titolo":
            f = C.font(C.TITOLO_FONT, y1 - y0 - 2, 500)
            ImageDraw.Draw(img).text((x0 + 3, y0), testo, font=f, fill=marrone)
        elif stile == "sotto":
            f = C.font(TESTO_BI, max(12, y1 - y0 - 4))
            ImageDraw.Draw(img).text((cx - f.getlength(testo) / 2, y0 + 1), testo, font=f, fill=marrone)
        elif stile == "innato":
            dimi = max(12, y1 - y0 - 3)
            f = C.font(TESTO_BI, dimi)
            while dimi > 11 and f.getlength(testo) > (x1 - x0) - 4:
                dimi -= 1
                f = C.font(TESTO_BI, dimi)
            ImageDraw.Draw(img).text((x0 + 3, y0 + 1), testo, font=f, fill=marrone)
        elif stile == "fascia":
            scrivi_adattato(img, testo, C.TITOLO_FONT, cx, y0 + 2, max(w, 70), 13, (252, 248, 236), 1, peso=600)
        elif stile == "cella":
            scrivi_adattato(img, testo, C.TITOLO_FONT, cx, y0 + 3, max(46, w + 22), 18, C.INCHIOSTRO, 1, peso=500)
        else:
            if "\n" in testo:
                # a capo esplicito: una riga per pezzo, larga quanto il riquadro
                yy = y0 + 2
                for pezzo in testo.split("\n"):
                    yy = scrivi_adattato(img, pezzo, TESTO_BI, cx, yy, w + 14, 14, marrone, 1)
            else:
                scrivi_adattato(img, testo, TESTO_BI, cx, y0 + 2, max(w + 14, 108), 14, marrone, 3 if len(testo) > 30 else 2)

    for r in cfg.get("innati", []):
        x0, y0, x1, y1 = r["box"]
        disegna_sx(img, r["testo"], x0, x1, y0, y1, r.get("dim", 21))
    rg = cfg["regole"]
    x0, y0, x1, y1 = rg["box"]
    testo = "\n".join(rg["testo"])
    disegna_sx(img, testo, x0, x1, y0, y1, rg.get("dim", 20), 11, centra_v=False)

    out = os.path.join(RADICE, "assets", "spiriti_it", sid, "plancia.webp")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.convert("RGB").save(out, quality=88)


def main():
    percorso = os.path.join(RADICE, "dati", "plance_it.json")
    tutto = json.load(open(percorso))
    cfg = tutto["plance"]
    spiriti = json.load(open(os.path.join(RADICE, "dati", "spiriti_base.json")))["spiriti"]
    spiriti.update(json.load(open(os.path.join(RADICE, "dati", "bc.json")))["spiriti"])
    spiriti.update(json.load(open(os.path.join(RADICE, "dati", "ff.json")))["spiriti"])
    spiriti.update(json.load(open(os.path.join(RADICE, "dati", "je.json")))["spiriti"])
    spiriti.update(json.load(open(os.path.join(RADICE, "dati", "hz.json")))["spiriti"])
    spiriti.update(json.load(open(os.path.join(RADICE, "dati", "ni.json")))["spiriti"])
    C.prepara_icone()
    scelte = set(a for a in sys.argv[1:] if not a.startswith("-"))
    for sid, c in cfg.items():
        if scelte and sid not in scelte:
            continue
        if "--bozza" in sys.argv or "etichette" not in c:
            c["etichette"] = bozza(sid, c, spiriti[sid])
            json.dump(tutto, open(percorso, "w"), ensure_ascii=False, indent=1)
        rendi(sid, c, spiriti[sid])
        print("ok", sid)


if __name__ == "__main__":
    main()
