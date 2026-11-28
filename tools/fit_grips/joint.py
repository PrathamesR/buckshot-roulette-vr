import sys,time,json; sys.path.insert(0,'/tmp/an'); sys.path.insert(0,'/tmp/rel/tools')
import numpy as np, solve as S, solve2 as S2, grips, items_cfg as ic
from scipy.optimize import differential_evolution, minimize
key=sys.argv[1]; model=dict(ic.ITEMS)[key]
SC={'beer':(1.0,0.8),'cigarettes':(1.0,0.8),'expired medicine':(1.0,0.75),'handsaw':(1.0,0.85),'magnifying glass':(1.0,0.8),'handcuffs':(1.0,0.85),'adrenaline':(1.0,0.84)}[key]
R=S.R; tri=R.I
rng=np.random.default_rng(5); n=9000
P0,_=R.pose_grip({'base':['Default pose']}); tv=P0[tri]
ar=np.linalg.norm(np.cross(tv[:,1]-tv[:,0],tv[:,2]-tv[:,0]),axis=1)
DK=rng.choice(len(tri),n,p=ar/ar.sum()); du,dv=rng.random(n),rng.random(n); f=du+dv>1; du[f],dv[f]=1-du[f],1-dv[f]
def dense(Pg): return Pg[tri[DK,0]]*(1-du-dv)[:,None]+Pg[tri[DK,1]]*du[:,None]+Pg[tri[DK,2]]*dv[:,None]
us=[]
for sc in SC:
    r=json.load(open('/tmp/an/r3_%s_%s.json'%(key.replace(' ','_'),sc))); us.append(r['ladder']['u'])
cands=[('Grip',0.0)]+[(nm,None) for nm in ('Hold','Cup','Grip Shaft')]
for u in sorted(set([round(us[0],2),round(us[1],2),round(sum(us)/2,2)])):
    if u>0.02: cands.append(('ladder',u))
geoms={sc:S.ItemGeom(ic.make(key,model,sc),grips.HOLE+ic.make(key,model,sc).shift,5000) for sc in SC}
TB=S2.TB
out={'key':key,'sizes':SC,'res':[]}; t0=time.time()
for nm,u in cands:
    q=S2.ladder_q(u) if nm in('ladder','Grip') else S2.pure_q(nm)
    Pg,Sm=S2.geom_from_q(q); D=dense(Pg); row={'shape':nm,'u':u,'sizes':{}}
    for sc in SC:
        g=geoms[sc]
        f=lambda t:S2.cost(Sm,t,[g])
        lo=list(-TB); hi=list(TB)
        r=differential_evolution(f,list(zip(lo,hi)),seed=1,maxiter=25,popsize=10,tol=1e-4,polish=False)
        r2=minimize(lambda t:f(np.clip(t,lo,hi)),r.x,method='Powell',options=dict(maxiter=300,xtol=1e-3,ftol=1e-5))
        t=np.clip(r2.x,lo,hi); L,info=S2.cost(Sm,t,[g],detail=True)
        pm=float(np.clip(-g.sd(D-t)*1000,0,None).max())
        row['sizes'][str(sc)]=dict(t=t.tolist(),loss=float(L),pen=pm,info=[(a,b,{k:float(v) for k,v in c.items()}) for a,b,c in info])
    out['res'].append(row)
    print(key,nm,u,[(sc,round(row['sizes'][str(sc)]['loss'],1),round(row['sizes'][str(sc)]['pen'],1)) for sc in SC],round(time.time()-t0),flush=True)
json.dump(out,open('/tmp/an/r5_%s.json'%key.replace(' ','_'),'w'))
