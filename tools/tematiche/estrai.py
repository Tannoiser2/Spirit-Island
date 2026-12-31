import cv2,numpy as np,json
from scipy import ndimage as ndi
from layout import TL,P
g=json.load(open('/tmp/tem/glob.json')); U=g['U']; OX,OY=g['OX'],g['OY']
full=np.load('/tmp/tem/full.npy'); can=cv2.imread('/tmp/tem/can.png')
POS={'w':0,'e':1,'se':2,'sw':3,'nw':4,'ne':5}
BI={'w':0,'e':1,'ne':2,'nw':3,'se':4,'sw':5}; INV={v:k for k,v in BI.items()}
LET={'w':'O','e':'X','ne':'Q','nw':'P','se':'V','sw':'U'}
# pulizia: per ogni etichetta solo la componente più grande, il resto al vicino
lab=full.copy()
for i in np.unique(full):
    if i==0: continue
    m=(full==i).astype(np.uint8)
    mo=cv2.morphologyEx(m,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(15,15)))
    n,l,st,_=cv2.connectedComponentsWithStats(mo,4)
    keep=np.zeros_like(m)
    if n>1: keep[l==1+np.argmax(st[1:,4])]=1
    lab[(m>0)&(keep==0)]=0
alpha=full>0
idx=ndi.distance_transform_edt(lab==0,return_distances=False,return_indices=True)
lab=lab[idx[0],idx[1]]; lab[~alpha]=0
np.save('/tmp/tem/lab.npy',lab)
def chiave(i):
    if i>=200: return LET[INV[i-200]]+'0'
    return LET[INV[i//20]]+str(i%20)
# adiacenze
adj={}
ids=[i for i in np.unique(lab) if i>0]
for i in ids:
    m=(lab==i).astype(np.uint8); d=cv2.dilate(m,np.ones((5,5),np.uint8))
    vic,cnt=np.unique(lab[(d>0)&(m==0)],return_counts=True)
    a=set(chiave(v) for v,c in zip(vic,cnt) if v>0 and c>=12)
    # tra plance diverse le sagome lasciano una fessura: si guarda un po' più lontano
    d2=cv2.dilate(m,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(25,25)))
    vic,cnt=np.unique(lab[(d2>0)&(m==0)],return_counts=True)
    a|=set(chiave(v) for v,c in zip(vic,cnt) if v>0 and c>=60 and chiave(v)[0]!=chiave(i)[0])
    adj[chiave(i)]=sorted(a)
# terreno
hsv=cv2.cvtColor(cv2.blur(can,(21,21)),cv2.COLOR_BGR2HSV).astype(int)
Hh,S,V=hsv[...,0],hsv[...,1],hsv[...,2]
cl=np.zeros(Hh.shape,int)
cl[S<75]=1; cl[(Hh>=14)&(Hh<=32)&(S>=75)]=2; cl[(Hh>32)&(Hh<=60)&(S>=115)]=3; cl[(Hh>32)&(Hh<=90)&(S>=75)&(S<115)]=4
NOMI=['?','montagna','deserto','giungla','palude']
out={}
for i in ids:
    k=chiave(i); m=lab==i
    b=k[0]; slot=POS[[kk for kk,v in LET.items() if v==b][0]]
    ox=(TL[slot][0]+OX)*U; oy=(TL[slot][1]+OY)*U
    cs,_=cv2.findContours(m.astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)
    c=max(cs,key=cv2.contourArea); c=cv2.approxPolyDP(c,3.0,True)[:,0,:]
    dt=cv2.distanceTransform(m.astype(np.uint8),cv2.DIST_L2,5); cy,cx=np.unravel_index(dt.argmax(),dt.shape)
    cnt=np.bincount(cl[m],minlength=5); cnt[0]=0
    terr='oceano' if i>=200 else NOMI[int(cnt.argmax())]
    out[k]=dict(terreno=terr,frac=[round(x/m.sum(),2) for x in cnt],poligono=[[round((x-ox)/U,4),round((y-oy)/U,4)] for x,y in c],
                cuore=[round((cx-ox)/U,4),round((cy-oy)/U,4)],adiacenti=adj[k],area=int(m.sum()))
json.dump(out,open('/tmp/tem/terre.json','w'))
for k in sorted(out): print(k,out[k]['terreno'],out[k]['frac'],out[k]['adiacenti'],len(out[k]['poligono']))
