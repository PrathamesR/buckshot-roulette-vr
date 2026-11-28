import sys, time, json, numpy as np
sys.path.insert(0,'/tmp/an'); sys.path.insert(0,'/tmp/rel/tools')
import solve as S, grips, items_cfg as ic
from scipy.optimize import differential_evolution, minimize
from scipy.spatial import cKDTree
R=S.R
LADDER=['Grip','Grip 1','Grip 2','Grip 3','Grip 4','Grip 5']
def ladder_q(u,extra=None):
    u=float(np.clip(u,0,len(LADDER)-1.0001)); i=int(np.floor(u)); l=u-i
    q=R.rest_q.copy()
    A=R.anims[LADDER[i]]; B=R.anims[LADDER[i+1]]
    for nm,ix in R.idx.items():
        qa=A.get(nm,R.rest_q[ix]); qb=B.get(nm,R.rest_q[ix]); q[ix]=R.slerp(qa,qb,l)
    return q
def pure_q(name):
    q=R.rest_q.copy(); A=R.anims[name]
    for nm,ix in R.idx.items(): q[ix]=A.get(nm,R.rest_q[ix])
    return q
# inner (palmar) side of each sample, from the open hand: only that side counts as touching the item
_P0,_=R.pose_grip({'base':['Default pose']})
_tv=_P0[R.I[S.SK]]; _n=np.cross(_tv[:,1]-_tv[:,0],_tv[:,2]-_tv[:,0]); _n/=np.linalg.norm(_n,axis=1,keepdims=True)+1e-12
# triangles are clockwise-outward: the cross product points into the hand; outward normal = -cross
INNER=(-_n[:,0])<-0.35
def geom_from_q(q):
    P,G=R.skin(q); Pg=R.to_grip(P)
    tri=R.I[S.SK]
    Sm=Pg[tri[:,0]]*(1-S.SU-S.SV)[:,None]+Pg[tri[:,1]]*S.SU[:,None]+Pg[tri[:,2]]*S.SV[:,None]
    return Pg,Sm
def cost(Sm,t,geoms,detail=False,cov_w=40.0):
    L=0.0; info=[]
    for g in geoms:
        sd=g.sd(Sm-t)*1000.0
        pen=np.clip(-sd-1.5,0,None)
        Lp=0.05*(pen**2).sum()/len(Sm)*100+4.0*pen.max()
        Lc=0.0; gaps={}
        for dg in S.DIG+['palm']:
            m=(S.SLAB==dg)&INNER
            if not m.any(): continue
            sdm=sd[m]
            touch=((sdm>-1.5)&(sdm<6.0)).mean()            # share of this part's inner surface that lies on the item
            gaps[dg]=float(100*touch)
            want=0.30 if dg=='palm' else (0.22 if dg!='thumb' else 0.15)
            Lc+=(30.0 if dg=='palm' else 8.0)*(1.0-min(touch/want,1.0))
        Z=g.IP+t; zm=np.linalg.norm(Z-g.hole0,axis=1)<0.065
        if zm.sum()>50:
            dz,_=cKDTree(Sm).query(Z[zm]); cov=float((dz<0.006).mean())
        else: cov=0.0
        L+=Lp+Lc+cov_w*(1.0-cov)
        info.append((float(pen.max()),float((pen>3).mean()),dict(gaps,cov=float(cov*100))))
    tc=np.asarray(t)*100
    L+=0.02*(tc[0]**2+tc[2]**2)+0.2*tc[1]**2
    return (L,info) if detail else L
TB=np.array([0.08,0.025,0.08])      # shift bounds (x, y, z): y stays small so the item is held where it was designed to be
def solve_ladder(geoms,seed=0,popsize=12,maxiter=30):
    lo=[0,*(-TB)]; hi=[5,*TB]
    f=lambda x: cost(geom_from_q(ladder_q(x[0]))[1],x[1:],geoms)
    r=differential_evolution(f,list(zip(lo,hi)),seed=seed,maxiter=maxiter,popsize=popsize,tol=1e-4,polish=False,mutation=(0.4,0.9))
    r2=minimize(lambda x:f(np.clip(x,lo,hi)),r.x,method='Powell',options=dict(maxiter=500,xtol=1e-3,ftol=1e-5))
    x=np.clip(r2.x,lo,hi); return float(f(x)),x
def solve_pure(name,geoms):
    q=pure_q(name); Sm=geom_from_q(q)[1]
    lo=list(-TB); hi=list(TB)
    f=lambda t: cost(Sm,t,geoms)
    r=differential_evolution(f,list(zip(lo,hi)),seed=0,maxiter=30,popsize=12,tol=1e-4,polish=False)
    r2=minimize(lambda t:f(np.clip(t,lo,hi)),r.x,method='Powell',options=dict(maxiter=300,xtol=1e-3,ftol=1e-5))
    t=np.clip(r2.x,lo,hi); return float(f(t)),t
