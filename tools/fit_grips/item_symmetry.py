import sys; sys.path.insert(0,'/tmp/an'); sys.path.insert(0,'/tmp/rel/tools')
import numpy as np, grips, items_cfg
from scipy.spatial import cKDTree
H=grips.parse_hold()
ITEMS=items_cfg.ITEMS+[('adrenaline','item_adrenaline')]
for key,model in ITEMS:
    try: it=grips.Item(model,hold=H[key],name=key)
    except Exception as e: print(key,'ERR',e); continue
    P=[]
    for v,i,n in it.parts:
        p,_=grips.tri_samples(v,i,4000,3); P.append(p)
    P=np.vstack(P); mn,mx=it.mn,it.mx; ext=mx-mn; c=(mn+mx)/2
    T=cKDTree(P)
    spec=H[key]; a=np.array(spec[1]); b=np.array(spec[2]); cc=np.cross(a,b)
    out=[]
    for nm,ax in (('a',a),('b',b),('c',cc)):
        ax=ax/np.linalg.norm(ax)
        Q=P-2*((P-c)@ax)[:,None]*ax[None,:]
        d,_=T.query(Q)
        out.append('%s dev=%.1f%% of size (extent along %.1f cm model-units %.3f)'%(nm,100*np.mean(d)/ext.max(),0,abs(ext@np.abs(ax))))
    print(key,'frac',spec[0],'a',tuple(a),'b',tuple(b),'c',tuple(np.round(cc,2)))
    for o in out: print('   ',o)
