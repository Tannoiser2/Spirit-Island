#!/usr/bin/env python3
"""Immagini di uno Spirito di Nature Incarnate dall'estrazione TTS: plancia, retro, ritratto e carte uniche.
Uso: assets_spirito.py <sid> <x0,y0,x1,y1 del ritratto sulla plancia 1600x1066>"""
import os, sys, glob
from PIL import Image, ImageFile
ImageFile.LOAD_TRUNCATED_IMAGES = True
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = "/tmp/hzni/hzni/ni"
sid = sys.argv[1]
box = tuple(int(v) for v in sys.argv[2].split(","))
out = os.path.join(R, "assets", "spiriti", sid)
os.makedirs(out, exist_ok=True)
pl = Image.open(os.path.join(SRC, sid, "plancia.png")).convert("RGB")
pl.resize((1400, 932), Image.LANCZOS).save(os.path.join(out, "plancia.webp"), quality=88)
retro = os.path.join(SRC, sid, "plancia_retro.png")
try:
    Image.open(retro).convert("RGB").resize((1400, 932), Image.LANCZOS).save(os.path.join(out, "plancia_retro.webp"), quality=85)
except Exception:
    pl.resize((1400, 932), Image.LANCZOS).save(os.path.join(out, "plancia_retro.webp"), quality=85)
pl.crop(box).resize((300, 284), Image.LANCZOS).save(os.path.join(out, "ritratto.webp"), quality=88)
for f in glob.glob(os.path.join(SRC, sid, "*.png")):
    n = os.path.basename(f)[:-4]
    if n.startswith("plancia"):
        continue
    Image.open(f).convert("RGB").resize((640, 896), Image.LANCZOS).save(os.path.join(R, "assets", "carte", "ni", n + ".jpg"), quality=88)
print("ok", sid)
