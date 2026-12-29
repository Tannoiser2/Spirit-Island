import json,zipfile,re,io,os,sys
from PIL import Image
Z=zipfile.ZipFile("../Ender's Spirit Island Collection (3630035695).ttsmod")
idx={}
for n in Z.namelist():
    if n.startswith('Mods/Images/'):
        idx[os.path.splitext(os.path.basename(n))[0]]=n
d=json.load(open('ender.json'));top=d['ObjectStates']
cache={}
def img(url):
    k=re.sub('[^A-Za-z0-9]','',url)
    if k not in idx: return None
    if k not in cache: cache[k]=Image.open(io.BytesIO(Z.read(idx[k]))).convert('RGBA')
    return cache[k]
def slug(s): return re.sub('[^a-z0-9]+','_',s.lower()).strip('_')
OUT='base'; man=[]; miss=[]
def save(im,cat,name,suffix=''):
    os.makedirs(f'{OUT}/{cat}',exist_ok=True)
    p=f'{OUT}/{cat}/{slug(name)}{suffix}.png'
    if im.width>1600: im=im.resize((1600,int(im.height*1600/im.width)),Image.LANCZOS)
    im.save(p,optimize=True); return p
def card(c,cat,extra=None):
    cid=c.get('CardID'); deck=str(cid//100); i=cid%100
    cd=c['CustomDeck'][deck]
    pp=f"{OUT}/{cat}/{slug(c.get('Nickname') or str(cid))}.png"
    def ok(q):
        try:
            Image.open(q).load(); return True
        except Exception: return False
    if os.path.exists(pp) and ok(pp):
        e={'cat':cat,'name':c.get('Nickname'),'file':pp,'tags':c.get('Tags'),'desc':c.get('Description')}
        if extra: e.update(extra)
        man.append(e); return
    print("carico",c.get("Nickname"),flush=True); sh=img(cd["FaceURL"])
    if sh is None: miss.append(c.get('Nickname')); return
    w=sh.width//cd['NumWidth']; h=sh.height//cd['NumHeight']
    x=(i%cd['NumWidth'])*w; y=(i//cd['NumWidth'])*h
    p=save(sh.crop((x,y,x+w,y+h)),cat,c.get('Nickname') or str(cid))
    e={'cat':cat,'name':c.get('Nickname'),'file':p,'tags':c.get('Tags'),'desc':c.get('Description')}
    if extra: e.update(extra)
    man.append(e)
def tile(o,cat,name=None):
    ci=o.get('CustomImage',{}); name=name or o.get('Nickname')
    a=img(ci.get('ImageURL','')); 
    if a is None: miss.append(name); return
    e={'cat':cat,'name':name,'file':save(a,cat,name)}
    if ci.get('ImageSecondaryURL'):
        b=img(ci['ImageSecondaryURL'])
        if b: e['retro']=save(b,cat,name,'_retro')
    man.append(e)
def walkcards(o):
    if o['Name'] in('Card','CardCustom'): yield o
    for c in o.get('ContainedObjects') or []: yield from walkcards(c)
def top1(n,types=None):
    for o in top:
        if o.get('Nickname')==n and (types is None or o['Name'] in types): return o
D=('Deck','DeckCustom')
for c in walkcards(top1('Minor Powers',D)): card(c,'poteri_minori')
MAJ=[]; f=False
for c in walkcards(top1('Major Powers',D)):
    if c['Nickname']=='Accelerated Rot': f=True
    if f: card(c,'poteri_maggiori')
for c in walkcards(top1('Fear',D)): card(c,'paura')
for n in ('Terror II','Terror III'): card(top1(n),'paura_divisori')
for st in ('Stage I','Stage II','Stage III'):
    for c in walkcards(top1(st,D)): card(c,'invasori',{'fase':st})
tile(top1('Invader Board'),'plance','Plancia Invasori')
for c in walkcards(top1('Blight Cards',D)):
    if 'Blighted Island' in (c.get('Nickname') or ''): card(c,'flagello')
for n in ('England','Prussia','Sweden'): card(top1(n),'avversari')
for n in ('Blitz',"Guard the Isle's Heart",'Rituals of Terror','Dahan Insurrection'): card(top1(n),'scenari')
for o in top1('Balanced Boards')['ContainedObjects']:
    if o['Nickname'] in 'ABCD': tile(o,'isole','Isola '+o['Nickname'])
for o in top:
    if o.get('Description')=='Base' and o['Name']=='Custom_Model_Bag':
        sp=o['Nickname']
        for c in o['ContainedObjects']:
            if c['Name']=='Custom_Tile': tile(c,'spiriti/'+slug(sp),'plancia')
            elif c['Name'] in ('Card','CardCustom'): card(c,'spiriti/'+slug(sp),{'spirito':sp})
            else: man.append({'cat':'spiriti/'+slug(sp),'name':c.get('Nickname'),'tipo':c['Name']})
json.dump(man,open(f'{OUT}/manifest.json','w'),indent=1,ensure_ascii=False)
print(len(man),'oggetti; mancanti',miss)
