#!/usr/bin/env python3
"""Carte Potere in italiano con la grafica originale.

Parte dalle immagini estratte dal modulo TTS (assets/carte/poteri_*), cancella i testi inglesi
(titolo, etichette, bersaglio, testo e soglia) ricostruendo la pergamena, e riscrive tutto in
italiano coi testi di dati/carte_it.json. Le icone (Esploratore, Villaggio, Città, Dahan,
Flagello, Paura, Presenza) sono ritagliate dalle carte stesse; gli elementi vengono da
assets/ui/elementi. Uscita: assets/carte_it/<cartella>/<id>.jpg

Uso: python3 tools/carte_it.py [id ...]
"""
import json
import os
import re
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

RADICE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = os.path.join(RADICE, "tools", "font_carte")
TITOLO_FONT = os.path.join(FONT, "Oswald.ttf")
TESTO = os.path.join(RADICE, "assets", "font", "Philosopher-Regular.ttf")
TESTO_B = os.path.join(RADICE, "assets", "font", "Philosopher-Bold.ttf")
TESTO_I = os.path.join(FONT, "Philosopher-Italic.ttf")
ICONE_DIR = os.path.join(RADICE, "tools", "icone_carte")

INCHIOSTRO = (38, 30, 24)
MARRONE = (112, 72, 40)

# icona -> (carta, riquadro x, y, w, h) nelle carte originali (640x896)
RITAGLI = {
    "esp": ("poteri_maggiori/dissolve_the_bonds_of_kinship.jpg", 249, 579, 13, 37),
    "vil": ("poteri_maggiori/blazing_renewal.jpg", 430, 663, 35, 31),
    "cit": ("poteri_maggiori/blazing_renewal.jpg", 481, 657, 52, 44),
    "dah": ("poteri_maggiori/infinite_vitality.jpg", 170, 538, 27, 25),
    "pau": ("poteri_maggiori/indomitable_claim.jpg", 230, 727, 38, 39),
    "fla": ("poteri_maggiori/accelerated_rot.jpg", 494, 787, 33, 37),
    "pre": ("poteri_maggiori/indomitable_claim.jpg", 247, 551, 30, 14),
    # segnalini di Branch & Claw (dalle carte dell'espansione); True = icona in più pezzi
    "bes": ("bc/panicked_by_wild_beasts.jpg", 455, 280, 40, 38, True),
    "mal": ("bc/quarantine.jpg", 257, 519, 34, 34),
    "dis": ("bc/unrest.jpg", 367, 262, 41, 36, True),
    "sel": ("bc/pyroclastic_flow.jpg", 472, 803, 44, 30, True),
    # Jagged Earth: Terre Aride
    "ari": ("je/desiccating_winds.jpg", 384, 697, 49, 38),
}

BERSAGLIO_TESTO = {
    "qualsiasi": ("QUALSIASI", 450, 606),
    "spirito": ("QUALSIASI", 448, 525),
    "altro_spirito": ("ALTRO", 448, 553),
    "costiera": ("COSTIERA", 450, 606),
    "invasori": ("INVASORI", 450, 606),
    "senza_invasori": ("INVASORI", 450, 606),
    "interna": ("INTERNA", 450, 606),
    "costiera_o_palude": ("COSTIERA O", 432, 560),
    "io": ("TE STESSO", 448, 606),
    "costiera_citta": ("COSTIERA", 448, 549),
}

# carte con un bersaglio scritto in modo particolare
BERSAGLIO_PER_CARTA = {
    "fire_and_flood": ("DUE TERRE", 450, 606),
    "threatening_flames": ("+ INVASORI", 481, 606),
    "absorb_essence": ("ALTRO", 448, 553),
}


def font(percorso, dim, peso=None):
    f = ImageFont.truetype(percorso, dim)
    if peso:
        try:
            f.set_variation_by_axes([peso])
        except Exception:
            pass
    return f


# ---------------------------------------------------------------- icone

def prepara_icone():
    os.makedirs(ICONE_DIR, exist_ok=True)
    for nome, voce in RITAGLI.items():
        f, x, y, w, h = voce[:5]
        tutto = len(voce) > 5 and voce[5]
        im = Image.open(os.path.join(RADICE, "assets", "carte", f)).convert("RGB")
        m = 3
        cr = np.asarray(im.crop((x - m, y - m, x + w + m, y + h + m))).astype(np.float32)
        lum = cr.mean(axis=2)
        fondo = np.percentile(lum, 95)
        alfa = np.clip((fondo - lum) / max(1.0, fondo - 60.0), 0, 1)
        # tiene solo la componente principale (niente pezzi di lettere vicine)
        bw = (alfa > 0.35).astype(np.uint8)
        n, lab, st, _ = cv2.connectedComponentsWithStats(bw, 8)
        if n > 1 and not tutto:
            principale = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
            tieni = cv2.dilate((lab == principale).astype(np.uint8), np.ones((3, 3), np.uint8))
            alfa = alfa * tieni
        rgba = np.zeros((cr.shape[0], cr.shape[1], 4), np.uint8)
        rgba[..., :3] = INCHIOSTRO
        rgba[..., 3] = (alfa * 255).astype(np.uint8)
        Image.fromarray(rgba).save(os.path.join(ICONE_DIR, nome + ".png"))


def icona(nome, altezza):
    if nome in RITAGLI:
        im = Image.open(os.path.join(ICONE_DIR, nome + ".png"))
    else:
        im = Image.open(os.path.join(RADICE, "assets", "ui", "elementi", nome + ".png")).convert("RGBA")
    r = altezza / im.height
    return im.resize((max(1, round(im.width * r)), max(1, round(altezza))), Image.LANCZOS)


# ---------------------------------------------------------------- cancellazione

def cancella(img_bgr, maschera, raggio=4):
    maschera = cv2.dilate(maschera.astype(np.uint8) * 255, np.ones((5, 5), np.uint8))
    return cv2.inpaint(img_bgr, maschera, raggio, cv2.INPAINT_TELEA)


def maschera_scura(reg_bgr, soglia_scuro=150, sat=70):
    hsv = cv2.cvtColor(reg_bgr, cv2.COLOR_BGR2HSV)
    lum = cv2.cvtColor(reg_bgr, cv2.COLOR_BGR2GRAY)
    return (lum < soglia_scuro) | ((hsv[..., 1] > sat) & (hsv[..., 2] > 40))


# ---------------------------------------------------------------- impaginazione del testo

TOKEN = re.compile(r"\{(\w+)\}|\[|\]|\*|\s+|[^\s\{\[\]\*]+")


def parole(testo):
    """Sequenza di (tipo, valore, corsivo): tipo 'p' parola, 'i' icona, 's' spazio."""
    out = []
    corsivo = False
    grassetto = False
    testo = testo.replace("[", "[(").replace("]", ")]")
    for m in TOKEN.finditer(testo):
        t = m.group(0)
        if t == "*":
            grassetto = not grassetto
        elif t == "[":
            corsivo = True
        elif t == "]":
            corsivo = False
        elif m.group(1):
            out.append(("i", m.group(1), corsivo))
        elif t.isspace():
            out.append(("s", " ", corsivo))
        else:
            out.append(("p", t, "b" if grassetto else corsivo))
    return out


def fonte(fonti, stile):
    if stile == "b":
        return fonti["b"]
    return fonti["i"] if stile else fonti["r"]


def misura(pezzo, dim, fonti):
    tipo, v, cors = pezzo
    if tipo == "i":
        return icona(v, dim * 1.18).width + 2
    return fonte(fonti, cors).getlength(v)


def impagina(testo, larghezza, dim):
    """Divide in righe; restituisce lista di righe (liste di pezzi) per ogni paragrafo."""
    fonti = {"r": font(TESTO, dim), "i": font(TESTO_I, dim), "b": font(TESTO_B, dim)}
    righe = []
    for par in testo.split("\n"):
        # una parola e l'icona/punteggiatura attaccata restano insieme
        gruppi = []
        corrente = []
        for p in parole(par):
            if p[0] == "s":
                if corrente:
                    gruppi.append(corrente)
                corrente = []
            else:
                corrente.append(p)
        if corrente:
            gruppi.append(corrente)
        riga = []
        lr = 0.0
        spazio = fonti["r"].getlength(" ")
        for g in gruppi:
            lg = sum(misura(p, dim, fonti) for p in g)
            if riga and lr + spazio + lg > larghezza:
                righe.append(riga)
                riga, lr = [], 0.0
            if riga:
                riga.append(("s", " ", False))
                lr += spazio
            riga.extend(g)
            lr += lg
        righe.append(riga)
    return righe, fonti


def disegna_righe(img, righe, fonti, dim, cx, y, interlinea):
    d = ImageDraw.Draw(img)
    for riga in righe:
        lr = sum(misura(p, dim, fonti) for p in riga)
        x = cx - lr / 2
        for p in riga:
            tipo, v, cors = p
            w = misura(p, dim, fonti)
            if tipo == "i":
                ic = icona(v, dim * 1.18)
                img.alpha_composite(ic, (round(x + 1), round(y + dim * 0.52 - ic.height / 2 + dim * 0.08)))
            elif tipo == "p":
                d.text((x, y), v, font=fonte(fonti, cors), fill=INCHIOSTRO)
            x += w
        y += interlinea
    return y


def blocco(testo, larghezza, altezza, dim_max=33, dim_min=17):
    """Trova la dimensione più grande che entra; restituisce (scelte, dim, interlinea, altezza totale)."""
    scelte = testo.split("||")
    for dim in range(dim_max, dim_min - 1, -1):
        il = dim * 1.28
        sep = dim * 1.5
        impaginate = [impagina(s, larghezza, dim) for s in scelte]
        h = sum(len(r) * il for r, _ in impaginate) + sep * (len(scelte) - 1)
        if h <= altezza:
            return impaginate, dim, il, sep, h
    impaginate = [impagina(s, larghezza, dim_min) for s in scelte]
    il = dim_min * 1.28
    h = sum(len(r) * il for r, _ in impaginate) + dim_min * 1.5 * (len(scelte) - 1)
    return impaginate, dim_min, il, dim_min * 1.5, h


def disegna_blocco(img, testo, x0, x1, y0, y1, dim_max=33):
    imp, dim, il, sep, h = blocco(testo, x1 - x0, y1 - y0, dim_max)
    cx = (x0 + x1) / 2
    y = y0 + (y1 - y0 - h) / 2
    d = ImageDraw.Draw(img)
    for i, (righe, fonti) in enumerate(imp):
        if i > 0:
            # separatore «oppure» con due filetti
            fo = font(TESTO_I, round(dim * 0.95))
            t = "oppure"
            lt = fo.getlength(t)
            ym = y + sep / 2
            d.text((cx - lt / 2, ym - dim * 0.62), t, font=fo, fill=MARRONE)
            for s in (-1, 1):
                xa = cx + s * (lt / 2 + 8)
                xb = cx + s * (lt / 2 + 70)
                d.line([(xa, ym), (xb, ym)], fill=MARRONE, width=2)
                d.ellipse([xb - 3, ym - 3, xb + 3, ym + 3], fill=MARRONE)
            y += sep
        y = disegna_righe(img, righe, fonti, dim, cx, y, il)


# ---------------------------------------------------------------- carta

def sposta_banda(bgr, banda, it, carta, ytop, ybot):
    """La fascia «Se hai» sta dove la voleva il testo inglese: la sposta su o giù
    (allungando la pergamena sopra e comprimendo la fascia sotto, o viceversa)
    perché testo e soglia abbiano caratteri il più possibile grandi."""
    def dims(b):
        _, d1, _, _, _ = blocco(it["testo"], 436, b - 18 - (ytop + 4))
        _, d2, _, _, _ = blocco(it["soglia"], 436, ybot - 4 - (b + 56), 30)
        return min(d1, d2 * 1.08), d1, d2
    migliore, mval = banda, dims(banda)[0]
    for b in range(max(ytop + 80, banda - 160), min(ybot - 100, banda + 180) + 1, 4):
        v = dims(b)[0]
        if v > mval + 0.5 or (abs(v - mval) <= 0.5 and abs(b - banda) < abs(migliore - banda) and v >= mval):
            migliore, mval = b, v
    if migliore == banda:
        return bgr, banda
    d = migliore - banda
    sopra = bgr[ytop:banda - 14, 140:610]
    fascia = bgr[banda - 14:banda + 18, 140:610]
    sotto = bgr[banda + 18:ybot, 140:610]
    n_sopra = cv2.resize(sopra, (sopra.shape[1], sopra.shape[0] + d), interpolation=cv2.INTER_LINEAR)
    n_sotto = cv2.resize(sotto, (sotto.shape[1], sotto.shape[0] - d), interpolation=cv2.INTER_LINEAR)
    out = bgr.copy()
    y = ytop
    out[y:y + n_sopra.shape[0], 140:610] = n_sopra
    y += n_sopra.shape[0]
    out[y:y + fascia.shape[0], 140:610] = fascia
    y += fascia.shape[0]
    out[y:y + n_sotto.shape[0], 140:610] = n_sotto
    return out, migliore


def testo_centrato(img, testo, f, cx, y, colore, bordo=None, larghezza_bordo=0):
    d = ImageDraw.Draw(img)
    lt = f.getlength(testo)
    d.text((cx - lt / 2, y), testo, font=f, fill=colore, stroke_width=larghezza_bordo, stroke_fill=bordo)


def titolo_in_righe(titolo, larghezza, dim):
    f = font(TITOLO_FONT, dim, 600)
    parole_t = titolo.upper().split()
    righe, riga = [], ""
    for p in parole_t:
        prova = (riga + " " + p).strip()
        if riga and f.getlength(prova) > larghezza:
            righe.append(riga)
            riga = p
        else:
            riga = prova
    righe.append(riga)
    return righe, f


def rendi(carta, it, uscita):
    sorg = os.path.join(RADICE, carta["immagine"].replace("res://", ""))
    bgr = cv2.imread(sorg)
    h, w = bgr.shape[:2]
    assert (w, h) == (640, 896), sorg

    # 1. titolo bianco sul cartiglio
    x0, x1, y0, y1 = 150, 604, 34, 122
    reg = bgr[y0:y1, x0:x1]
    m = np.zeros(bgr.shape[:2], bool)
    m[y0:y1, x0:x1] = reg.min(axis=2) > 175
    bgr = cancella(bgr, m, 5)
    # 2. etichette VELOCITÀ / GITTATA / BERSAGLIO
    y0e, y1e = 444, 470
    reg = bgr[y0e:y1e, 142:608]
    m = np.zeros(bgr.shape[:2], bool)
    m[y0e:y1e, 142:608] = reg.min(axis=2) > 170
    bgr = cancella(bgr, m, 3)
    # zone da ripulire a mano (icone chiare che la maschera del testo non prende)
    for (cx0, cy0, cx1, cy1) in it.get("cancella", []):
        bordo = np.concatenate([bgr[cy0 - 4:cy0, cx0:cx1].reshape(-1, 3), bgr[cy1:cy1 + 4, cx0:cx1].reshape(-1, 3)])
        bordo = bordo[bordo.min(axis=1) > 190]
        if len(bordo):
            bgr[cy0:cy1, cx0:cx1] = np.median(bordo, axis=0).astype(np.uint8)
    # 3. testo del bersaglio
    bers = carta.get("bersaglio")
    bt = BERSAGLIO_TESTO.get(bers) if isinstance(bers, str) else None
    if carta["id"] in BERSAGLIO_PER_CARTA:
        bt = BERSAGLIO_PER_CARTA[carta["id"]]
    rossi = None
    if bt:
        _, bx0, bx1 = bt
        reg = bgr[472:520, bx0:bx1].astype(int)
        scuro = reg.mean(axis=2) < 120
        rosso = (reg[..., 2] - reg[..., 1] > 60)
        m = np.zeros(bgr.shape[:2], bool)
        m[472:520, bx0:bx1] = scuro & ~rosso
        if bers == "senza_invasori":
            rossi = (bgr[472:520, bx0:bx1].copy(), rosso)
        bgr = cancella(bgr, m, 3)
    # 4. testo e soglia
    soglia = bool(carta.get("soglie")) and "soglia" in it
    banda = it.get("_banda")
    ytop, ybot = 526, 846
    if soglia:
        sotto = bgr[banda - 12:846, 146:604]
        m = np.zeros(bgr.shape[:2], bool)
        m[ytop:banda - 16, 146:604] = maschera_scura(bgr[ytop:banda - 16, 146:604])
        # etichetta IF YOU HAVE (tra i filetti) e testo della soglia
        m[banda - 3:banda + 17, 300:452] = maschera_scura(bgr[banda - 3:banda + 17, 300:452], 160, 120)
        m[banda + 18:ybot, 146:604] = maschera_scura(bgr[banda + 18:ybot, 146:604])
    else:
        m = np.zeros(bgr.shape[:2], bool)
        m[ytop:ybot, 146:604] = maschera_scura(bgr[ytop:ybot, 146:604])
    bgr = cancella(bgr, m, 6)

    if soglia:
        bgr, banda = sposta_banda(bgr, banda, it, carta, ytop, ybot)

    img = Image.fromarray(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)).convert("RGBA")
    if rossi:
        reg, rosso = rossi
    d = ImageDraw.Draw(img)

    # titolo
    for dim in range(40, 22, -1):
        righe, f = titolo_in_righe(it["titolo"], 420, dim)
        if len(righe) <= 2 and all(f.getlength(r) <= 420 for r in righe):
            break
    il = dim * 1.12
    ytit = 78 - il * len(righe) / 2 - dim * 0.12
    for r in righe:
        testo_centrato(img, r, f, 380, ytit, (255, 252, 244), (60, 36, 20), 2)
        ytit += il
    # etichette
    fe = font(TITOLO_FONT, 17, 600)
    etich_b = "BERSAGLIO" if bers in ("spirito", "altro_spirito", "io") else "TERRA BERSAGLIO"
    for t, cx in (("VELOCITÀ", 205), ("GITTATA", 364), (etich_b, 528)):
        testo_centrato(img, t, fe, cx, 445, (255, 250, 238), (40, 26, 16), 1)
    if bt:
        tb, bx0, bx1 = bt
        fb = font(TITOLO_FONT, 20, 600)
        while fb.getlength(tb) > bx1 - bx0 - 8:
            fb = font(TITOLO_FONT, fb.size - 1, 600)
        testo_centrato(img, tb, fb, (bx0 + bx1) / 2, 482, INCHIOSTRO)
        if rossi:
            arr = np.asarray(img).copy()
            sub = arr[472:520, bx0:bx1]
            sub[rosso, :3] = reg[rosso][:, ::-1]
            img = Image.fromarray(arr)

    # testo principale
    if soglia:
        disegna_blocco(img, it["testo"], 158, 594, ytop + 4, banda - 18)
        fe2 = font(TITOLO_FONT, 17, 600)
        testo_centrato(img, "SE HAI", fe2, 376, banda - 4, (70, 44, 26))
        # elementi della soglia
        el = carta["soglie"][0]["el"]
        dim_el = 32
        fn = font(TESTO_B, 33)
        pezzi = []
        for e, n in el.items():
            pezzi.append(("n", str(n)))
            pezzi.append(("e", e))
        larg = sum(fn.getlength(v) + 2 if t == "n" else dim_el + 10 for t, v in pezzi) + fn.getlength(":")
        x = 376 - larg / 2
        ye = banda + 18
        for t, v in pezzi:
            if t == "n":
                ImageDraw.Draw(img).text((x, ye - 4), v, font=fn, fill=INCHIOSTRO)
                x += fn.getlength(v) + 2
            else:
                ic = icona(v, dim_el + 4)
                img.alpha_composite(ic, (round(x), round(ye)))
                x += dim_el + 10
        ImageDraw.Draw(img).text((x - 4, ye - 4), ":", font=fn, fill=INCHIOSTRO)
        disegna_blocco(img, it["soglia"], 158, 594, banda + 56, ybot - 4, 30)
    else:
        disegna_blocco(img, it["testo"], 158, 594, ytop + 6, ybot - 6)

    os.makedirs(os.path.dirname(uscita), exist_ok=True)
    img.convert("RGB").save(uscita, quality=84, optimize=True)


ZONE_PAURA = [(214, 352), (470, 612), (722, 852)]


def rendi_paura(carta, it, uscita, zone=None):
    """Carta Paura: titolo e i tre livelli di Terrore."""
    zone = zone or ZONE_PAURA
    sorg = os.path.join(RADICE, carta["immagine"].replace("res://", ""))
    bgr = cv2.imread(sorg)
    m = np.zeros(bgr.shape[:2], bool)
    m[38:118, 50:590] = bgr[38:118, 50:590].min(axis=2) > 175
    for a, b in zone:
        lum = cv2.cvtColor(bgr[a:b, 50:590], cv2.COLOR_BGR2GRAY)
        m[a:b, 30:612] = bgr[a:b, 30:612].mean(axis=2) < 135
    bgr = cancella(bgr, m, 6)
    img = Image.fromarray(cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)).convert("RGBA")
    for dim in range(42, 22, -1):
        righe, f = titolo_in_righe(it["titolo"], 520, dim)
        if len(righe) == 1 or (len(righe) == 2 and dim <= 34):
            break
    il = dim * 1.1
    y = 76 - il * len(righe) / 2 - dim * 0.1
    for r in righe:
        testo_centrato(img, r, f, 320, y, (255, 252, 244), (60, 36, 20), 2)
        y += il
    for (a, b), testo in zip(zone, it["livelli"]):
        disegna_blocco(img, testo, 70, 570, a + 4, b - 6, 34)
    os.makedirs(os.path.dirname(uscita), exist_ok=True)
    img.convert("RGB").save(uscita, quality=84, optimize=True)


def main():
    carte = json.load(open(os.path.join(RADICE, "dati", "poteri_base.json")))["carte"]
    testi = json.load(open(os.path.join(RADICE, "dati", "carte_it.json")))["carte"]
    bande = json.load(open(os.path.join(RADICE, "tools", "bande_soglia.json")))
    prepara_icone()
    scelte = set(sys.argv[1:])
    for c in carte:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi[c["id"]])
        it["_banda"] = bande.get(c["id"])
        cartella = os.path.basename(os.path.dirname(c["immagine"].replace("res://", "")))
        rendi(c, it, os.path.join(RADICE, "assets", "carte_it", cartella, c["id"] + ".jpg"))
        print("ok", c["id"])
    mazzi = json.load(open(os.path.join(RADICE, "dati", "mazzi_base.json")))
    testi_p = json.load(open(os.path.join(RADICE, "dati", "carte_it.json")))["paura"]
    for c in mazzi["paura"]:
        if scelte and c["id"] not in scelte:
            continue
        rendi_paura(c, testi_p[c["id"]], os.path.join(RADICE, "assets", "carte_it", "paura", c["id"] + ".jpg"))
        print("ok", c["id"])
    # Branch & Claw: titoli da dati/bc.json, testi da tools/bc/testi_it.json
    bc = json.load(open(os.path.join(RADICE, "dati", "bc.json")))
    testi_bc = json.load(open(os.path.join(RADICE, "tools", "bc", "testi_it.json")))
    bande_bc = json.load(open(os.path.join(RADICE, "tools", "bc", "bande_bc.json")))
    for c in bc["poteri"]:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi_bc["carte"][c["id"]])
        it["titolo"] = bc["italiano"][c["id"]]["titolo"]
        it["_banda"] = bande_bc.get(c["id"])
        rendi(c, it, os.path.join(RADICE, "assets", "carte_it", "bc", c["id"] + ".jpg"))
        print("ok", c["id"])
    for c in bc["paura"]:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi_bc["paura"][c["id"]])
        it["titolo"] = bc["italiano"][c["id"]]["titolo"]
        rendi_paura(c, it, os.path.join(RADICE, "assets", "carte_it", "bc", c["id"] + ".jpg"))
        print("ok", c["id"])

    # Feather & Flame: stessa procedura, testi in tools/ff
    ff = json.load(open(os.path.join(RADICE, "dati", "ff.json")))
    testi_ff = json.load(open(os.path.join(RADICE, "tools", "ff", "testi_it.json")))
    bande_ff = json.load(open(os.path.join(RADICE, "tools", "ff", "bande_ff.json")))
    for c in ff["poteri"]:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi_ff["carte"][c["id"]])
        it["titolo"] = ff["italiano"][c["id"]]["titolo"]
        it["_banda"] = bande_ff.get(c["id"])
        rendi(c, it, os.path.join(RADICE, "assets", "carte_it", "ff", c["id"] + ".jpg"))
        print("ok", c["id"])
    for c in ff["paura"]:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi_ff["paura"][c["id"]])
        it["titolo"] = ff["italiano"][c["id"]]["titolo"]
        rendi_paura(c, it, os.path.join(RADICE, "assets", "carte_it", "ff", c["id"] + ".jpg"))
        print("ok", c["id"])

    # Jagged Earth: stessa procedura, testi in tools/je
    je = json.load(open(os.path.join(RADICE, "dati", "je.json")))
    testi_je = json.load(open(os.path.join(RADICE, "tools", "je", "testi_it.json")))
    bande_je = json.load(open(os.path.join(RADICE, "tools", "je", "bande_je.json")))
    for c in je["poteri"]:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi_je["carte"][c["id"]])
        it["titolo"] = je["italiano"][c["id"]]["titolo"]
        it["_banda"] = bande_je.get(c["id"])
        rendi(c, it, os.path.join(RADICE, "assets", "carte_it", "je", c["id"] + ".jpg"))
        print("ok", c["id"])
    for c in je["paura"]:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi_je["paura"][c["id"]])
        it["titolo"] = je["italiano"][c["id"]]["titolo"]
        rendi_paura(c, it, os.path.join(RADICE, "assets", "carte_it", "je", c["id"] + ".jpg"))
        print("ok", c["id"])
    main_hz(scelte)
    main_ni(scelte)


def main_ni(scelte):
    # Nature Incarnate: Poteri Maggiori e carte Paura, testi in tools/ni
    ni = json.load(open(os.path.join(RADICE, "dati", "ni.json")))
    testi_ni = json.load(open(os.path.join(RADICE, "tools", "ni", "testi_it.json")))
    pb = os.path.join(RADICE, "tools", "ni", "bande_ni.json")
    bande_ni = json.load(open(pb)) if os.path.exists(pb) else {}
    for c in ni["poteri"]:
        if c["id"] not in testi_ni["carte"] or (scelte and c["id"] not in scelte):
            continue
        it = dict(testi_ni["carte"][c["id"]])
        it["titolo"] = ni["italiano"][c["id"]]["titolo"]
        it["_banda"] = bande_ni.get(c["id"])
        rendi(c, it, os.path.join(RADICE, "assets", "carte_it", "ni", c["id"] + ".jpg"))
        print("ok", c["id"])
    for c in ni["paura"]:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi_ni["paura"][c["id"]])
        it["titolo"] = ni["italiano"][c["id"]]["titolo"]
        rendi_paura(c, it, os.path.join(RADICE, "assets", "carte_it", "ni", c["id"] + ".jpg"), [(216, 352), (460, 606), (700, 872)])
        print("ok", c["id"])


def main_hz(scelte):
    # Horizons: solo carte uniche, testi in tools/hz
    hz = json.load(open(os.path.join(RADICE, "dati", "hz.json")))
    testi_hz = json.load(open(os.path.join(RADICE, "tools", "hz", "testi_it.json")))
    bande_hz = json.load(open(os.path.join(RADICE, "tools", "hz", "bande_hz.json")))
    for c in hz["poteri"]:
        if scelte and c["id"] not in scelte:
            continue
        it = dict(testi_hz["carte"][c["id"]])
        it["titolo"] = hz["italiano"][c["id"]]["titolo"]
        it["_banda"] = bande_hz.get(c["id"])
        rendi(c, it, os.path.join(RADICE, "assets", "carte_it", "hz", c["id"] + ".jpg"))
        print("ok", c["id"])


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--ni":
        prepara_icone()
        main_ni(set(sys.argv[2:]))
    else:
        main()
