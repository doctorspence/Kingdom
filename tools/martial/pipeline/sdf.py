import numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
from rigdef import *
class BodySDF:
    def __init__(s,f='body1.npz'):
        d=np.load(f); s.v=d['vs'].astype(float); s.W=d['W']; T=tris(d['li'],d['ls'],d['lt']); n=np.zeros_like(s.v)
        fn=np.cross(s.v[T[:,1]]-s.v[T[:,0]],s.v[T[:,2]]-s.v[T[:,0]])
        for k in range(3): np.add.at(n,T[:,k],fn)
        s.n=n/np.linalg.norm(n,axis=1,keepdims=True); s.kd=cKDTree(s.v)
    def __call__(s,p,sub=None,k=4):
        d,i=s.kd.query(p,k=k,workers=6); w=1/(d+1e-4); w/=w.sum(1,keepdims=True)
        return (((p[:,None]-s.v[i])*s.n[i]).sum(2)*w).sum(1)
def capsule(p,a,b,ra,rb):
    ab=b-a; t=np.clip(((p-a)@ab)/(ab@ab),0,1); return np.linalg.norm(p-a-t[:,None]*ab,axis=1)-(ra+(rb-ra)*t), t
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def sst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def grid(lo,hi,h):
    ax=[np.arange(l,u+h,h) for l,u in zip(lo,hi)]; g=np.stack(np.meshgrid(*ax,indexing='ij'),-1); return g.reshape(-1,3),g.shape[:3]
def surface(f,lo,hi,h):
    p,sh=grid(lo,hi,h); val=f(p).reshape(sh); v,t,_,_=marching_cubes(val,0,spacing=(h,)*3); return v+np.array(lo),t
def cut(v,t,keep):
    m=keep(v); t=t[m[t].all(1)]; u,inv=np.unique(t,return_inverse=True); return v[u],inv.reshape(-1,3)
S0=lambda b:(BMAT(b)@np.append(UJ[b],1))[:3]
_BM=None
def BMAT(b):
    global _BM
    if _BM is None: _BM=np.load('BM.npy')
    return _BM[IX[b]]
def clean(v,t):
    # drop bow-tie corners and specks, then smooth the cut edges
    for _ in range(3):
        e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u,c=np.unique(e,axis=0,return_counts=True); b=u[c==1]; deg=np.bincount(b.ravel(),minlength=len(v)); bad=deg>2
        if not bad.any(): break
        t=t[~bad[t].any(1)]; v,t=pack(v,t)
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
    g=sp.csr_matrix((np.ones(len(t)*2),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),shape=(len(v),)*2); n,l=cc(g,False); k=np.bincount(l).argmax(); t=t[(l==k)[t].all(1)]
    return pack(v,t)
def pack(v,t): u,i=np.unique(t,return_inverse=True); return v[u],i.reshape(-1,3)
def edges(t): e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); return np.unique(e,axis=0,return_counts=True)
def smooth_border(v,t,n=12,a=.5):
    u,c=edges(t); b=u[c==1]; v=v.copy(); idx=np.unique(b); s=np.zeros_like(v); d=np.zeros(len(v)); np.add.at(d,b.ravel(),1)
    for _ in range(n):
        s[:]=0; np.add.at(s,b[:,0],v[b[:,1]]); np.add.at(s,b[:,1],v[b[:,0]]); v[idx]+=a*(s[idx]/d[idx,None]-v[idx])
    return v
def relax(v,t,n=6,a=.4,keep=None):
    u,c=edges(t); bd=np.unique(u[c==1]); m=np.ones(len(v),bool); m[bd]=False
    d=np.zeros(len(v)); np.add.at(d,u.ravel(),1); v=v.copy()
    for _ in range(n):
        s=np.zeros_like(v); np.add.at(s,u[:,0],v[u[:,1]]); np.add.at(s,u[:,1],v[u[:,0]]); q=v+a*(s/d[:,None]-v); v[m]=q[m]
    return v
def rag(a,seed,deep=(),amp=.010):
    """A worn edge along an angle: small wear plus a few real tears [angle, width, depth]."""
    r=np.random.RandomState(seed); o=np.zeros_like(a)
    for k in (3,5,9,14,23,37): o+=np.sin(a*k+r.rand()*6.28)*amp*(4/(k+3))
    for c,w,dp in deep:
        x=np.abs((a-c+np.pi)%(2*np.pi)-np.pi)/w; o+=dp*np.clip(1-x,0,1)**1.3
    return o
class MeshSDF(BodySDF):
    def __init__(s,v,T):
        s.v=v.astype(float); n=np.zeros_like(s.v); fn=np.cross(s.v[T[:,1]]-s.v[T[:,0]],s.v[T[:,2]]-s.v[T[:,0]])
        for k in range(3): np.add.at(n,T[:,k],fn)
        s.n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12); s.kd=cKDTree(s.v)
def radial_out(v,t,y0,y1,layer,gap,cx=0,cz=-.005,na=96,ny=60):
    """Pushes an outer tube (by angle and height) at least `gap` outside another layer."""
    a=np.arctan2(layer[:,0]-cx,layer[:,2]-cz); r=np.hypot(layer[:,0]-cx,layer[:,2]-cz); ia=((a+np.pi)/(2*np.pi)*na).astype(int)%na; iy=np.clip(((layer[:,1]-y0)/(y1-y0)*ny).astype(int),0,ny-1); ok=(layer[:,1]>y0-.01)&(layer[:,1]<y1+.01)
    R_=np.zeros((ny,na)); np.maximum.at(R_,(iy[ok],ia[ok]),r[ok])
    # a draped cloth bridges hollows: widest over neighbouring angles, and never narrower below
    for k in range(1,5): R_=np.maximum(R_,np.maximum(np.roll(R_,1,1),np.roll(R_,-1,1))*np.cos(2*np.pi/na*1.0))
    for i in range(ny-2,-1,-1): R_[i]=np.maximum(R_[i],R_[i+1]*.995)
    from scipy.ndimage import gaussian_filter; R_=gaussian_filter(R_,(1.5,1.2),mode=('nearest','wrap'))
    m=(v[:,1]<y1)&(np.abs(v[:,0])<.30); va=np.arctan2(v[m,0]-cx,v[m,2]-cz); vr=np.hypot(v[m,0]-cx,v[m,2]-cz); fa=(va+np.pi)/(2*np.pi)*na-.5; fy=np.clip((v[m,1]-y0)/(y1-y0)*ny-.5,0,ny-1.001); i0=np.floor(fa).astype(int); j0=np.floor(fy).astype(int); ua=fa-i0; uy=fy-j0
    g=lambda j,i:R_[j,i%na]; need=(g(j0,i0)*(1-ua)+g(j0,i0+1)*ua)*(1-uy)+(g(j0+1,i0)*(1-ua)+g(j0+1,i0+1)*ua)*uy+gap
    s=np.maximum(need/np.maximum(vr,1e-6),1); v=v.copy(); v[m,0]=cx+(v[m,0]-cx)*s; v[m,2]=cz+(v[m,2]-cz)*s; return v
