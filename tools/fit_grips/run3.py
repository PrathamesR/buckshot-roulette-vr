import sys,time,json; sys.path.insert(0,'/tmp/an')
import numpy as np, solve as S, solve2 as S2, grips, items_cfg as ic
key=sys.argv[1]; scale=float(sys.argv[2]); model=dict(ic.ITEMS)[key]
it=ic.make(key,model,scale); g=S.ItemGeom(it,grips.HOLE+it.shift,5000)
out={'key':key,'scale':scale}; t0=time.time()
L,x=S2.solve_ladder([g]); Lc,info=S2.cost(S2.geom_from_q(S2.ladder_q(x[0]))[1],x[1:],[g],detail=True)
out['ladder']=dict(loss=L,u=float(x[0]),t=x[1:].tolist(),info=[(a,b,{k:float(v) for k,v in c.items()}) for a,b,c in info])
for nm in ['Cup','Hold','Grip Shaft']:
    L,t=S2.solve_pure(nm,[g]); Lc,info=S2.cost(S2.geom_from_q(S2.pure_q(nm))[1],t,[g],detail=True)
    out[nm]=dict(loss=L,t=t.tolist(),info=[(a,b,{k:float(v) for k,v in c.items()}) for a,b,c in info])
out['secs']=time.time()-t0
json.dump(out,open('/tmp/an/r3_%s_%s.json'%(key.replace(' ','_'),scale),'w'))
print(key,scale,'done %.0fs'%out['secs'],flush=True)
