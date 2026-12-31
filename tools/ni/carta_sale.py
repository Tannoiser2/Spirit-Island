#!/usr/bin/env python3
"""Carta Invasore «Depositi di Sale» (Asburgo minerario, livello 4): dalla carta Terre Costiere
l'acqua diventa sale bianco-grigio, col titolo e le terre che indica in italiano."""
import os
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FONT = os.path.join(R, "tools/font_carte/Oswald.ttf")
src = Image.open(os.path.join(R, "assets/carte/invasori/c.jpg")).convert("RGB")
a = cv2.cvtColor(np.asarray(src), cv2.COLOR_RGB2HSV).astype(np.float32)
blu = (a[..., 0] > 85) & (a[..., 0] < 120) & (a[..., 1] > 60)
# sale: senza colore, chiaro, con le onde che diventano venature grigie
a[..., 1] = np.where(blu, a[..., 1] * 0.08, a[..., 1])
a[..., 2] = np.where(blu, np.clip(a[..., 2] * 0.82 + 30, 0, 255), a[..., 2])
img = Image.fromarray(cv2.cvtColor(a.astype(np.uint8), cv2.COLOR_HSV2RGB))
w, h = img.size
# via il titolo: dentro la sagoma i pixel non d'acqua (le lettere) prendono la tessitura spostata in su
arr = np.asarray(img).copy()
m = blu.astype(np.uint8) * 255
interno = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((61, 61), np.uint8)) > 0
interno &= cv2.erode(cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((61, 61), np.uint8)), np.ones((27, 27), np.uint8)) > 0
buchi = interno & ~blu
buchi = cv2.dilate(buchi.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool) & interno
ys, xs = np.nonzero(buchi)
for sp in [int(h * 0.26), -int(h * 0.3), int(h * 0.4)]:
    yy = ys - sp
    ok = (yy >= 0) & (yy < h)
    ok[ok] &= blu[yy[ok], xs[ok]] & ~buchi[yy[ok], xs[ok]]
    arr[ys[ok], xs[ok]] = arr[yy[ok], xs[ok]]
    resto = ~ok
    ys, xs = ys[resto], xs[resto]
img = Image.fromarray(arr)
d = ImageDraw.Draw(img)
def scrivi(testo, cy, dim, colore=(184, 178, 170), ombra=True):
    f = ImageFont.truetype(FONT, dim)
    for r in testo.split("\n"):
        tw = d.textlength(r, font=f)
        if ombra:
            d.text((w / 2 - tw / 2 + 3, cy + 4), r, font=f, fill=(60, 52, 46))
        d.text((w / 2 - tw / 2, cy), r, font=f, fill=colore, stroke_width=3, stroke_fill=(78, 70, 62))
        cy += dim * 1.05
scrivi("DEPOSITI\nDI SALE", int(h * 0.30), int(h * 0.1))
f2 = ImageFont.truetype(FONT, int(h * 0.032))
righe = ["Devastazione: terre Miniera", "Costruzione ed Esplorazione:", "terre non Miniera"]
cy = int(h * 0.56)
for r in righe:
    tw = d.textlength(r, font=f2)
    d.rounded_rectangle((w / 2 - tw / 2 - 8, cy - 2, w / 2 + tw / 2 + 8, cy + h * 0.04), 6, fill=(240, 236, 228))
    d.text((w / 2 - tw / 2, cy), r, font=f2, fill=(52, 40, 30))
    cy += int(h * 0.047)
for cartella in ["assets/carte/invasori", "assets/carte_it/invasori"]:
    img.save(os.path.join(R, cartella, "sale.jpg"), quality=90)
print("ok")
