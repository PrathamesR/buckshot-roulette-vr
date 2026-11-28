"""Python replica of tools/bake_hands.gd's posing + skinning (reads out/rig.json from tools/export_rig.gd)."""
import json, numpy as np
class Rig:
    def __init__(s,path='/tmp/xb/out/rig.json'):
        d=json.load(open(path)); s.d=d
        B=d['bones']; s.n=len(B); s.names=[b['name'] for b in B]; s.par=[b['parent'] for b in B]
        s.rest_b=np.array([b['basis'] for b in B]).reshape(-1,3,3)   # Godot Basis(x,y,z) listed as x.x,x.y,x.z,... = COLUMNS x,y,z
        s.rest_b=np.transpose(s.rest_b,(0,2,1))                     # -> matrix with columns x,y,z
        s.rest_o=np.array([b['origin'] for b in B])
        s.bind=[(b['bone'],np.transpose(np.array(b['basis']).reshape(3,3)),np.array(b['origin'])) for b in d['binds']]
        s.V=np.array(d['verts']); s.bi=np.array(d['bones_idx']).reshape(-1,4); s.W=np.array(d['weights']).reshape(-1,4); s.I=np.array(d['index']).reshape(-1,3)
        s.anims={k:{b:np.array(q) for b,q in v.items()} for k,v in d['anims'].items()}
        s.rot=np.transpose(np.array(d['rot']).reshape(3,3)); s.anchor=np.array(d['anchor']); s.scale=d['scale']
        s.order=[]  # parents first
        seen=set()
        def visit(i):
            if i in seen: return
            if s.par[i]>=0: visit(s.par[i])
            seen.add(i); s.order.append(i)
        for i in range(s.n): visit(i)
        s.idx={n:i for i,n in enumerate(s.names)}
        s.rest_q=np.array([s.q_from_mat(m) for m in s.rest_b])
    @staticmethod
    def q_from_mat(m):
        t=np.trace(m)
        if t>0:
            r=np.sqrt(1+t); w=r/2; x=(m[2,1]-m[1,2])/(2*r); y=(m[0,2]-m[2,0])/(2*r); z=(m[1,0]-m[0,1])/(2*r)
        elif m[0,0]>m[1,1] and m[0,0]>m[2,2]:
            r=np.sqrt(1+m[0,0]-m[1,1]-m[2,2]); x=r/2; w=(m[2,1]-m[1,2])/(2*r); y=(m[0,1]+m[1,0])/(2*r); z=(m[0,2]+m[2,0])/(2*r)
        elif m[1,1]>m[2,2]:
            r=np.sqrt(1+m[1,1]-m[0,0]-m[2,2]); y=r/2; w=(m[0,2]-m[2,0])/(2*r); x=(m[0,1]+m[1,0])/(2*r); z=(m[1,2]+m[2,1])/(2*r)
        else:
            r=np.sqrt(1+m[2,2]-m[0,0]-m[1,1]); z=r/2; w=(m[1,0]-m[0,1])/(2*r); x=(m[0,2]+m[2,0])/(2*r); y=(m[1,2]+m[2,1])/(2*r)
        return np.array([x,y,z,w])
    @staticmethod
    def mat_from_q(q):
        x,y,z,w=q/np.linalg.norm(q)
        return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
    @staticmethod
    def slerp(a,b,t):
        d=np.dot(a,b)
        if d<0: b=-b; d=-d
        if d>0.9995:
            q=a+(b-a)*t; return q/np.linalg.norm(q)
        th=np.arccos(d); return (np.sin((1-t)*th)*a+np.sin(t*th)*b)/np.sin(th)
    def pose_q(s,spec):
        """spec: dict digit-> (A,B,w) or (A,) ; 'base' default. Returns local rotation quats per bone (n,4)"""
        digits={'palm':['Wrist_R','Palm_R']}
        for f in ['Thumb','Index','Middle','Ring','Little']:
            digits[f.lower()]=[n for n in ["%s_%s_R"%(f,b) for b in ["Metacarpal","Proximal","Intermediate","Distal"]] if n in s.idx]
        q=s.rest_q.copy()
        for key,bl in digits.items():
            sp=spec.get(key,spec['base'])
            A=s.anims[sp[0]]; Bq=A; w=0.0
            if len(sp)==3: Bq=s.anims[sp[1]]; w=sp[2]
            for nm in bl:
                qa=A.get(nm,s.rest_q[s.idx[nm]]); qb=Bq.get(nm,s.rest_q[s.idx[nm]])
                q[s.idx[nm]]=s.slerp(qa,qb,w)
        return q
    def skin(s,q):
        G=[None]*s.n
        for i in s.order:
            M=np.eye(4); M[:3,:3]=s.mat_from_q(q[i]); M[:3,3]=s.rest_o[i]
            G[i]=M if s.par[i]<0 else G[s.par[i]]@M
        mats=[]
        for (bone,bb,bo) in s.bind:
            Bm=np.eye(4); Bm[:3,:3]=bb; Bm[:3,3]=bo; mats.append(G[bone]@Bm)
        mats=np.array(mats)
        Vh=np.c_[s.V,np.ones(len(s.V))]
        out=np.zeros((len(s.V),3)); ws=np.zeros(len(s.V))
        for k in range(4):
            w=s.W[:,k]; m=mats[s.bi[:,k]]
            p=np.einsum('nij,nj->ni',m,Vh)[:,:3]
            out+=p*w[:,None]; ws+=w
        return out/np.maximum(ws,1e-4)[:,None], G
    def to_grip(s,P): return ((P-s.anchor)*s.scale)@s.rot.T
    def pose_grip(s,spec):
        P,G=s.skin(s.pose_q(spec)); return s.to_grip(P),G
