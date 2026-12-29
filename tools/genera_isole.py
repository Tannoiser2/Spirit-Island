import json,sys
sys.path.insert(0,'.')
from segmenta_isole import segmenta
import cv2,numpy as np
# etichette lette dalle plance (coordinate su scala 800 px), e pezzi di preparazione stampati
ETI={
'A':{1:((282,278),['bc_bestie']),2:((123,372),['citta','dahan','bc_spirale']),3:((18,460),['dahan','dahan']),4:((272,465),['flagello']),5:((411,452),[]),6:((436,212),['dahan']),7:((477,477),['dahan','dahan']),8:((555,150),['villaggio'])},
'B':{1:((196,178),['dahan']),2:((122,370),['citta','bc_spirale']),3:((18,462),['dahan','dahan']),4:((330,440),['flagello']),5:((484,340),['bc_bestie']),6:((543,225),['villaggio']),7:((478,480),['dahan']),8:((622,188),['dahan','dahan'])},
'C':{1:((222,155),['dahan']),2:((123,355),['citta','bc_spirale']),3:((15,460),['dahan','dahan']),4:((272,467),['bc_bestie']),5:((330,350),['dahan','dahan','flagello']),6:((400,180),['dahan']),7:((600,383),['villaggio']),8:((653,260),[])},
'D':{1:((237,105),['dahan','dahan']),2:((121,348),['citta','dahan','bc_spirale']),3:((15,460),['bc_bestie']),4:((180,515),[]),5:((325,323),['dahan','flagello']),6:((416,455),[]),7:((590,367),['villaggio','dahan','dahan']),8:((646,208),[])},
}
out={}
for b,eti in ETI.items():
    r=segmenta(f"/mnt/user-data/uploads/Spirit Island/_estrazione/base/isole/isola_{b.lower()}.png")
    W,Hh=r['w'],r['h']; s=W/800
    ids={}
    for num,(pt,setup) in eti.items():
        x,y=pt[0]*s,pt[1]*s
        best=None
        for t in r['terre']:
            if t['terreno']=='oceano': continue
            d=cv2.pointPolygonTest(np.array(t['poligono'],np.int32),(x,y),True)
            if best is None or d>best[0]: best=(d,t)
        assert best[1]['id'] not in ids.values(), (b,num)
        ids[num]=best[1]['id']
    inv={v:k for k,v in ids.items()}
    oc=[t for t in r['terre'] if t['terreno']=='oceano'][0]; inv[oc['id']]=0
    terre=[]
    for t in r['terre']:
        n=inv[t['id']]
        terre.append({'n':n,'terreno':t['terreno'],
          'poligono':[[round(x/W,4),round(y/W,4)] for x,y in t['poligono']],
          'cuore':[round(t['cuore'][0]/W,4),round(t['cuore'][1]/W,4)],
          'preparazione':eti[n][1] if n else []})
    terre.sort(key=lambda t:t['n'])
    adj=sorted([sorted([inv[u],inv[v]]) for u,v in r['adiacenze']])
    for t in terre:
        t['adiacenti']=sorted([v for u,v in adj if u==t['n']]+[u for u,v in adj if v==t['n']])
        t['costiera']= 0 in t['adiacenti'] if t['n'] else False
    out[b]={'proporzioni':round(Hh/W,4),'terre':terre}
    print(b,[(t['n'],t['terreno'][:3],t['adiacenti']) for t in terre])
json.dump({'nota':'Coordinate normalizzate sulla larghezza della plancia. Terra 0 = Oceano. Pezzi bc_* solo con Branch & Claw.','isole':out},open('/home/claude/spirit-island/dati/isole_base.json','w'),ensure_ascii=False,indent=1)
