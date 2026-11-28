import sys; sys.path.insert(0,'/tmp/an'); sys.path.insert(0,'/tmp/rel/tools')
import numpy as np, grips, items_cfg
from scipy.spatial import cKDTree
H=grips.parse_hold()
Mx=np.diag([-1.,1,1])
ITEMS=[('beer','item_beer can'),('cigarettes','item_cigarettes'),('expired medicine','item_expired medicine'),('handsaw','item_handsaw'),
       ('magnifying glass','item_magnifying glass'),('handcuffs','item_handcuffs'),('adrenaline','item_adrenaline')]
res={}
for key,model in ITEMS:
    it=grips.Item(model,hold=H[key],name=key)
    P=np.vstack([grips.tri_samples(v,i,6000,5)[0] for v,i,n in it.parts])
    spec=H[key]; a=np.array(spec[1],float); b=np.array(spec[2],float); a/=np.linalg.norm(a); b/=np.linalg.norm(b)
    c=np.cross(a,b); c/=np.linalg.norm(c); a=np.cross(b,c)
    A=np.c_[a,b,c]  # item axes as columns
    c0=(it.mn+it.mx)/2
    hole=grips.HOLE+it.shift
    def world(Pm,rb,grasp,hole):
        return (((Pm-grasp)*it.k)@rb.T)+hole
    Wr=world(P,it.rb,it.grasp,hole)
    target=Wr*np.array([-1,1,1])                  # ideal mirror image of right hold
    holeL=hole*np.array([-1,1,1])
    near=np.linalg.norm(target-holeL,axis=1)<0.10
    T=cKDTree(target[near])
    cands={'old(Sc)':None}
    out={}
    for nm,col in (('Sa',0),('Sb',1),('Sc',2),('Sabc',None)):
        if col is None:
            S=-np.eye(3)
        else:
            ax=A[:,col]; S=np.eye(3)-2*np.outer(ax,ax)
        grasp_s=c0+S@(it.grasp-c0)            # reflected grasp (about bbox centre)
        rbs=Mx@it.rb@S.T if False else Mx@it.rb@S  # rb acts on model-space coords
        # model coords: item point p -> S about centre, then rb
        Pm=c0+(P-c0)@S.T
        Wl=world(Pm,it.rb,grasp_s,hole)       # reflect item then apply right rb => reflected item in right frame
        # we need real (unreflected) item with rotation Mx*rb*S : equivalent to world(P, Mx@rb@S, grasp_s, holeL)
        Wl=(((P-grasp_s)*it.k)@(Mx@it.rb@S).T)+holeL
        # k is per-axis scale in model axes: fine only when S keeps scale axes aligned (axis-aligned S)
        Td=T.query(Wl[np.linalg.norm(Wl-holeL,axis=1)<0.10])[0]
        T2=cKDTree(Wl[np.linalg.norm(Wl-holeL,axis=1)<0.10]); Td2=T2.query(target[near])[0]
        out[nm]=0.5*(Td.mean()+Td2.mean())*100
    # check proper rotation / face
    print('%-17s chamfer(cm) near hand: %s'%(key,'  '.join('%s=%.2f'%(k,v) for k,v in out.items())))
