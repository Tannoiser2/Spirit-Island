import cv2,numpy as np,json
from scipy import ndimage as ndi
from layout import TL,P
from etichette import ETI
import ws
POS={'w':0,'e':1,'se':2,'sw':3,'nw':4,'ne':5}
BI={'w':0,'e':1,'ne':2,'nw':3,'se':4,'sw':5}   # indice per le etichette
U=1500
xs=[TL[i][0] for i in POS.values()]; ys=[TL[i][1] for i in POS.values()]
OX,OY=-min(xs),-min(ys)
W=int((max(xs)+1+OX)*U)+4; H=int((max(ys)+P+OY)*U)+4
can=np.zeros((H,W,3),np.uint8); alpha=np.zeros((H,W),np.uint8); owner=np.full((H,W),-1,np.int16)
mk=np.zeros((H,W),np.int32)
info={}
for k,slot in POS.items():
    t=cv2.imread(f'/tmp/tem/{k}.png',cv2.IMREAD_UNCHANGED); a=t[:,:,3]
    yy,xx=np.nonzero(a>128); x0,y0,x1,y1=xx.min(),yy.min(),xx.max()+1,yy.max()+1
    h=int(round(U*P)); crop=cv2.resize(t[y0:y1,x0:x1],(U,h),interpolation=cv2.INTER_AREA)
    sx=U/(x1-x0); sy=h/(y1-y0)
    gx=int(round((TL[slot][0]+OX)*U)); gy=int(round((TL[slot][1]+OY)*U))
    ca=crop[:,:,3]>100
    reg=(slice(gy,gy+h),slice(gx,gx+U))
    can[reg][ca]=crop[:,:,:3][ca]; alpha[reg][ca]=255; owner[reg][ca]=BI[k]
    def g(px,py): return int(gx+(px-x0)*sx), int(gy+(py-y0)*sy)
    info[k]=dict(gx=gx,gy=gy,h=h,g=g)
    for n,(x,y) in ETI[k].items(): cv2.circle(mk,g(x,y),6,BI[k]*20+n,-1)
    for n,pts in ws.EXTRA[k].items():
        for (x,y) in pts: cv2.circle(mk,g(x,y),5,BI[k]*20+n,-1)
    # Oceano della plancia
    ocl=200+BI[k]
    lab_oc=ws.oceano(crop[:,:,:3],crop[:,:,3],[((x-x0)*sx,(y-y0)*sy) for x,y in [(int(px),int(py)) for px,py in ws.OCEANO[k]]] and [(int((x-x0)*sx),int((y-y0)*sy)) for x,y in ws.OCEANO[k]])
    sub=mk[reg]; sub[(lab_oc>0)&ca]=ocl
    sinistra=k in ('w','nw','sw')
    for y in range(int(h*0.18),int(h*0.85)):
        xr=np.nonzero(ca[y])[0]
        if len(xr)==0: continue
        if sinistra: sub[y,xr[0]:xr[0]+45]=ocl
        else: sub[y,xr[-1]-45:xr[-1]+1]=ocl
L=ws.linee(can,alpha)
elev=cv2.GaussianBlur(L.astype(np.float32)*255,(0,0),2.0); elev=np.clip(elev*3,0,255).astype(np.uint8)
mk[alpha==0]=999
cv2.watershed(cv2.merge([elev,elev,elev]),mk)
lab=mk.copy(); lab[(lab==-1)|(lab==999)]=0
idx=ndi.distance_transform_edt(lab==0,return_distances=False,return_indices=True)
full=lab[idx[0],idx[1]]; full[alpha==0]=0
np.save('/tmp/tem/full.npy',full); cv2.imwrite('/tmp/tem/can.png',can); np.save('/tmp/tem/owner.npy',owner)
json.dump({'OX':OX,'OY':OY,'U':U,'W':W,'H':H},open('/tmp/tem/glob.json','w'))
rng=np.random.RandomState(5); v=(can*0.35).astype(np.uint8)
for i in np.unique(full):
    if i==0: continue
    c=rng.randint(40,255,3); v[full==i]=(v[full==i]*0.4+c*0.6).astype(np.uint8)
v[L>0]=0
for i in np.unique(full):
    if 0<i<200:
        ys_,xs_=np.nonzero(full==i); 
        inv={b:k for k,b in BI.items()}
        cv2.putText(v,f"{inv[i//20]}{i%20}",(int(xs_.mean())-30,int(ys_.mean())),cv2.FONT_HERSHEY_SIMPLEX,1.6,(255,255,255),4)
cv2.imwrite('/tmp/tem/glob.jpg',cv2.resize(v,(1900,int(1900*H/W))))
print(W,H)
