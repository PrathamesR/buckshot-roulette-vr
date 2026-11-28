import sys, json, numpy as np
sys.path.insert(0,'/tmp/an'); sys.path.insert(0,'/tmp/rel/tools')
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
import solve as S, grips, items_cfg as ic
def cloud(V,I,n,seed=0):
    rng=np.random.default_rng(seed); tv=V[I]
    nn=np.cross(tv[:,1]-tv[:,0],tv[:,2]-tv[:,0]); ar=np.linalg.norm(nn,axis=1); nn=nn/(ar[:,None]+1e-12)
    k=rng.choice(len(I),n,p=ar/ar.sum()); u,v=rng.random(n),rng.random(n); f=u+v>1; u[f],v[f]=1-u[f],1-v[f]
    return tv[k,0]+(tv[k,1]-tv[k,0])*u[:,None]+(tv[k,2]-tv[k,0])*v[:,None],nn[k]
VIEWS=[('palm side',(-1,0,0),(0,0,1)),('thumb side (top)',(0,1,0),(0,0,-1)),('back of hand',(1,0,0),(0,0,1)),('front (fingertips)',(0,0,-1),(0,1,0))]
def scene(hand_V,hand_I,item_parts,fn,title='',lim=0.15,extra=None,views=VIEWS):
    P=[];C=[];N=[]
    hp,hn=cloud(hand_V,hand_I,90000,1); P.append(hp);N.append(hn);C.append(np.tile([0.80,0.58,0.42],(len(hp),1)))
    for v,i,nm in item_parts:
        ip,inn=cloud(v,i,30000,2); P.append(ip);N.append(inn); C.append(np.tile([0.35,0.5,0.85],(len(ip),1)))
    P=np.vstack(P);N=np.vstack(N);C=np.vstack(C)
    fig,axs=plt.subplots(1,len(views),figsize=(4.2*len(views),4.4))
    for ax,(t,d,u) in zip(np.atleast_1d(axs),views):
        d=np.array(d,float); u=np.array(u,float); r=np.cross(u,d); r/=np.linalg.norm(r); u2=np.cross(d,r)
        dep=P@d; o=np.argsort(dep)
        light=np.array([0.3,0.6,0.7]); 
        sh=np.clip(0.35+0.65*np.abs(N@(0.6*d+0.4*(r*0.5+u2*0.7))),0,1)
        ax.scatter((P@r)[o],(P@u2)[o],c=np.clip(C[o]*sh[o][:,None],0,1),s=2.2,marker='s',linewidths=0)
        ax.set_xlim(-lim,lim); ax.set_ylim(-lim,lim); ax.set_aspect('equal'); ax.set_xticks([]); ax.set_yticks([]); ax.set_facecolor('#e8e8e8'); ax.set_title(t,fontsize=9)
    fig.suptitle(title,fontsize=10); plt.tight_layout(); plt.savefig(fn,dpi=48); plt.close()
def show(key,scale,x,closed,fn,left=False):
    it=ic.make(key,dict(ic.ITEMS)[key],scale)
    p=S.expand(np.array(x)); t=np.array(x[5:8])
    Pg,Sm,tips,G=S.hand_geom(p,closed)
    W=it.world(grips.HOLE+it.shift)
    # item shifted by t  == hand shifted by -t ; show item at +t
    W=[(v+t,i,n) for v,i,n in W]
    scene(Pg,S.R.I,W,fn,f'{key} x{scale} [{closed}] shift cm {np.round(t*100,1)}')
if __name__=='__main__':
    key,scale,closed=sys.argv[1],float(sys.argv[2]),sys.argv[3]
    r=json.load(open(f'/tmp/an/sol_{key.replace(" ","_")}_{scale}_{closed.replace(" ","_")}.json'))
    show(key,scale,r['x'],closed,f'/tmp/an/v_{key.replace(" ","_")}_{scale}.png')

import solve2 as S2
def show2(key,scale,u,t,fn,pure=None):
    it=ic.make(key,dict(ic.ITEMS)[key],scale)
    q=S2.pure_q(pure) if pure else S2.ladder_q(u)
    Pg,Sm=S2.geom_from_q(q)
    W=it.world(grips.HOLE+it.shift); W=[(v+np.array(t),i,n) for v,i,n in W]
    scene(Pg,S.R.I,W,fn,f'{key} x{scale} {pure or "ladder u=%.2f"%u} shift cm {np.round(np.array(t)*100,1)}')
