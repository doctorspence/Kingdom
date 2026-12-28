"""Small modelling kit: straps, rings, tubes, rounded boxes. Every part = dict(v,q,g) ; g = metre coordinates along/across the material."""
import numpy as np
def nrm(x): return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-12)
def join(*parts):
    v=[];q=[];g=[];o=0;off=0
    for p in parts: v.append(p['v']);q.append(p['q']+o);k=p['g'].copy();k[:,1]+=off-k[:,1].min();off=k[:,1].max()+.002;g.append(k);o+=len(p['v'])
    return dict(v=np.vstack(v),q=np.vstack(q),g=np.vstack(g))
def flip(p): return dict(p,q=p['q'][:,::-1])
def orient(p,c=None):
    """Makes a closed part face outwards."""
    v,q=p['v'],p['q']; a=v[q[:,0]]; n=np.cross(v[q[:,2]]-a,v[q[:,3]]-v[q[:,1]]); vol=((v[q].mean(1)-v.mean(0))*n).sum()
    return p if vol>0 else flip(p)
def gridq(nu,nv,cu,cv):
    I=np.arange(nu*nv).reshape(nv,nu); 
    if cu: I=np.hstack([I,I[:,:1]])
    if cv: I=np.vstack([I,I[:1]])
    return np.stack([I[:-1,:-1],I[:-1,1:],I[1:,1:],I[1:,:-1]],-1).reshape(-1,4)
def sweep(path,out,up,prof,closed=False,caps=True):
    """prof(M,2) = (across [up], outward) closed loop; path N x 3. out/up N x 3 unit frames. prof may be N x M x 2."""
    path=np.asarray(path,float); N=len(path); prof=np.asarray(prof,float); P=prof if prof.ndim==3 else np.broadcast_to(prof,(N,)+prof.shape); M=P.shape[1]
    v=path[:,None]+up[:,None]*P[...,0:1]+out[:,None]*P[...,1:2]
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]; pm=np.vstack([P.mean(0),P.mean(0)[:1]]); sl=np.linalg.norm(np.diff(pm,axis=0),axis=1); inn=(np.maximum(pm[:-1,1],pm[1:,1])<=pm[:,1].min()+.0013)&(sl>.005); sl=np.where(inn,sl*.12,sl); pl=np.r_[0,np.cumsum(sl)][:-1]
    # a doubled column/row keeps material coordinates continuous
    vv=np.concatenate([v,v[:,:1]],1); w=pl[-1]+sl[-1]; gg=np.stack(np.broadcast_arrays(s[:,None],np.r_[pl,w][None]),-1)
    if closed:
        vv=np.concatenate([vv,vv[:1]],0); L=s[-1]+np.linalg.norm(path[0]-path[-1]); gg=np.concatenate([gg,gg[:1]+[L,0]],0)
    n,m=vv.shape[:2]; p=dict(v=vv.reshape(-1,3).copy(),q=gridq(m,n,False,False),g=gg.reshape(-1,2).copy())
    top=(pl[1],pl[2]) if M==8 and inn.sum()==1 else None
    if caps and not closed:
        for k,row in ((0,v[0]),(N-1,v[-1])):
            c=row.mean(0); o=len(p['v']); mm=len(row); h=mm//2
            # strip cap: pairs across the loop
            q=[]; 
            for i in range(h-1): q.append((i,i+1,mm-2-i if mm-2-i>=0 else 0,mm-1-i))
            q=np.array(q)+o; q=q if k else q[:,::-1]
            p=dict(p,v=np.vstack([p['v'],row]),q=np.vstack([p['q'],q]),g=np.vstack([p['g'],np.c_[(s[k]+.0)+P[k,:,1]-P[k,:,1].min(),w+.003+P[k,:,0]-P[k,:,0].min()]]))
    p=orient(p)
    if top: p['top']=np.array(top)
    return p
def rrect(w,h,r=.0012,edge=1):
    """rounded rectangle loop, w across, from outward 0 to h"""
    a=w/2; pts=[]
    for cx,cy,a0 in ((a-r,h-r,0),(-a+r,h-r,90),(-a+r,r,180),(a-r,r,270)):
        for k in range(edge+1): t=np.radians(a0+90*k/edge); pts.append((cx+r*np.cos(t),cy+r*np.sin(t)))
    return np.array(pts)
def circ(r,n=8,ry=None): t=np.arange(n)/n*2*np.pi; return np.c_[r*np.cos(t),(ry or r)*np.sin(t)]
def frames(path,ref,closed=False):
    """out = ref made square to the path, up = across"""
    p=np.asarray(path,float); t=(np.roll(p,-1,0)-np.roll(p,1,0)) if closed else np.gradient(p,axis=0); t=nrm(t); ref=np.broadcast_to(ref,p.shape)
    o=nrm(ref-(ref*t).sum(1,keepdims=True)*t); return o,np.cross(t,o)
def tube(path,r,n=8,ref=(0.13,.21,.97),closed=False,caps=True):
    o,u=frames(path,np.array(ref,float),closed); return sweep(path,o,u,circ(r,n),closed,caps)
def rbox(size,r=.006,n=6,bulge=0,f=None):
    """rounded box centred on 0 with optional pillow bulge"""
    s=np.array(size)/2; parts=[]; t=np.linspace(-1,1,n+1); 
    # denser near the edges so the rounding is smooth
    t=np.sign(t)*(1-(1-np.abs(t))**1.6)
    A,B=np.meshgrid(t,t); 
    for ax in range(3):
        for sg in (-1,1):
            p=np.zeros((n+1,n+1,3)); p[...,ax]=sg; p[...,(ax+1)%3]=A; p[...,(ax+2)%3]=B
            x=p.reshape(-1,3)*s; inner=np.clip(x,-(s-r),s-r); d=x-inner; x=inner+nrm(d)*np.minimum(np.linalg.norm(d,axis=1,keepdims=True),r)
            if bulge: u=x/s; x=x+np.sign(u)*bulge*np.abs(u)**1*np.prod([np.where(np.arange(3)==k,1,1-u[:,[k]]**2*.85)*1. for k in range(3)],axis=0)*np.array([1,1,1])
            q=gridq(n+1,n+1,False,False); q=q if sg>0 else q[:,::-1]
            parts.append(dict(v=x,q=q,g=np.c_[x[:,(ax+1)%3],x[:,(ax+2)%3]]))
    p=join(*parts); 
    if f: p['v']=f(p['v'])
    return p
def dome(r,h,n=10,m=3):
    t=np.linspace(0,np.pi/2,m+1); a=np.arange(n+1)/n*2*np.pi; v=np.stack([np.outer(np.cos(t),np.cos(a))*r,np.outer(np.cos(t),np.sin(a))*r,np.outer(np.sin(t),np.ones(n+1))*h],-1)
    return dict(v=v.reshape(-1,3),q=gridq(n+1,m+1,False,False),g=v[...,:2].reshape(-1,2))
def place(p,c,x,y,z=None):
    """local x,y,z axes -> world"""
    x=nrm(np.array(x,float)); y=np.array(y,float); y=nrm(y-(y@x)*x); z=np.cross(x,y) if z is None else z; return dict(p,v=np.asarray(c)+p['v']@np.stack([x,y,z]))
NSIGN=1
class Hull:
    """A taut band round a set of points seen from above (convex), as distance by angle."""
    def __init__(s,pts,gap=0,cx=0,cz=0,n=180):
        from scipy.spatial import ConvexHull
        p=pts[:,[0,2]]-[cx,cz]; h=p[ConvexHull(p).vertices]; s.c=(cx,cz); a=np.linspace(0,2*np.pi,n,endpoint=False); d=np.c_[np.sin(a),np.cos(a)]
        A=h; B=np.roll(h,-1,0); e=B-A; nn=np.c_[e[:,1],-e[:,0]]; nn=nn/np.linalg.norm(nn,axis=1,keepdims=True); k=(A*nn).sum(1); nn*=np.sign(k)[:,None]; k=np.abs(k)+gap
        den=d@nn.T; r=np.where(den>1e-6,k/np.maximum(den,1e-6),9).min(1)
        for _ in range(3): r=np.maximum(r,(np.roll(r,1)+2*r+np.roll(r,-1))/4)
        s.a=a; s.r=r
    def R(s,a): return np.interp(np.mod(a,2*np.pi),np.r_[s.a,2*np.pi],np.r_[s.r,s.r[0]])
    def P(s,a,y=0,off=0): 
        a=np.asarray(a,float); r=s.R(a)+off; return np.stack(np.broadcast_arrays(s.c[0]+np.sin(a)*r,y,s.c[1]+np.cos(a)*r),-1)
    def N(s,a):
        e=.03; t=s.P(np.asarray(a)+e)-s.P(np.asarray(a)-e); return nrm(np.stack([-t[...,2],np.zeros_like(t[...,0]),t[...,0]],-1)*[1,1,1])*NSIGN
