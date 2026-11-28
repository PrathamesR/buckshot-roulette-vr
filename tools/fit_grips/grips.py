import sys, re, numpy as np
sys.path.insert(0,'/tmp/an'); sys.path.insert(0,'/tmp/rel/tools')
import view, hand_look as hl
from scipy.spatial import cKDTree
HOLE=np.array([-0.018,0.012,-0.055])
def parse_hold(path='/tmp/rel/src/33_items.gd'):
    s=open(path).read(); a=s.index('const ITEM_HOLD := {'); b=s.index('}',s.index('"inverter"',a))+1
    out={}
    for m in re.finditer(r'"([^"]+)":\s*\[(.*?)\]\s*(?:,|\})',s[a:b],re.S):
        vs=[tuple(float(x) for x in v.split(',')) for v in re.findall(r'Vector3\(([^)]*)\)',m.group(2))]
        out[m.group(1)]=vs
    return out
SPK=0.0682
def rb_from(a,b):
    a=np.array(a,float);b=np.array(b,float); a/=np.linalg.norm(a); b/=np.linalg.norm(b)
    c=np.cross(a,b); c/=np.linalg.norm(c); a=np.cross(b,c); a/=np.linalg.norm(a)
    lb=np.c_[a,b,c]; gb=np.c_[[0,0,-1],[0,1,0],[1,0,0]]
    return gb@lb.T
def tri_samples(V,I,n,seed=0):
    rng=np.random.default_rng(seed); tv=V[I]
    nn=np.cross(tv[:,1]-tv[:,0],tv[:,2]-tv[:,0]); ar=np.linalg.norm(nn,axis=1); nn=nn/(ar[:,None]+1e-12)
    k=rng.choice(len(I),n,p=ar/ar.sum()); u,v=rng.random(n),rng.random(n); f=u+v>1; u[f],v[f]=1-u[f],1-v[f]
    P=tv[k,0]+(tv[k,1]-tv[k,0])*u[:,None]+(tv[k,2]-tv[k,0])*v[:,None]
    return P,nn[k]
class Item:
    def __init__(s,model,size=None,hold=None,left=False,name=None,hide=()):
        s.parts=view.item(model,hide=hide)
        bv=np.vstack([v for v,i,n in s.parts]); s.mn,s.mx=bv.min(0),bv.max(0)
        s.size_m=(s.mx-s.mn)*SPK if size is None else np.array(size,float)
        s.k=s.size_m/(s.mx-s.mn)               # per-axis metres per model unit
        spec=hold; fr=np.array(spec[0]); a,b=spec[1],spec[2]
        s.grasp=s.mn+(s.mx-s.mn)*fr; s.shift=np.array(spec[3]) if len(spec)>3 else np.zeros(3)
        s.rb=rb_from(a,b); s.name=name or model
    def world(s,hole=None):
        hole=HOLE+s.shift if hole is None else hole
        out=[]
        for v,i,n in s.parts:
            out.append(((((v-s.grasp)*s.k)@s.rb.T)+hole,i,n))
        return out
def stats(HP,HN,item,hole,hand_tree_pts=None):
    W=item.world(hole)
    allp=[];alln=[]
    for v,i,n in W:
        p,nn=tri_samples(v,i,6000,1); allp.append(p); alln.append(nn)
    IP=np.vstack(allp); IN=np.vstack(alln)
    # hand points inside the item: nearest item surface sample, sign by item normal (Godot: clockwise = outward => flip)
    T=cKDTree(IP); d,j=T.query(HP)
    sgn=((HP-IP[j])*IN[j]).sum(1)
    inside=(sgn>0)&(d<0.02)       # item triangles are clockwise-outward => cross-product normal points INTO the item
    depth=np.where(inside,d,0.0)
    # item points near the hand (touching)
    TH=cKDTree(HP); dh,_=TH.query(IP)
    return dict(pen_max=depth.max()*100,pen_n=int((depth>0.003).sum()),pen_rms=float(np.sqrt((depth**2).mean()))*100,touch=float((dh<0.006).mean()),near=float((dh<0.02).mean()))

import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.collections import PolyCollection
def proj(V,d,u):
    d=np.array(d,float); u=np.array(u,float); r=np.cross(u,d); r/=np.linalg.norm(r); u2=np.cross(d,r)
    return np.stack([V@r,V@u2],1),V@d
VIEWS=[('palm side (look +x)',(-1,0,0),(0,0,1)),('from above (look -y)',(0,-1,0),(0,0,1)),('from the front (look +z... fingertips toward you)',(0,0,-1),(0,1,0))]
def draw_scene(ax,hand,items,d,u,lim=0.13,cen=(0,0)):
    tris=[]
    for (V,I,col) in [(hand[0],hand[1],None)]+[(v,i,'item') for (v,i,n) in items]:
        P,dep=proj(V,d,u)
        tv=V[I]; nn=np.cross(tv[:,1]-tv[:,0],tv[:,2]-tv[:,0]); nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-12
        dd=np.array(d,float); sh=np.clip(np.abs(nn@dd)*0.6+0.35,0,1)
        for t in range(len(I)):
            tris.append((dep[I[t]].mean(),P[I[t]],sh[t],col))
    tris.sort(key=lambda x:x[0])
    polys=[t[1] for t in tris]
    cols=[((0.93*t[2],0.74*t[2],0.62*t[2]) if t[3] is None else (0.35*t[2],0.5*t[2],0.85*t[2])) for t in tris]
    ax.add_collection(PolyCollection(polys,facecolors=cols,edgecolors=(0.2,0.2,0.2,0.15),linewidths=0.2))
    ax.set_xlim(cen[0]-lim,cen[0]+lim); ax.set_ylim(cen[1]-lim,cen[1]+lim); ax.set_aspect('equal'); ax.set_xticks([]); ax.set_yticks([])
def sheet(rows,out,d='/tmp/xb/out',lim=0.13):
    """rows: list of (title, shape_name, Item, hole or None)"""
    fig,axs=plt.subplots(len(rows),3,figsize=(12,4*len(rows)))
    axs=np.atleast_2d(axs)
    for r,(title,shape,item,hole,left) in enumerate(rows):
        G,I=hl.load(d,shape)
        HP,HN=tri_samples(G,I,40000,3)
        W=item.world(hole)
        if left:
            G=G*np.array([-1,1,1]); I=I[:,[0,2,1]]; W=[(v*np.array([-1,1,1]),i[:,[0,2,1]],n) for v,i,n in W]
        st=stats(HP*(np.array([-1,1,1]) if left else 1), None, item, hole if hole is not None else HOLE+item.shift)
        for c,(t,dd,uu) in enumerate(VIEWS):
            ax=axs[r,c]; draw_scene(ax,(G,I),W,dd,uu,lim=lim,cen=(0,0)); 
            ax.set_title(f"{title} [{shape}] {t}"[:70],fontsize=8)
        axs[r,0].set_xlabel(f"pen max {st['pen_max']:.1f} cm  n>3mm {st['pen_n']}  touch {st['touch']*100:.0f}%",fontsize=8)
    plt.tight_layout(); plt.savefig(out,dpi=50); plt.close()

def load_landmarks(path):
    out={}
    for l in open(path):
        p=l.split(); n=p[0]; d={}
        for t in p[1:]:
            k,v=t.split('='); d[k]=np.array([float(x) for x in v.strip('()').split(',')])
        out[n]=d
    return out
class Fit:
    def __init__(s,item,shape,d,lm,nh=7000,ni=2500):
        s.item=item; s.shape=shape
        G,I=hl.load(d,shape); s.G=G; s.I=I
        s.HP,_=tri_samples(G,I,nh,3)
        s.tips=np.array([lm[shape][k] for k in ['Thumb_Tip','Index_Tip','Middle_Tip','Ring_Tip','Little_Tip']])
        # item fixed at hole0 = HOLE+shift; we move the HAND by -t instead
        s.base=HOLE+item.shift
        W=item.world(s.base)
        P=[];N=[]
        for v,i,n in W:
            p,nn=tri_samples(v,i,ni,1); P.append(p); N.append(nn)
        s.IP=np.vstack(P); s.IN=np.vstack(N); s.T=cKDTree(s.IP)
    def eval(s,t):
        # item shifted by t  <=>  hand shifted by -t
        hp=s.HP-t; d,j=s.T.query(hp)
        sgn=((hp-s.IP[j])*s.IN[j]).sum(1); ins=(sgn>0)&(d<0.03)
        dep=np.where(ins,d,0.0)*1000
        tp=s.tips-t; td,tj=s.T.query(tp); tsg=((tp-s.IP[tj])*s.IN[tj]).sum(1)
        sd=np.where(tsg>0,-td,td)*1000      # >0 outside (gap mm), <0 inside
        pen_max=dep.max(); frac=(dep>3).mean()
        tipterm=0.5*np.clip(np.abs(sd[1:]-2.0),0,20).sum()+0.3*np.clip(np.abs(sd[0]-3.0),0,25)
        loss=3*max(0,pen_max-2)+300*frac+tipterm
        return loss,pen_max,frac,sd
    def search(s):
        best=None; t=np.zeros(3); step=0.012
        cur=s.eval(t)[0]
        for it in range(40):
            improved=False
            for ax in range(3):
                for sgn in (-1,1):
                    t2=t.copy(); t2[ax]+=sgn*step; l=s.eval(t2)[0]
                    if l<cur-1e-6: t,cur,improved=t2,l,True
            if not improved:
                step*=0.5
                if step<0.0007: break
        l,pm,fr,sd=s.eval(t)
        return dict(loss=l,pen=pm,frac=fr,tipsd=np.round(sd,1),shift=t,hole=s.base+t)

class MultiFit:
    """several Fits (item scales) of the same item+shape, one shared shift"""
    def __init__(s,fits): s.fits=fits
    def eval(s,t):
        rs=[f.eval(t) for f in s.fits]
        return float(np.mean([r[0] for r in rs])), max(r[1] for r in rs), max(r[2] for r in rs), rs
    def search(s,t0=None,step0=0.012):
        t=np.zeros(3) if t0 is None else np.array(t0,float); step=step0; cur=s.eval(t)[0]
        for it in range(60):
            imp=False
            for ax in range(3):
                for sg in (-1,1):
                    t2=t.copy(); t2[ax]+=sg*step; l=s.eval(t2)[0]
                    if l<cur-1e-6: t,cur,imp=t2,l,True
            if not imp:
                step*=0.5
                if step<0.0007: break
        l,pm,fr,rs=s.eval(t)
        return dict(loss=l,pen=pm,frac=fr,shift=t,rs=rs)
