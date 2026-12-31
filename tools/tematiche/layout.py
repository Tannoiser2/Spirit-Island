import numpy as np, cv2
P=0.6687
C=np.array([0.4643,0.3333]); S2=np.array([0.74,0.01]); S3=np.array([0.41,-0.57]); S4=np.array([-0.32,-0.59])
T=[(1,np.zeros(2)),(-1,C*2+S2),(-1,C*2+S3),(1,S4),(1,S2-S3),(-1,C*2+S2-S4)]
def bbox(s,o):
    pts=np.array([[0,0],[1,0],[0,P],[1,P]])*s+o
    return pts.min(0),pts.max(0)
# slot -> top-left in mirrored world
TL=[]
for s,o in T:
    mn,mx=bbox(s,o); TL.append((mn[0],-mx[1]))
if __name__=='__main__':
    for i,t in enumerate(TL): print(i,np.round(t,3))
