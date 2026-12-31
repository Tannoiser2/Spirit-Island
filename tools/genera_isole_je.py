"""Plance E e F di Jagged Earth: segmentazione come per A-D, aggiunte a dati/isole_base.json."""
import json,sys
sys.path.insert(0,'.')
from segmenta_isole import segmenta
import cv2,numpy as np
from PIL import Image
# punti interni a ogni terra (scala 800 px) e pezzi di preparazione stampati
ETI={
'E':{1:((350,90),['dahan']),2:((200,250),['citta','bc_spirale']),3:((110,440),['dahan','dahan']),4:((330,455),['flagello']),5:((390,260),['dahan']),6:((560,400),['bc_bestie']),7:((540,160),['villaggio']),8:((690,160),['dahan','dahan'])},
'F':{1:((330,90),['dahan','dahan']),2:((230,250),['citta','bc_spirale']),3:((100,445),['dahan']),4:((330,430),['flagello']),5:((440,240),['dahan']),6:((570,80),['dahan','dahan']),7:((560,440),['bc_bestie']),8:((690,150),['villaggio'])},
}
R='/home/claude/spirit-island'
dati=json.load(open(R+'/dati/isole_base.json'))
for b,eti in ETI.items():
    src=f"/mnt/user-data/uploads/Spirit Island/_estrazione/je/isole/isola_{b.lower()}.png"
    r=segmenta(src, f'/tmp/seg_{b}.png')
    W,Hh=r['w'],r['h']; s=W/800
    print(b,[(t['id'],t['terreno']) for t in r['terre']])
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
        if t['id'] not in inv: print('terra in più', t['id'], t['terreno']); continue
        n=inv[t['id']]
        terre.append({'n':n,'terreno':t['terreno'],
          'poligono':[[round(x/W,4),round(y/W,4)] for x,y in t['poligono']],
          'cuore':[round(t['cuore'][0]/W,4),round(t['cuore'][1]/W,4)],
          'preparazione':eti[n][1] if n else []})
    terre.sort(key=lambda t:t['n'])
    adj=sorted([sorted([inv[u],inv[v]]) for u,v in r['adiacenze'] if u in inv and v in inv])
    for t in terre:
        t['adiacenti']=sorted([v for u,v in adj if u==t['n']]+[u for u,v in adj if v==t['n']])
        t['costiera']= 0 in t['adiacenti'] if t['n'] else False
    dati['isole'][b]={'proporzioni':round(Hh/W,4),'terre':terre,'espansione':'je'}
    print(b,[(t['n'],t['terreno'][:3],t['adiacenti']) for t in terre])
    Image.open(src).save(R+f'/assets/isole/isola_{b.lower()}.webp',quality=90)
json.dump(dati,open(R+'/dati/isole_base.json','w'),ensure_ascii=False,indent=1)
