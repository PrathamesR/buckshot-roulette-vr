import re,struct,sys,numpy as np
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from tscn import load
H="/mnt/user-data/uploads/app_userdata--Buckshot Roulette/vr_mod/hands/"
I="/mnt/user-data/uploads/VR Modding--Buckshot Roulette/instances/"
def surf(block):
    out=[]
    for sm in re.finditer(r'"format": (\d+),\s*"index_count": (\d+),\s*"index_data": PackedByteArray\(([^)]*)\),(.*?)"vertex_count": (\d+),\s*"vertex_data": PackedByteArray\(([^)]*)\)',block,re.S):
        n=int(sm.group(5)); data=bytes(int(x) for x in sm.group(6).split(',')); st=len(data)//n
        v=np.array([struct.unpack_from('<3f',data,i*st) for i in range(n)])
        idx=np.frombuffer(bytes(int(x) for x in sm.group(3).split(',')),dtype='<u2').reshape(-1,3)
        out.append((v,idx))
    return out
def fist():
    t=open(H+"hand_right_fist.tres").read()
    ns=0.238
    ss=surf(t); 
    allv=np.vstack([s[0] for s in ss]); mn=allv.min(0); mx=allv.max(0)
    palm=np.array([mx[0]-1.0/ns,(mn[1]+mx[1])/2,(mn[2]+mx[2])/2])
    B=np.array([[0,1,0],[0,0,1],[1,0,0]],float)*(0.0475*ns)  # columns rx,ry,rz
    return [((v-palm)@B.T,i) for v,i in ss]
def xf_from(s):
    a=[float(x) for x in re.search(r'Transform3D\(([^)]*)\)',s).group(1).split(',')]
    B=np.array(a[:9]).reshape(3,3); o=np.array(a[9:])
    M=np.eye(4); M[:3,:3]=B; M[:3,3]=o; return M
def item(name, extra={}, hide=()):
    subs,nodes=load(I+name+".tscn")
    xfs={}; out=[]
    for n,t,p,b in nodes:
        m=re.search(r'\ntransform = (Transform3D\([^)]*\))',b)
        L=xf_from(m.group(1)) if m else np.eye(4)
        if p is None: path='.'; G=np.eye(4)   # root: par-local frame
        else:
            path=n if p=='.' else p+'/'+n
            G=xfs.get(p,np.eye(4))@ (extra.get(n,L))
        xfs[path if p is not None else '.']=G
        mm=re.search(r'\nmesh = SubResource\("([^"]+)"\)',b)
        if mm and 'visible = false' not in b and n not in hide:
            for v,i in surf(subs[mm.group(1)][1]):
                out.append(((np.c_[v,np.ones(len(v))]@G.T)[:,:3],i,n))
    return out
def basis(a,b):
    a=np.array(a,float);b=np.array(b,float);c=np.cross(a,b);c/=np.linalg.norm(c);a=np.cross(b,c)
    lb=np.c_[a,b,c]; gb=np.array([[0,0,1],[0,1,0],[-1,0,0]],float).T  # columns (0,0,-1),(0,1,0),(1,0,0)
    gb=np.c_[[0,0,-1],[0,1,0],[1,0,0]]
    return gb@lb.T
def roty(a):
    c,s=np.cos(a),np.sin(a); M=np.eye(4); M[0,0]=c;M[0,2]=s;M[2,0]=-s;M[2,2]=c; return M
def draw(parts,fn,title=''):
    fig,axs=plt.subplots(1,3,figsize=(18,6))
    views=[('from behind (x right,y up)',0,1,2,1),('from the right side (fwd left,y up)',2,1,0,-1),('top (x right, fwd up)',0,2,1,-1)]
    for ax,(tt,a,b,d,sg) in zip(axs,views):
        tris=[]
        for v,i,col in parts:
            for t in i:
                p=v[t]; tris.append((sg*p[:,d].mean(),p[:,[a,b]],col,p))
        tris.sort(key=lambda x:x[0])
        for z,p,col,p3 in tris:
            n=np.cross(p3[1]-p3[0],p3[2]-p3[0]); l=np.linalg.norm(n); sh=0.55+0.45*abs(n[d])/l if l>0 else 1
            q=p.copy()
            if b==2: q[:,1]=-q[:,1]
            if a==2: q[:,0]=q[:,0]
            ax.fill(q[:,0],q[:,1],color=np.array(col)*sh,lw=0)
        ax.set_aspect('equal'); ax.set_title(tt); ax.grid(True,alpha=.3)
    fig.suptitle(title); fig.savefig(fn,dpi=70); plt.close(fig)
def hold(name,s,frac,a,b,hole=(-0.005,-0.007,-0.035),extra={},rb=None,grasp=None,hide=(),box_nodes=None):
    it=item(name,extra,hide)
    bv=np.vstack([v for v,i,n in it if (box_nodes is None or n in box_nodes)])
    mn,mx=bv.min(0),bv.max(0)
    g=mn+(mx-mn)*np.array(frac) if grasp is None else np.array(grasp)
    R=basis(a,b) if rb is None else rb
    return [(((v-g)*s)@R.T+np.array(hole),i,(0.75,0.3,0.3) if 'blade' in n else (0.5,0.55,0.8)) for v,i,n in it], (mn,mx,g)
if __name__=='__main__':
    f=[(v,i,(0.95,0.8,0.7)) for v,i in fist()]
    p,info=hold("item_handsaw",0.0681,(0.82,.5,.5),(-1,0,0),(0,0,1),extra={'handsaw blade':None})
    print(info)

def openhand(curl=None):
    t=open(H+"hand_right_open.tres").read()
    ns=float(re.search(r'metadata/vr_scale = ([\d.]+)',t).group(1))
    ss=surf(t)
    allv=np.vstack([s[0] for s in ss]); mn=allv.min(0); mx=allv.max(0)
    palm=np.array([mx[0]-1.0/ns,(mn[1]+mx[1])/2,(mn[2]+mx[2])/2])
    B=np.c_[[0,0,1],[1,0,0],[0,1,0]]*(0.0475*ns)
    out=[]
    for v,i in ss:
        if curl is not None: v=deform(v,curl)
        out.append(((v-palm)@B.T,i))
    return out
HP_N=np.array([-0.15119447,-0.92701735,0.34318955]);HP_D=np.array([-0.98850404,0.14178990,-0.05249180]);HP_L=np.array([0.0,-0.34718073,-0.93779824]);HP_A=-HP_L
HP_F={"index":[-0.8,0.05,0.26,0.86,1.45,-0.712223,-0.172634,-0.867502,-0.267827,-0.791558,-0.33342],"middle":[0.05,0.6,0.3,0.95,1.61,-0.560131,0.356102,-0.674063,0.345247,-0.756383,0.378752],"ring":[0.6,1.22,0.3,0.73,1.26,-0.485271,0.947405,-0.525929,0.908926,-0.534899,1.017669],"pinky":[1.22,9.0,0.24,0.8,1.2,-0.388581,1.373762,-0.24186,1.544081,-0.183822,1.625875]}
def ss_(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def rot(axis,ang):
    axis=axis/np.linalg.norm(axis);K=np.array([[0,-axis[2],axis[1]],[axis[2],0,-axis[0]],[-axis[1],axis[0],0]])
    return np.eye(3)+np.sin(ang)*K+(1-np.cos(ang))*K@K
def deform(verts,curl,EDGE=0.07,RAMP=0.2):
    out=verts.copy()
    for fname,ang in curl.items():
        f=HP_F[fname]
        for i,p in enumerate(verts):
            lv=p@HP_L; w=ss_(f[0]-EDGE,f[0]+EDGE,lv)*(1-ss_(f[1]-EDGE,f[1]+EDGE,lv))
            if w<=1e-4: continue
            dv=p@HP_D; q=p.copy()
            for j in [2,1,0]:
                dj=f[2+j]; s=ss_(dj-RAMP,dj+RAMP,dv)
                if s<=0: continue
                jp=HP_D*dj+HP_N*f[5+j*2]+HP_L*f[6+j*2]
                q=jp+rot(HP_A,ang[j]*s)@(q-jp)
            out[i]=out[i]+(q-p)*w
    return out
