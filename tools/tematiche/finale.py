import json,cv2,numpy as np
from layout import TL,P
terre=json.load(open('/tmp/tem/terre.json'))
tts=json.load(open('/home/claude/tem/tts_tematiche.json'))
LET={'w':'O','e':'X','ne':'Q','nw':'P','se':'V','sw':'U'}
NOME={'O':'Ovest','X':'Est','Q':'Nordest','P':'Nordovest','V':'Sudest','U':'Sudovest'}
TTSK={'O':'W','X':'E','Q':'NE','P':'NW','V':'SE','U':'SW'}
POS={'w':0,'e':1,'se':2,'sw':3,'nw':4,'ne':5}
CORR={'O6':'montagna','X7':'montagna','P5':'montagna','P8':'montagna','P9':'montagna','Q1':'deserto','Q6':'montagna','U8':'montagna'}
MAP={'Explorer':'esploratore','Town':'villaggio','TownS':'villaggio_discordia','City':'citta','Dahan':'dahan','Box Blight':'flagello',
     'Beasts':'bc_bestie','Disease':'bc_spirale','Wilds':'bc_selvaggio','Badlands':'je_aride','Vitality':'ni_vitalita'}
out={}
for k,L in LET.items():
    pcs=tts[TTSK[L]][0]['data'][1]
    lista=[]
    for chiave,t in terre.items():
        if chiave[0]!=L: continue
        n=int(chiave[1:])
        adi=[int(a[1:]) for a in t['adiacenti'] if a[0]==L]
        est=[a for a in t['adiacenti'] if a[0]!=L]
        terr=CORR.get(chiave,t['terreno'])
        costa=n>0 and any(a[1:]=='0' for a in t['adiacenti'])
        lista.append({'n':n,'terreno':terr,'poligono':t['poligono'],'cuore':t['cuore'],
            'preparazione':[MAP[p] for p in pcs[n-1]] if n>0 else [],'adiacenti':sorted(adi),'esterne':sorted(est),'costiera':costa})
    lista.sort(key=lambda t:t['n'])
    tl=TL[POS[k]]; tw=TL[0]
    out[L]={'nome':NOME[L],'proporzioni':P,'posizione':[round(tl[0]-tw[0],4),round(tl[1]-tw[1],4)],'tematica':True,'margine':0.15,'terre':lista}
json.dump({'nota':'Plance tematiche (Generato da tools/tematiche): coordinate sulla larghezza della plancia, posizione fissa sul tavolo rispetto alla plancia Ovest. «esterne» = terre confinanti di altre plance.','isole':out},
          open('/home/claude/spirit-island/dati/isole_tematiche.json','w'),ensure_ascii=False)
for L,v in out.items():
    from collections import Counter
    print(L,v['posizione'],Counter(t['terreno'] for t in v['terre']),[ (t['n'],t['preparazione']) for t in v['terre'] if t['preparazione']][:3])
# immagini 2D: ritagli della mappa intera (con un margine: le terre sconfinano sulle plance vicine)
g=json.load(open('/tmp/tem/glob.json')); U=g['U']; OX,OY=g['OX'],g['OY']
can=cv2.imread('/tmp/tem/can.png'); M=0.15
pad=int(M*U)+2
canp=cv2.copyMakeBorder(can,pad,pad,pad,pad,cv2.BORDER_CONSTANT,value=(0,0,0))
for k,L in LET.items():
    slot=POS[k]; x0=int(round((TL[slot][0]+OX-M)*U))+pad; y0=int(round((TL[slot][1]+OY-M)*U))+pad
    w=int(round((1+2*M)*U)); h=int(round((P+2*M)*U))
    crop=canp[y0:y0+h,x0:x0+w]
    crop=cv2.resize(crop,(1800,int(round(1800*h/w))),interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'/home/claude/spirit-island/assets/isole/isola_{L.lower()}.webp',crop,[cv2.IMWRITE_WEBP_QUALITY,80])
