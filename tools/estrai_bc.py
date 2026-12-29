# Estrazione di Branch & Claw dal modulo TTS (da eseguire in _estrazione accanto a ender.json).
import json,zipfile,re,io,os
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
def slug(s): return re.sub('[^a-z0-9]+','_',(s or '').lower()).strip('_')
OUT='bc'; man=[]; miss=[]
def save(im,cat,name,suffix=''):
    os.makedirs(f'{OUT}/{cat}',exist_ok=True)
    p=f'{OUT}/{cat}/{slug(name)}{suffix}.png'
    if im.width>1600: im=im.resize((1600,int(im.height*1600/im.width)),Image.LANCZOS)
    im.save(p,optimize=True); return p
def card(c,cat,extra=None,nome=None):
    cid=c.get('CardID'); deck=str(cid//100); i=cid%100
    cd=c['CustomDeck'][deck]
    sh=img(cd["FaceURL"])
    nome=nome or c.get('Nickname') or str(cid)
    if sh is None: miss.append(nome); return
    w=sh.width//cd['NumWidth']; h=sh.height//cd['NumHeight']
    x=(i%cd['NumWidth'])*w; y=(i//cd['NumWidth'])*h
    p=save(sh.crop((x,y,x+w,y+h)),cat,nome)
    e={'cat':cat,'name':nome,'file':p,'tags':c.get('Tags'),'desc':c.get('Description'),'gm':c.get('GMNotes')}
    if extra: e.update(extra)
    man.append(e)
def tile(o,cat,name=None):
    ci=o.get('CustomImage',{}); name=name or o.get('Nickname')
    a=img(ci.get('ImageURL',''))
    if a is None: miss.append(name); return
    e={'cat':cat,'name':name,'file':save(a,cat,name)}
    if ci.get('ImageSecondaryURL'):
        b=img(ci['ImageSecondaryURL'])
        if b: e['retro']=save(b,cat,name,'_retro')
    man.append(e)
def walkcards(o):
    if o['Name'] in('Card','CardCustom'): yield o
    for c in o.get('ContainedObjects') or []: yield from walkcards(c)
def find(o,nick):
    if isinstance(o,dict):
        if o.get('Nickname')==nick: yield o
        for k in ('ContainedObjects','States'):
            v=o.get(k)
            if isinstance(v,dict): v=list(v.values())
            for c in v or []: yield from find(c,nick)
    elif isinstance(o,list):
        for c in o: yield from find(c,nick)
bc=next(find(top,'Branch & Claw'))
CAT={'Major Powers':'poteri_maggiori','Minor Powers':'poteri_minori','Fear':'paura','Events':'eventi','Blight Cards':'flagello'}
nev=0
for c in bc['ContainedObjects']:
    cat=CAT.get(c.get('Nickname'),'eventi')
    for x in walkcards(c):
        nome=x.get('Nickname')
        if not nome:
            nev+=1; nome='evento_%02d'%nev
        card(x,cat,nome=nome)
for n in ('France',): 
    for o in find(top,n):
        if o['Name']=='CardCustom': card(o,'avversari'); break
for n in ('Ward the Shores','Powers Long Forgotten','Rituals of the Destroying Flame','Second Wave'):
    for o in find(top,n):
        if o['Name']=='CardCustom': card(o,'scenari'); break
for o in top:
    if o.get('Description')=='B&C' and o['Name']=='Custom_Model_Bag':
        sp=o['Nickname']
        nt=0
        for c in o['ContainedObjects']:
            if c['Name']=='Custom_Tile':
                tile(c,'spiriti/'+slug(sp),'plancia' if nt==0 else 'tessera_%d_%s'%(nt,slug(c.get('Nickname'))))
                nt+=1
            elif c['Name'] in ('Card','CardCustom'): card(c,'spiriti/'+slug(sp),{'spirito':sp})
            else: man.append({'cat':'spiriti/'+slug(sp),'name':c.get('Nickname'),'tipo':c['Name']})
# segnalini: immagini dei modelli/tessere
for n in ('Beasts','Disease','Strife','Wilds','Badlands'):
    for o in top:
        if o.get('Nickname')==n:
            cm=o.get('CustomMesh') or {}; ci=o.get('CustomImage') or {}
            for c in (o.get('ContainedObjects') or [o]):
                cm=c.get('CustomMesh') or cm; ci=c.get('CustomImage') or ci
            url=cm.get('DiffuseURL') or ci.get('ImageURL','')
            a=img(url) if url else None
            if a: man.append({'cat':'segnalini','name':n,'file':save(a,'segnalini',n)})
            else: miss.append('seg '+n)
            break
json.dump(man,open(f'{OUT}/manifest.json','w'),indent=1,ensure_ascii=False)
print(len(man),'oggetti; mancanti',miss)
