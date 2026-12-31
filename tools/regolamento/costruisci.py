#!/usr/bin/env python3
"""Regolamento illustrato in italiano -> dati/regolamento.json e assets/regolamento/libri/*.jpg.

Ogni capitolo sta in tools/regolamento/<libro>.json: pagine con titolo, testo e immagine.
L'immagine è un percorso res:// oppure un ritaglio di una pagina dei regolamenti originali
«rN:pagina:x0,y0,x1,y1» (frazioni della pagina), preso dalle pagine renderizzate a 150 dpi
in RENDER/rN/p-XX.png (i PDF stanno sul SABRENT in _estrazione/regolamenti).

Uso: python3 tools/regolamento/costruisci.py [cartella_render]"""
import glob, hashlib, json, os, sys

from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.dirname(os.path.dirname(QUI))
RENDER = sys.argv[1] if len(sys.argv) > 1 else "/tmp/reg"
ORDINE = ["base", "bc", "ff", "je", "hz", "ni", "digitale"]
OUT = os.path.join(RADICE, "assets", "regolamento", "libri")
os.makedirs(OUT, exist_ok=True)


def ritaglio(spec):
    pdf, pag, box = spec.split(":")
    x0, y0, x1, y1 = [float(v) for v in box.split(",")]
    nome = "%s_%02d_%s.jpg" % (pdf, int(pag), hashlib.md5(box.encode()).hexdigest()[:6])
    dest = os.path.join(OUT, nome)
    if not os.path.exists(dest):
        cand = glob.glob(os.path.join(RENDER, pdf, "p-%02d.png" % int(pag))) + glob.glob(os.path.join(RENDER, pdf, "p-%d.png" % int(pag)))
        im = Image.open(cand[0]).convert("RGB")
        w, h = im.size
        im = im.crop((int(x0 * w), int(y0 * h), int(x1 * w), int(y1 * h)))
        if max(im.size) > 1100:
            r = 1100 / max(im.size)
            im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
        im.save(dest, quality=80)
    return "res://assets/regolamento/libri/" + nome


pagine = []
capitoli = []
for libro in ORDINE:
    f = os.path.join(QUI, libro + ".json")
    if not os.path.exists(f):
        continue
    d = json.load(open(f))
    capitoli.append({"titolo": d["capitolo"], "pagina": len(pagine)})
    for pg in d["pagine"]:
        img = pg["img"]
        if not img.startswith("res://"):
            img = ritaglio(img)
        else:
            assert os.path.exists(os.path.join(RADICE, img[6:])), img
        pagine.append({"titolo": pg["titolo"], "immagine": img, "testo": pg["testo"], "capitolo": d["capitolo"]})

usate = {os.path.basename(p["immagine"]) for p in pagine}
for f in glob.glob(os.path.join(OUT, "*.jpg")):
    if os.path.basename(f) not in usate:
        os.remove(f)
json.dump({"nota": "Generato da tools/regolamento/costruisci.py", "capitoli": capitoli, "pagine": pagine},
          open(os.path.join(RADICE, "dati", "regolamento.json"), "w"), ensure_ascii=False, indent=1)
print(len(pagine), "pagine,", len(capitoli), "capitoli")
