import cv2,numpy as np,sys,json
from scipy import ndimage as ndi
def segmenta(p,out_png=None):
    im=cv2.imread(p,cv2.IMREAD_UNCHANGED); bgr=im[:,:,:3]; a=im[:,:,3]
    hsv=cv2.cvtColor(bgr,cv2.COLOR_BGR2HSV); H,S,V=[hsv[:,:,i].astype(int) for i in range(3)]
    cls=np.zeros(a.shape,np.uint8)
    cls[(S<30)&(V>95)]=1                         # montagna
    cls[(H>=82)&(H<=100)&(S>=25)&(S<=120)&(V>170)]=2  # palude
    cls[(H>=8)&(H<=28)&(S>70)&(V>160)]=3          # deserto
    cls[(H>=40)&(H<=80)&(S>50)&(V>60)]=4          # giungla
    cls[(H>=100)&(H<=125)&(S>110)&(V>120)]=5      # oceano
    cls[a<128]=0
    bar=((H<=25)&(S>60)&(V<165)).astype(np.uint8)
    bar=cv2.dilate(bar,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(13,13)))
    cls[bar>0]=0
    k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9))
    comps=[]; lab=np.zeros(a.shape,np.int32); n=0
    oc=((H>=95)&(H<=128)&(S>80)&(V>70)&(a>=128)).astype(np.uint8)
    oc=cv2.morphologyEx(oc,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(31,31)))
    oc=ndi.binary_fill_holes(oc).astype(np.uint8)
    cls[cls==5]=0
    for c in range(1,6):
        m=oc if c==5 else cv2.morphologyEx((cls==c).astype(np.uint8),cv2.MORPH_OPEN,k)
        nl,l=cv2.connectedComponents(m)
        for i in range(1,nl):
            area=(l==i).sum()
            if area>a.size*0.008:
                n+=1; lab[l==i]=n; comps.append({'id':n,'terreno':['','montagna','palude','deserto','giungla','oceano'][c],'area':int(area)})
    # riempi i buchi (bordi) col più vicino, dentro la sagoma della plancia
    inside=a>=128
    d,(iy,ix)=ndi.distance_transform_edt(lab==0,return_indices=True)
    full=lab[iy,ix]; full[~inside]=0
    for c in comps:
        m=(full==c['id']).astype(np.uint8)
        cs,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)
        cnt=max(cs,key=cv2.contourArea)
        ap=cv2.approxPolyDP(cnt,2.5,True)[:,0,:]
        c['poligono']=ap.tolist()
        M=cv2.moments(m); c['centro']=[M['m10']/M['m00'],M['m01']/M['m00']]
        # punto interno più lontano dai bordi (per i pezzi)
        dt=cv2.distanceTransform(m,cv2.DIST_L2,5); y,x=np.unravel_index(dt.argmax(),dt.shape); c['cuore']=[int(x),int(y)]
    adj=set()
    for dy,dx in((0,6),(6,0)):
        A=full[:-dy or None,:-dx or None]; B=full[dy:,dx:]
        m=(A!=B)&(A>0)&(B>0); pairs,cnt=np.unique(np.stack([A[m],B[m]],1),axis=0,return_counts=True)
        for (u,v),k2 in zip(pairs,cnt):
            if k2>40: adj.add(tuple(sorted((int(u),int(v)))))
    if out_png:
        vis=bgr.copy()
        for c in comps:
            cv2.polylines(vis,[np.array(c['poligono'])],True,(0,0,255),3)
            cv2.putText(vis,f"{c['id']}{c['terreno'][:3]}",tuple(c['cuore']),0,1.2,(0,0,255),3)
        cv2.imwrite(out_png,vis)
    return {'w':a.shape[1],'h':a.shape[0],'terre':comps,'adiacenze':sorted(adj)}
if __name__=='__main__':
    r=segmenta(sys.argv[1],sys.argv[2])
    for c in r['terre']: print(c['id'],c['terreno'],c['area'],c['cuore'],len(c['poligono']))
    print(r['adiacenze'])
