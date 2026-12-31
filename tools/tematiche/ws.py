import cv2,numpy as np,json,sys
from etichette import ETI
OCEANO={'w':[(100,500),(150,800),(60,150)],'e':[(1300,500),(1200,200),(1350,800)],
 'nw':[(100,400),(150,700),(60,120)],'ne':[(1300,500),(1200,200),(1350,780)],
 'sw':[(100,400),(150,700),(80,150)],'se':[(1250,400),(1350,700),(1100,150)]}
import json as _j
_D=_j.load(open('/home/claude/tem/tts_tematiche.json'))
EXTRA={}
for _k in ['W','E','NW','NE','SW','SE']:
    _H={'w':993,'e':998,'nw':986,'ne':994,'sw':995,'se':995}[_k.lower()]
    EXTRA[_k.lower()]={n+1:[(int(750-300*x),int(_H/2+300*z)) for x,z in pts] for n,pts in enumerate(_D[_k][0]['data'][0])}
def linee(bgr,a):
    hsv=cv2.cvtColor(bgr,cv2.COLOR_BGR2HSV);H,S,V=[hsv[:,:,i].astype(int) for i in range(3)]
    m=((V<62)&(a>100)).astype(np.uint8)
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(3,3)))
    n,l,st,_=cv2.connectedComponentsWithStats(m,8)
    keep=np.zeros_like(m)
    big=np.where(np.hypot(st[:,2],st[:,3])>110)[0]
    keep[np.isin(l,big[big>0])]=1
    teal=((H>=78)&(H<=100)&(S>90)&(V>60)&(V<190)&(a>100)).astype(np.uint8)
    teal=cv2.morphologyEx(teal,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(3,3)))
    n,l,st,_=cv2.connectedComponentsWithStats(teal,8)
    big=np.where(np.hypot(st[:,2],st[:,3])>110)[0]
    keep[np.isin(l,big[big>0])]=1
    return keep
def oceano(bgr,a,semi):
    hsv=cv2.cvtColor(cv2.blur(bgr,(9,9)),cv2.COLOR_BGR2HSV);H,S,V=[hsv[:,:,i].astype(int) for i in range(3)]
    m=((V>140)&(S<100)&(H>=35)&(H<=105)&(a>100)).astype(np.uint8)
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(15,15)))
    n,l=cv2.connectedComponents(m)
    ids={l[y,x] for x,y in semi if l[y,x]>0}
    r=np.isin(l,list(ids)).astype(np.uint8)
    return cv2.erode(r,np.ones((7,7),np.uint8))
def run(k,vis=True):
    im=cv2.imread(f'/tmp/tem/{k}.png',cv2.IMREAD_UNCHANGED);a=im[:,:,3];bgr=im[:,:,:3].copy()
    L=linee(bgr,a)
    elev=cv2.GaussianBlur(L.astype(np.float32)*255,(0,0),2.0)
    elev=np.clip(elev*3,0,255).astype(np.uint8)
    mk=np.zeros(a.shape,np.int32)
    for n,(x,y) in ETI[k].items(): cv2.circle(mk,(x,y),6,n,-1)
    for p in EXTRA.get(k,{}).items():
        for (x,y) in p[1]: cv2.circle(mk,(x,y),5,p[0],-1)
    for (x,y) in OCEANO[k]: cv2.circle(mk,(x,y),8,100,-1)
    oc=oceano(bgr,a,OCEANO[k]); mk[oc>0]=100
    sinistra=k in ('w','nw','sw')
    Hh=a.shape[0]
    for y in range(int(Hh*0.18),int(Hh*0.85)):
        xs=np.nonzero(a[y]>100)[0]
        if len(xs)==0: continue
        if sinistra: mk[y,xs[0]:xs[0]+45]=100
        else: mk[y,xs[-1]-45:xs[-1]+1]=100
    mk[a<=100]=101
    img=cv2.merge([elev,elev,elev])
    cv2.watershed(img,mk)
    mk[a<=100]=0
    # riempi le linee (-1) col vicino
    lab=mk.copy(); lab[lab==-1]=0; lab[lab==101]=0
    inside=a>100
    from scipy import ndimage as ndi
    idx=ndi.distance_transform_edt(lab==0,return_distances=False,return_indices=True)
    full=lab[idx[0],idx[1]]; full[~inside]=0
    if vis:
        rng=np.random.RandomState(3); col={i:rng.randint(40,255,3) for i in range(1,102)}
        v=(bgr*0.35).astype(np.uint8)
        for i in np.unique(full):
            if i==0: continue
            v[full==i]=(v[full==i]*0.4+col[i]*0.6).astype(np.uint8)
        v[L>0]=(0,0,0)
        for n,(x,y) in ETI[k].items(): cv2.putText(v,str(n),(x-10,y+10),cv2.FONT_HERSHEY_SIMPLEX,1.3,(255,255,255),3)
        cv2.imwrite(f'/tmp/tem/ws_{k}.jpg',cv2.resize(v,(1000,int(1000*v.shape[0]/v.shape[1]))))
    return full
if __name__=='__main__':
    for k in sys.argv[1:]: run(k)
