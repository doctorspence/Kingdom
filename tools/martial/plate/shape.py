"""War plate for the Martial: chest, shoulders, helm and legs, built in the game's resting pose (arms out). Original design."""
import numpy as np, sys
B=np.load('plate/body.npz'); V=B['v']; T=B['t']; Wb=B['W']; BN=[str(x) for x in B['names']]; IX={n:i for i,n in enumerate(BN)}
nrm=lambda a:a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-9); ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
PL=[]   # every plate: v n uv t W mat + rect data
def wt(**k):
    w=np.zeros(len(BN)); 
    for n,x in k.items(): w[IX[n]]=x
    return w/w.sum()
def PLW(W,n,M,N): return None if W.ndim>1 else W
def grid(P,mat='steel',W=None,th=.004,trim=.010,edges='uvUV',lift=.0032,item='chest',close=False,tm='brass',bev=.0025,tag=''):
    """a plate from a sheet of points P[nv,nu]: thick, with a raised rolled band along the chosen edges (u/U left/right, v/V first/last row)"""
    nv,nu=P.shape[:2]
    def arc(Q,ax): d=np.linalg.norm(np.diff(Q,axis=ax),axis=2).mean(1-ax); return np.r_[0,np.cumsum(d)]
    su,sv=arc(P,1),arc(P,0); Lu,Lv=su[-1],sv[-1]
    def lines(L,s,lo,hi,n):
        x=list(np.linspace(0,L,n)); 
        for on,f in((lo,lambda a:a),(hi,lambda a:L-a)):
            x=[a for a in x if not on or a in(0,L) or min(abs(f(a)),9)>trim*1.45]
            if on: x+=[f(a) for a in(bev*.6,trim*.5,trim-bev*.6,trim+bev*.4)]
        return np.unique(np.round(x,6))
    a=lines(Lu,su,'u' in edges and not close,'U' in edges and not close,nu); b=lines(Lv,sv,'v' in edges,'V' in edges,nv)
    fu=np.interp(a,su,np.arange(nu)); fv=np.interp(b,sv,np.arange(nv))
    from scipy.ndimage import map_coordinates as mc
    g=np.meshgrid(fv,fu,indexing='ij'); Q=np.stack([mc(P[...,k],g,order=1) for k in range(3)],-1)
    du=np.gradient(Q,axis=1); dv=np.gradient(Q,axis=0)
    if close: du[:,0]=du[:,-1]=Q[:,1]-Q[:,-2]
    n=nrm(np.cross(du,dv)); A,B_=np.meshgrid(a,b); e=np.full(A.shape,9.)
    if 'u' in edges and not close: e=np.minimum(e,A)
    if 'U' in edges and not close: e=np.minimum(e,Lu-A)
    if 'v' in edges: e=np.minimum(e,B_)
    if 'V' in edges: e=np.minimum(e,Lv-B_)
    h=np.where(e<9,lift*np.clip(e/(bev*.6)*.6+.4,0,1)*(1-ss(trim-bev*.6,trim+bev*.4,e)),0); O=Q+n*h[...,None]; I=Q-n*th
    # normals of the finished surface
    du=np.gradient(O,axis=1); dv=np.gradient(O,axis=0)
    if close: du[:,0]=du[:,-1]=O[:,1]-O[:,-2]
    no=nrm(np.cross(du,dv)); M,N=A.shape; id_=np.arange(M*N).reshape(M,N); q=np.stack([id_[:-1,:-1],id_[:-1,1:],id_[1:,1:],id_[1:,:-1]],-1).reshape(-1,4)
    tr=lambda q:np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); v=[O.reshape(-1,3)]; nn=[no.reshape(-1,3)]; uv=[np.stack([A,B_],-1).reshape(-1,2)]; t=[tr(q)]; o=M*N
    # (the inside is the same sheet seen from behind: the material draws both sides)
    def rim(ix,sign):
        nonlocal o
        a_=O.reshape(-1,3)[ix]; b_=I.reshape(-1,3)[ix]; tg=np.gradient(a_,axis=0); rn=nrm(np.cross(tg,a_-b_))*sign; k=len(ix); v.append(np.vstack([a_,b_])); nn.append(np.vstack([rn,rn])); u_=np.stack([A,B_],-1).reshape(-1,2)[ix]; uv.append(np.vstack([u_,u_])); j=np.arange(k-1); f=np.vstack([np.c_[j,j+k,j+1],np.c_[j+1,j+k,j+k+1]]); t.append((f if sign>0 else f[:,::-1])+o); o+=2*k
    rim(id_[0],1); rim(id_[-1],-1)
    if not close: rim(id_[:,0],-1); rim(id_[:,-1],1)
    v=np.vstack(v); nn=np.vstack(nn); t=np.vstack(t); f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); bad=(f*nn[t].mean(1)).sum(1)<0; t[bad]=t[bad][:,::-1]
    PL.append(dict(v=v,n=nn,uv=np.vstack(uv),t=t,W=np.tile(W,(len(v),1)) if W.ndim==1 else W,mat=mat,item=item,size=(Lu,Lv),trim=trim if edges else 0,edges=edges if not close else edges.replace('u','').replace('U',''),tm=tm,tag=tag,surf=(O,no,PLW(W,len(v),M,N))))
    return PL[-1]['surf']
def stud(p,n,r,W,item,mat='brass',flat=.55):
    n=nrm(np.asarray(n,float)); a=nrm(np.cross(n,[.3,.9,.2])); b=np.cross(n,a); v=[p+n*r*flat]; nn=[n]; 
    for k in(1,2):
        th=k*np.pi/4; 
        for i in range(8): d=a*np.cos(i*np.pi/4)+b*np.sin(i*np.pi/4); v.append(p+d*r*np.sin(th)+n*r*flat*np.cos(th)); nn.append(nrm(d*np.sin(th)*flat+n*np.cos(th)))
    t=[[0,1+i,1+(i+1)%8] for i in range(8)]; 
    for i in range(8): j=(i+1)%8; t+=[[1+i,9+i,9+j],[1+i,9+j,1+j]]
    v=np.array(v); nn=np.array(nn); t=np.array(t); uv=np.c_[(v-p)@a,(v-p)@b]+r; PL.append(dict(v=v,n=nn,uv=uv,t=t,W=np.tile(W,(len(v),1)),mat=mat,item=item,size=(2*r,2*r),trim=0,edges='',tm='brass',tag='stud',surf=None))
def studs(surf,uvs,r,W,item,mat='brass',mirror=False):
    O,no=surf[:2]; W=surf[2] if surf[2] is not None else W; M,N=O.shape[:2]
    for u,v in uvs: i,j=int(round(v*(M-1))),int(round(u*(N-1))); stud(O[i,j]-no[i,j]*r*.1,no[i,j],r,W,item,mat)
# ---- how far the body reaches in every direction
def reach(C,ax,ref,sel,ts,nth,wid=.03):
    """radius round an axis: C(t) centre, ax axis direction, ref the direction of angle 0"""
    P=V[sel]; n=np.unique(T); out=np.zeros((len(ts),nth)); s2=nrm(np.cross(ax,ref)); th=np.linspace(-np.pi,np.pi,nth)
    for i,t in enumerate(ts):
        c=C(t); q=P-c; h=q@ax; m=np.abs(h)<wid; q=q[m]; x=q@ref; y=q@s2; a=np.arctan2(y,x); r=np.hypot(x,y)
        for j,b in enumerate(th): d=np.abs((a-b+np.pi)%(2*np.pi)-np.pi); k=d<.22; out[i,j]=r[k].max() if k.any() else np.nan
    for i in range(len(ts)): g=np.isfinite(out[i]); out[i]=np.interp(th,th[g],out[i][g],period=2*np.pi) if g.any() else .1
    from scipy.ndimage import gaussian_filter as G; o=np.c_[out[:,:-1],out[:,:-1],out[:,:-1]]; o=G(o,(1.,1.8)); return th,np.c_[o[:,nth-1:2*nth-2],o[:,nth-1]]
Z=np.array([0,0,1.]); Y=np.array([0,1.,0]); X=np.array([1.,0,0])
w3=Wb.argmax(1); arm=np.array([any(s in BN[k] for s in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')) for k in w3])
tor=~arm&(np.abs(V[:,0])<.215)
ys=np.linspace(.84,1.54,29); cz=lambda y:np.interp(y,[.84,1.,1.2,1.4,1.54],[-.01,.0,.004,-.022,-.018]); th,RT=reach(lambda y:np.array([0,y,cz(y)]),Y,Z,tor,ys,73)
def torso(y,a,off=0.):
    """a point round the trunk: a = 0 front, + his left"""
    from scipy.ndimage import map_coordinates as mc
    y,a=np.broadcast_arrays(np.asarray(y,float),np.asarray(a,float))
    if y.ndim==0: return torso(y[None],a[None],off)[0]
    aw=(a+np.pi)%(2*np.pi)-np.pi; r=mc(RT,[np.interp(y,ys,np.arange(len(ys))),(aw+np.pi)/(2*np.pi)*72],order=1)+off; return np.stack([np.sin(a)*r,y,cz(y)+np.cos(a)*r],-1)
def mirror(first):
    """the same for his right side"""
    sw=np.array([IX.get(n[:-2]+('_r' if n.endswith('_l') else '_l'),i) if n[-2:] in('_l','_r') else i for i,n in enumerate(BN)])
    for p in PL[first:]:
        q=dict(p); q['v']=p['v']*[-1,1,1]; q['n']=p['n']*[-1,1,1]; q['t']=p['t'][:,::-1]; q['W']=p['W'][:,sw]; q['mirror']=len(PL); q['of']=p; PL.append(q)
