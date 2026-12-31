#!/usr/bin/env python3
"""Carte degli Aspetti in italiano: pergamena e fascia presi dalle carte originali, testi da dati/aspetti.json.

Uscita: assets/aspetti_it/<id>.jpg (verticale, 742x1039). Uso: python3 tools/aspetti/carte_aspetti_it.py [id ...]"""
import json, os, sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(QUI))
import carte_it as C  # noqa: E402

RADICE = C.RADICE
W, H = 742, 1039
ORDINE_EL = ["sole", "luna", "fuoco", "aria", "acqua", "terra", "pianta", "animale"]
BRUNO = (92, 52, 26)
CREMA = (255, 244, 220)


def pergamena():
    """Fondo: la parte bassa vuota della carta Violenza, allargata a tutta la carta, con bordo scuro e angoli tondi."""
    src = Image.open(os.path.join(RADICE, "assets", "aspetti", "violence.jpg")).convert("RGB")
    patch = src.crop((60, 745, 680, 905))
    vuoto = Image.new("RGB", (W, H))
    for j in range(0, H, patch.height):
        for i in range(0, W, patch.width):
            t = patch
            if (i // patch.width) % 2:
                t = t.transpose(Image.FLIP_LEFT_RIGHT)
            if (j // patch.height) % 2:
                t = t.transpose(Image.FLIP_TOP_BOTTOM)
            vuoto.paste(t, (i, j))
    vuoto = vuoto.filter(ImageFilter.GaussianBlur(0.8))
    fondo = Image.new("RGB", (W, H), (58, 34, 20))
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle([14, 14, W - 15, H - 15], 34, fill=255)
    fondo.paste(vuoto, (0, 0), mask)
    return fondo.convert("RGBA")


def fascia(altezza):
    """Fascia del titolo: quella della carta Violenza ripulita dalle scritte chiare."""
    src = cv2.imread(os.path.join(RADICE, "assets", "aspetti", "violence.jpg"))
    band = src[42:140, 70:360].copy()
    hsv = cv2.cvtColor(band, cv2.COLOR_BGR2HSV)
    chiaro = ((hsv[..., 2] > 150) | (hsv[..., 1] < 60)).astype(np.uint8) * 255
    chiaro = cv2.dilate(chiaro, np.ones((5, 5), np.uint8))
    band = cv2.inpaint(band, chiaro, 9, cv2.INPAINT_TELEA)
    band = cv2.GaussianBlur(band, (0, 0), 2.5)
    im = Image.fromarray(cv2.cvtColor(band, cv2.COLOR_BGR2RGB)).resize((W - 28, altezza), Image.BICUBIC)
    return im


def righe_sx(img, righe, fonti, dim, x, y, il, colore=C.INCHIOSTRO):
    d = ImageDraw.Draw(img)
    for riga in righe:
        xx = x
        for p in riga:
            tipo, v, cors = p
            w = C.misura(p, dim, fonti)
            if tipo == "i":
                ic = C.icona(v, dim * 1.18)
                img.alpha_composite(ic, (round(xx + 1), round(y + dim * 0.52 - ic.height / 2 + dim * 0.08)))
            elif tipo == "p":
                d.text((xx, y), v, font=C.fonte(fonti, cors), fill=colore)
            xx += w
        y += il
    return y


def corsivo(testo, larg, dim):
    r, f = C.impagina(testo, larg, dim)
    return [[(t, v, True if t == "p" else c) for t, v, c in riga] for riga in r], f


def soglia_testo(el):
    return "".join("*%d*{%s}" % (el[e], e) for e in ORDINE_EL if e in el)


def impagina_carta(carta, dim, larg):
    """Restituisce l'elenco dei pezzi da disegnare e l'altezza totale del corpo."""
    il = dim * 1.25
    pezzi, h = [], 0
    for b in carta["blocchi"]:
        if b["tipo"] == "regola":
            if b["titolo"]:
                r, f = corsivo(b["titolo"].upper(), larg, round(dim * 0.82))
                pezzi.append(("titolo", r, f, round(dim * 0.82)))
                h += len(r) * dim * 0.82 * 1.25 + 2
            r, f = C.impagina(b["testo"], larg, dim)
            pezzi.append(("testo", r, f, dim))
            h += len(r) * il + dim * 0.55
        elif b["tipo"] == "innato":
            r, f = corsivo(b["titolo"].upper(), larg, round(dim * 0.82))
            pezzi.append(("titolo", r, f, round(dim * 0.82)))
            h += len(r) * dim * 0.82 * 1.25 + 2
            pezzi.append(("tabella", b, None, dim))
            h += dim * 2.6 + dim * 0.4
            for el, t in b["livelli"]:
                st = soglia_testo(el)
                fo = {"r": C.font(C.TESTO, dim), "i": C.font(C.TESTO_I, dim), "b": C.font(C.TESTO_B, dim)}
                ls = sum(C.misura(p, dim, fo) for p in C.parole(st)) + dim * 0.5
                r, f = C.impagina(t, larg - ls, dim)
                pezzi.append(("soglia", (st, ls, r), f, dim))
                h += max(1, len(r)) * il + dim * 0.35
            h += dim * 0.3
    return pezzi, h


def rendi(a):
    carta = a["carta"]
    img = pergamena()
    d = ImageDraw.Draw(img)
    # intestazione: titolo, «Sostituisce...», preparazione
    sott = carta["sostituisce"]
    prep = carta["prep"]
    fs = C.font(C.TESTO_I, 21)
    righe_s = []
    for par in (sott.split("\n") if sott else []):
        righe_s += corsivo(par, W - 90, 21)[0]
    righe_p = corsivo(prep, W - 90, 19)[0] if prep else []
    alt_f = 78 + len(righe_s) * 26 + len(righe_p) * 24 + 14
    img.paste(fascia(alt_f), (14, 14))
    ft = C.font(C.TITOLO_FONT, 50, 600)
    C.testo_centrato(img, carta["titolo"], ft, W / 2, 22, CREMA, (40, 20, 8), 2)
    y = 84
    fo = {"r": C.font(C.TESTO, 21), "i": C.font(C.TESTO_I, 21), "b": C.font(C.TESTO_B, 21)}
    for r in righe_s:
        lr = sum(C.misura(p, 21, fo) for p in r)
        righe_sx(img, [r], fo, 21, W / 2 - lr / 2, y, 26, CREMA)
        y += 26
    fo = {"r": C.font(C.TESTO, 19), "i": C.font(C.TESTO_I, 19), "b": C.font(C.TESTO_B, 19)}
    for r in righe_p:
        lr = sum(C.misura(p, 19, fo) for p in r)
        righe_sx(img, [r], fo, 19, W / 2 - lr / 2, y, 24, (240, 222, 190))
        y += 24
    # corpo: la dimensione più grande che ci sta
    x0, larg = 46, W - 92
    y0, y1 = 14 + alt_f + 22, H - 50
    for dim in range(38, 13, -1):
        pezzi, h = impagina_carta(carta, dim, larg)
        if h <= y1 - y0:
            break
    y = y0 + max(0, (y1 - y0 - h) * 0.3)
    for tipo, r, f, dm in pezzi:
        il = dm * 1.25
        if tipo == "titolo":
            y = righe_sx(img, r, f, dm, x0, y, il, BRUNO) + 2
        elif tipo == "testo":
            y = righe_sx(img, r, f, dm, x0, y, il) + dm * 0.55
        elif tipo == "tabella":
            b = r
            hh = dm * 2.6
            cols = [("VELOCITÀ", "Veloce" if b["velocita"] == "veloce" else "Lenta"), ("GITTATA", b["gittata"]), ("BERSAGLIO", b["bersaglio"])]
            wc = larg / 3
            d.rectangle([x0, y, x0 + larg, y + hh], fill=(246, 230, 196), outline=BRUNO, width=2)
            d.rectangle([x0, y, x0 + larg, y + dm * 0.95], fill=BRUNO)
            fe = C.font(C.TITOLO_FONT, round(dm * 0.7), 500)
            for i, (et, v) in enumerate(cols):
                cx = x0 + wc * i + wc / 2
                C.testo_centrato(img, et, fe, cx, y + dm * 0.08, CREMA)
                if i:
                    d.line([(x0 + wc * i, y), (x0 + wc * i, y + hh)], fill=BRUNO, width=2)
                vv = v if i != 0 else v.upper()
                colv = (178, 40, 30) if (i == 0 and b["velocita"] == "veloce") else ((40, 60, 140) if i == 0 else C.INCHIOSTRO)
                dv = round(dm * 0.8)
                rr, ff = C.impagina(vv, wc - 12, dv)
                while len(rr) > 1 and dv > 10:
                    dv -= 1
                    rr, ff = C.impagina(vv, wc - 12, dv)
                if i == 0:
                    C.testo_centrato(img, vv, C.font(C.TITOLO_FONT, round(dm * 0.85), 600), cx, y + dm * 1.25, colv)
                else:
                    lr = sum(C.misura(p, dv, ff) for p in rr[0])
                    righe_sx(img, rr[:1], ff, dv, cx - lr / 2, y + dm * 1.3 + (round(dm * 0.8) - dv) * 0.5, dm)
            y += hh + dm * 0.4
        elif tipo == "soglia":
            st, ls, rr = r
            fo = {"r": C.font(C.TESTO, dm), "i": C.font(C.TESTO_I, dm), "b": C.font(C.TESTO_B, dm)}
            righe_sx(img, [C.parole(st)], fo, dm, x0, y, il)
            y = righe_sx(img, rr, f, dm, x0 + ls, y, il) + dm * 0.35
    out = os.path.join(RADICE, "assets", "aspetti_it", a["id"] + ".jpg")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.convert("RGB").save(out, quality=90)
    return out


def carte_uniche():
    dati = json.load(open(os.path.join(RADICE, "dati", "aspetti.json")))
    for c in dati["poteri"]:
        it = dict(dati["testi_carte"][c["id"]])
        it["titolo"] = dati["italiano"][c["id"]]["titolo"]
        it["_banda"] = None
        C.rendi(c, it, os.path.join(RADICE, "assets", "carte_it", "aspetti", c["id"] + ".jpg"))
        print("ok", c["id"])


if __name__ == "__main__":
    dati = json.load(open(os.path.join(RADICE, "dati", "aspetti.json")))
    scelte = sys.argv[1:]
    if "--uniche" in scelte:
        carte_uniche()
        scelte = [x for x in scelte if x != "--uniche"]
        if not scelte:
            sys.exit()
    for a in dati["aspetti"].values():
        if scelte and a["id"] not in scelte:
            continue
        print(rendi(a))
