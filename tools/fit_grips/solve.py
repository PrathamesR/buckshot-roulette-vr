import sys, time, numpy as np
sys.path.insert(0,'/tmp/an'); sys.path.insert(0,'/tmp/rel/tools')
import rig, grips, items_cfg as ic, hand_look as hl
from scipy.optimize import minimize
from scipy.spatial import cKDTree
R=rig.Rig()
DIG=['thumb','index','middle','ring','little']
# parameters: for each digit (wp, wd) in 0..1 between Default pose and CLOSED pose; palm w; shift(3)
CLOSED=['Grip']
def spec_from(p,closed='Grip',open_='Default pose'):
    sp={'base':[open_]}
    for i,dg in enumerate(DIG):
        wp,wd=p[2*i],p[2*i+1]
        sp[dg]=('mix',wp,wd)
    sp['palm']=[open_,closed,p[10]]
    return sp
def pose_q_mix(spec,closed,open_):
    q=R.pose_q({'base':[open_]})
    for dg in DIG:
        _,wp,wd=spec[dg]
        names=[n for n in ["%s_%s_R"%(dg.capitalize(),b) for b in ["Metacarpal","Proximal","Intermediate","Distal"]] if n in R.idx]
        for nm in names:
            w=wp if ('Metacarpal' in nm or 'Proximal' in nm) else wd
            qa=R.anims[open_].get(nm,R.rest_q[R.idx[nm]]); qb=R.anims[closed].get(nm,R.rest_q[R.idx[nm]])
            q[R.idx[nm]]=R.slerp(qa,qb,float(np.clip(w,0,1)))
    for nm in ['Wrist_R','Palm_R']:
        qa=R.anims[open_].get(nm,R.rest_q[R.idx[nm]]); qb=R.anims[closed].get(nm,R.rest_q[R.idx[nm]])
        q[R.idx[nm]]=R.slerp(qa,qb,float(np.clip(spec['palm'][2],0,1)))
    return q
# fixed samples on hand triangles
rng=np.random.default_rng(5)
def make_samples(n=3500):
    P0,_=R.pose_grip({'base':['Default pose']})
    tv=P0[R.I]; ar=np.linalg.norm(np.cross(tv[:,1]-tv[:,0],tv[:,2]-tv[:,0]),axis=1)
    k=rng.choice(len(R.I),n,p=ar/ar.sum()); u,v=rng.random(n),rng.random(n); f=u+v>1; u[f],v[f]=1-u[f],1-v[f]
    return k,u,v
SK,SU,SV=make_samples()
TIPBONES=['Thumb_Tip_R','Index_Tip_R','Middle_Tip_R','Ring_Tip_R','Little_Tip_R']
def hand_geom(p,closed='Grip',open_='Default pose'):
    spec=spec_from(p,closed,open_)
    q=pose_q_mix(spec,closed,open_)
    P,G=R.skin(q); Pg=R.to_grip(P)
    tri=R.I[SK]
    S=Pg[tri[:,0]]*(1-SU-SV)[:,None]+Pg[tri[:,1]]*SU[:,None]+Pg[tri[:,2]]*SV[:,None]
    tips=np.array([R.to_grip(G[R.idx[b]][:3,3][None,:])[0] for b in TIPBONES])
    return Pg,S,tips,G
from scipy.ndimage import map_coordinates
LO=np.array([-0.16,-0.14,-0.22]); HI=np.array([0.12,0.18,0.08]); RES=0.003
class ItemGeom:
    def __init__(s,item,hole,ni=6000):
        W=item.world(hole); P=[];N=[]
        for v,i,n in W:
            p,nn=grips.tri_samples(v,i,ni,1); P.append(p); N.append(nn)
        s.IP=np.vstack(P); s.IN=np.vstack(N); T=cKDTree(s.IP)
        ax=[np.arange(LO[k],HI[k]+RES,RES) for k in range(3)]
        X,Y,Z=np.meshgrid(*ax,indexing='ij'); pts=np.stack([X.ravel(),Y.ravel(),Z.ravel()],1)
        d,j=T.query(pts); sg=((pts-s.IP[j])*s.IN[j]).sum(1)     # clockwise-outward => the cross-product normal points inward
        s.grid=np.where(sg>0,-d,d).reshape(X.shape).astype(np.float32); s.shape=X.shape
        s.hole0=np.array(hole); s.zone=s.IP[np.linalg.norm(s.IP-s.hole0,axis=1)<0.065]
    def sd(s,pts):
        c=((pts-LO)/RES).T
        return map_coordinates(s.grid,c,order=1,mode='nearest')

# digit label per vertex (dominant bone)
def vertex_labels():
    lab=[]
    for vi in range(len(R.V)):
        k=int(np.argmax(R.W[vi])); jb=R.bind[R.bi[vi,k]][0]; nm=R.names[jb]
        d='palm'
        for dg in DIG:
            if nm.startswith(dg.capitalize()+'_') and not ('Metacarpal' in nm):
                d=dg
        lab.append(d)
    return np.array(lab)
VLAB=vertex_labels()
SLAB=VLAB[R.I[SK][:,0]]
CASC=np.array([-0.04,0.0,0.04,0.08])
def expand(x):
    # x = [fp, fd, th_p, th_d, palm, tx, ty, tz]  ->  11 weights (thumb p,d, index p,d, middle, ring, little, palm) in DIG order
    p=np.zeros(11)
    p[0],p[1]=x[2],x[3]
    for i in range(4):
        p[2+2*i]=np.clip(x[0]+CASC[i],0,1); p[3+2*i]=np.clip(x[1]+CASC[i],0,1)
    p[10]=x[4]
    return p
def loss(x,geoms,closed='Grip',open_='Default pose',detail=False,w_contact=1.0):
    p=expand(x); t=x[5:8]
    Pg,S,tips,G=hand_geom(p,closed,open_)
    L=0.0; info=[]
    for g in geoms:
        sd=g.sd(S-t)*1000.0                      # mm, negative = inside the item
        pen=np.clip(-sd-1.5,0,None)
        Lp=0.05*(pen**2).sum()/len(S)*100 + 4.0*pen.max()
        Lc=0.0; gaps={}
        for dg in DIG+['palm']:
            m=SLAB==dg
            if not m.any(): continue
            mn=np.clip(sd[m],0,None).min() if (sd[m]>=0).any() else 0.0
            gaps[dg]=mn
            if dg=='palm': Lc+=0.15*min(max(mn-1.0,0),25)**2/10
            else: Lc+=0.25*min(max(mn-1.0,0),25)**2/10
        # wrap: how much of the held part of the item (round the grasp point) is touched by the hand
        Hs=cKDTree(S-t); dz,_=Hs.query(g.zone); cov=(dz<0.006).mean() if len(g.zone) else 0.0
        L+=Lp+w_contact*Lc+40.0*(1.0-cov)
        info.append((pen.max(),(pen>3).mean(),dict(gaps,cov=cov*100)))
    # naturalness: distal curl not far from proximal curl; small shift
    L+=2.0*(x[1]-x[0])**2+1.0*(x[3]-x[2])**2
    L+=0.02*((t*100)**2).sum()
    return (L,info) if detail else L
def solve(geoms,x0s,closed='Grip',open_='Default pose',maxiter=4000,w_contact=1.0):
    best=None
    for x0 in x0s:
        lo=np.array([0]*5+[-0.08]*3); hi=np.array([1]*5+[0.08]*3)
        r=minimize(lambda x: loss(np.clip(x,lo,hi),geoms,closed,open_,False,w_contact),x0,method='Powell',options=dict(maxiter=maxiter,xtol=1e-3,ftol=1e-4))
        x=np.clip(r.x,lo,hi)
        if best is None or r.fun<best[0]: best=(r.fun,x)
    return best

from scipy.optimize import differential_evolution
def solve_de(geoms,closed='Grip',open_='Default pose',seed=0,maxiter=70,popsize=14,w_contact=1.0):
    lo=np.array([0,0,0,0,0,-0.08,-0.08,-0.08]); hi=np.array([1,1,1,1,1,0.08,0.08,0.08])
    r=differential_evolution(lambda x: loss(x,geoms,closed,open_,False,w_contact),list(zip(lo,hi)),seed=seed,maxiter=maxiter,popsize=popsize,tol=1e-4,mutation=(0.4,0.9),recombination=0.8,polish=False)
    # polish with Powell
    r2=minimize(lambda x: loss(np.clip(x,lo,hi),geoms,closed,open_,False,w_contact),r.x,method='Powell',options=dict(maxiter=800,xtol=1e-3,ftol=1e-5))
    x=np.clip(r2.x,lo,hi)
    return float(loss(x,geoms,closed,open_)),x
