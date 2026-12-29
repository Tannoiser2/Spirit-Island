#!/usr/bin/env python3
"""Costruisce dati/bc.json (Branch & Claw) e copia le immagini delle carte e delle plance."""
import json, os, sys, shutil
from PIL import Image
QUI=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(os.path.dirname(QUI))
sys.path.insert(0, QUI)
from minori import MINORI
from maggiori import MAGGIORI
from spiriti import CARTE, SPIRITI, REGOLE
from paura import PAURA
SRC=sys.argv[1] if len(sys.argv)>1 else '/home/claude/bc_src/bc'
OUT=os.path.join(R,'assets/carte/bc'); os.makedirs(OUT,exist_ok=True)
def carta(src, cid):
    if os.path.exists(src):
        im=Image.open(src).convert('RGB').resize((640,896),Image.LANCZOS)
        im.save(os.path.join(OUT,cid+'.jpg'),quality=86)
    return 'res://assets/carte/bc/%s.jpg'%cid
for c in MINORI: c['immagine']=carta(f'{SRC}/poteri_minori/{c["id"]}.png',c['id'])
for c in MAGGIORI: c['immagine']=carta(f'{SRC}/poteri_maggiori/{c["id"]}.png',c['id'])
for sid in SPIRITI:
    for c in CARTE:
        p=f'{SRC}/spiriti/{sid}/{c["id"]}.png'
        if os.path.exists(p): c['immagine']=carta(p,c['id'])
    d=os.path.join(R,'assets/spiriti',sid); os.makedirs(d,exist_ok=True)
    for f in ['plancia','plancia_retro']:
        im=Image.open(f'{SRC}/spiriti/{sid}/{f}.png').convert('RGB').resize((1400,932),Image.LANCZOS)
        im.save(os.path.join(d,f+'.webp'),quality=90)
    im=Image.open(f'{SRC}/spiriti/{sid}/plancia.png').convert('RGB')
    W,H=im.size
    r=im.crop((int(W*0.012),int(H*0.012),int(W*0.375),int(H*0.53))).resize((300,284),Image.LANCZOS)
    r.save(os.path.join(d,'ritratto.webp'),quality=88)
    SPIRITI[sid]['plancia']='res://assets/spiriti/%s/plancia.webp'%sid
for c in PAURA: c['immagine']=carta(f'{SRC}/paura/{c["id"]}.png',c['id'])
dati={"poteri":MINORI+MAGGIORI+CARTE,"paura":PAURA,"spiriti":SPIRITI,"regole_speciali":REGOLE}
old=os.path.join(R,'dati/bc.json')
if os.path.exists(old):
    dati["italiano"]=json.load(open(old)).get("italiano",{})
json.dump(dati,open(old,'w'),ensure_ascii=False,indent=1)
print(len(MINORI),'minori',len(MAGGIORI),'maggiori',len(CARTE),'uniche',len(PAURA),'paura')
