import sys; sys.path.insert(0,'/tmp/an'); sys.path.insert(0,'/tmp/rel/tools')
import numpy as np, grips
from scipy.spatial import cKDTree
H=grips.parse_hold(); Mx=np.diag([-1.,1,1])
for key,model in (('handcuffs','item_handcuffs'),('cigarettes','item_cigarettes')):
    it=grips.Item(model,hold=H[key],name=key)
    P=np.vstack([grips.tri_samples(v,i,8000,5)[0] for v,i,n in it.parts])
    spec=H[key]; a=np.array(spec[1],float); b=np.array(spec[2],float); a/=np.linalg.norm(a); b/=np.linalg.norm(b)
    c=np.cross(a,b); c/=np.linalg.norm(c); a=np.cross(b,c); A=np.c_[a,b,c]
    hole=grips.HOLE+it.shift; holeL=hole*np.array([-1,1,1]); c0=(it.mn+it.mx)/2
    Wr=(((P-it.grasp)*it.k)@it.rb.T)+hole; target=Wr*np.array([-1,1,1])
    for R in (0.03,0.045,0.06,0.10):
        row=[]
        for nm,col in (('Sa',0),('Sb',1),('Sc',2)):
            ax=A[:,col]; S=np.eye(3)-2*np.outer(ax,ax); gs=c0+S@(it.grasp-c0)
            Wl=(((P-gs)*it.k)@(Mx@it.rb@S).T)+holeL
            m1=np.linalg.norm(Wl-holeL,axis=1)<R; m2=np.linalg.norm(target-holeL,axis=1)<R
            d1=cKDTree(target[m2]).query(Wl[m1])[0]; d2=cKDTree(Wl[m1]).query(target[m2])[0]
            row.append('%s=%.2f/max%.1f'%(nm,0.5*(d1.mean()+d2.mean())*100,max(d1.max(),d2.max())*100))
        print(key,'radius %.0f cm:'%(R*100),'  '.join(row))
