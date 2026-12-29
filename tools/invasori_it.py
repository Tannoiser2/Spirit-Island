#!/usr/bin/env python3
"""Carte Invasore in italiano: le iniziali dei terreni diventano quelle italiane
(J->G Giungla, S->D Deserto, W->P Palude, M resta M Montagna; «Coastal Lands» -> «Terre costiere»).
Le lettere originali si tolgono con l'inpainting e si ridisegnano nello stesso grigio a rilievo."""
import os, glob
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(R, "assets/carte/invasori")
OUT = os.path.join(R, "assets/carte_it/invasori")
FONT = os.path.join(R, "tools/font_carte/Oswald.ttf")
LETTERA = {"j": "G", "s": "D", "w": "P", "m": "M"}


def maschera(img, box):
    a = np.asarray(img).astype(int)
    h, w = a.shape[:2]
    x0, y0, x1, y1 = int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)
    reg = a[y0:y1, x0:x1]
    sat = reg.max(axis=2) - reg.min(axis=2)
    lum = reg.mean(axis=2)
    m = ((sat < 32) & (lum > 110)) | ((sat < 40) & (lum < 95) & (lum > 30))
    full = np.zeros((h, w), np.uint8)
    full[y0:y1, x0:x1] = m.astype(np.uint8) * 255
    # solo le macchie grandi (le lettere), poi un po' più larghe per prendere l'ombra
    n, lab, stats, _ = cv2.connectedComponentsWithStats(full)
    keep = np.zeros_like(full)
    for i in range(1, n):
        x, y, ww, hh = stats[i, 0], stats[i, 1], stats[i, 2], stats[i, 3]
        tocca = x <= x0 or y <= y0 or x + ww >= x1 or y + hh >= y1
        if stats[i, cv2.CC_STAT_AREA] > 120 and not tocca:
            keep[lab == i] = 255
    return cv2.dilate(keep, np.ones((11, 11), np.uint8)), (x0, y0, x1, y1)


def disegna(img, testo, box, dim):
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, dim)
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    righe = testo.split("\\n")
    alt = dim * 1.05
    y = cy - alt * len(righe) / 2
    for r in righe:
        w = d.textlength(r, font=f)
        # ombra scura sotto, poi la lettera grigia con contorno: come il rilievo dell'originale
        d.text((cx - w / 2 + 3, y + 4), r, font=f, fill=(60, 52, 46))
        d.text((cx - w / 2, y), r, font=f, fill=(184, 178, 170), stroke_width=3, stroke_fill=(78, 70, 62))
        y += alt


def converti(path):
    cid = os.path.splitext(os.path.basename(path))[0]
    img = Image.open(path).convert("RGB")
    lett = [c for c in cid if c in "jswmc"]
    if cid == "c":
        zone = [((0.085, 0.33, 0.915, 0.63), "TERRE\\nCOSTIERE", 0.105)]
    elif len(lett) == 1:
        zone = [((0.2, 0.075, 0.8, 0.37), LETTERA[lett[0]], 0.2)]
    else:
        zone = [((0.22, 0.075, 0.78, 0.35), LETTERA[lett[0]], 0.17), ((0.22, 0.58, 0.78, 0.86), LETTERA[lett[1]], 0.17)]
    zone = [z for z in zone if not (len(z[1]) == 1 and z[1] == "M")]
    a = cv2.cvtColor(np.asarray(img), cv2.COLOR_RGB2BGR)
    boxes = []
    for box, testo, k in zone:
        m, px = maschera(img, box)
        a = cv2.inpaint(a, m, 9, cv2.INPAINT_TELEA)
        boxes.append((px, testo, k))
    img = Image.fromarray(cv2.cvtColor(a, cv2.COLOR_BGR2RGB))
    for px, testo, k in boxes:
        disegna(img, testo, px, int(img.height * k))
    img.save(os.path.join(OUT, cid + ".jpg"), quality=90)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for p in sorted(glob.glob(os.path.join(SRC, "*.jpg"))):
        converti(p)
    print(sorted(os.listdir(OUT)))
