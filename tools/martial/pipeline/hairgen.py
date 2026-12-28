"""Hair and beards as locks: every style of the character creator, grown from the scalp, combed, and laid over the head."""
import numpy as np
from head0 import *
HV=V0+rugged(V0,N0)*(neckfade(V0)>0)[:,None]; HN=normals(HV,T0); OUT=~np.isin(np.arange(len(HV)),np.unique(li[(fs[qv]==7)|(fs[qv]==8)|((fs[qv]>=2)&(fs[qv]<=5))]))
SK=np.where(OUT&(HV[:,1]>1.30))[0]; KD=cKDTree(HV[SK])
nrm=lambda x:x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-12)
def surf(p,k=5):
    d,i=KD.query(p,k=k); w=1/(d+2e-4)**2; w/=w.sum(-1,keepdims=True); i=SK[i]; n=nrm((HN[i]*w[...,None]).sum(-2)); s=(((p[...,None,:]-HV[i])*HN[i]).sum(-1)*w).sum(-1); return s,n
Yk=lambda k:1.7004+.009*np.asarray(k,float)
# Big sculpted locks, as in other RPGs: fewer and wider, combed smooth, arched and pointed. fine() = the small hairs (brows, hairline).
CH={'on':False}
class chunky:
    def __init__(s,on): s.on=on
    def __enter__(s): s.was=CH['on']; CH['on']=s.on
    def __exit__(s,*a): CH['on']=s.was
def big(f):
    def g(*a,**k):
        with chunky(True): return f(*a,**k)
    return g
def fine(f):
    def g(*a,**k):
        with chunky(False): return f(*a,**k)
    return g
ang=lambda p:np.arctan2(np.abs(p[...,0]),p[...,2]+.004)/np.radians(30)
NAT=[7.6,7.4,3.2,-.1,-5.5,-8.6,-9.0]
def line(p,l): l=list(l)+[l[-1]]*(7-len(l)); return Yk(np.interp(ang(p),np.arange(7),l))
def scatter(mask,n,rng,w=None):
    """n even points on the head triangles whose corners pass mask"""
    if CH['on']: n=int(n*CH.get('n',.62))
    m=mask[T0].all(1)&OUT[T0].all(1); T=T0[m]; a=np.linalg.norm(np.cross(HV[T[:,1]]-HV[T[:,0]],HV[T[:,2]]-HV[T[:,0]]),axis=1); 
    k=rng.choice(len(T),n*8,p=a/a.sum()); r=rng.rand(n*8,2); f=r.sum(1)>1; r[f]=1-r[f]; P=HV[T[k,0]]*(1-r.sum(1))[:,None]+HV[T[k,1]]*r[:,:1]+HV[T[k,2]]*r[:,1:]
    # farthest-ish choice for even cover
    A=a.sum(); rad=np.sqrt(A/n)*.72; keep=[]; t=cKDTree(P); dead=np.zeros(len(P),bool)
    for i in range(len(P)):
        if dead[i]: continue
        keep.append(i); dead[t.query_ball_point(P[i],rad)]=True
        if len(keep)>=n: break
    return P[keep]
def grow(root,flow,L,rng,grav=.35,lift=.5,vol=.010,wave=.15,layer=None,ds=.006,clump=.25,floor=.0016,sway=None,M=7):
    """root N,3; flow(p,n)->dir; L lengths. Returns N,K,3 paths (even steps along each lock) and normals."""
    if CH['on']: wave*=.35; clump*=.35; vol*=1.15; M=max(M,8)
    N=len(root); K=int(np.ceil(L.max()/ds))+1; P=np.zeros((N,K,3)); NN=np.zeros((N,K,3)); p=root.copy(); s,n=surf(p); ph=rng.rand(N,3)*6.28; fr=rng.uniform(.6,1.4,N); lay=rng.rand(N) if layer is None else layer; jit=rng.normal(0,1,(N,3))*clump; t=None
    for k in range(K):
        P[:,k]=p; s,n=surf(p); NN[:,k]=n; u=k*ds; f=flow(p,n)+jit+np.stack([np.sin(u*70*fr+ph[:,i]) for i in range(3)],1)*wave; f=nrm(f-(f*n).sum(1,keepdims=True)*n)
        rel=np.clip(u/L,0,1)[:,None]; d=f*(1-grav*rel)+n*lift*np.clip(1-rel*2.2,-.15,1)+np.array([0,-1.,0])*grav*(.35+1.3*rel); 
        t=nrm(d) if t is None else nrm(.55*t+.45*nrm(d)); p=p+t*ds; s,n=surf(p); h=floor+vol*lay*np.clip(u/.02,0,1); push=np.clip(h-s,0,None); p=p+n*push[:,None]; hi=vol*(1.0+1.2*lay)+.35*vol*rel[:,0]+.004; pull=np.clip(s-hi,0,None)*.5*(s<.06); p=p-n*pull[:,None]
    # cut to length, resample
    for _ in range(3): Q=np.concatenate([P[:,:1],P,P[:,-1:]],1); P[:,1:]=((Q[:,:-2]+2*Q[:,1:-1]+Q[:,2:])/4)[:,1:]   # no kinks
    S=np.arange(K)*ds; o=np.zeros((N,M,3)); on=np.zeros((N,M,3))
    for i in range(N):
        t_=np.linspace(0,1,M)**.9*min(L[i],S[-1]); 
        for c in range(3): o[i,:,c]=np.interp(t_,S,P[i,:,c]); on[i,:,c]=np.interp(t_,S,NN[i,:,c])
    return o,nrm(on)
def cards(P,N,w,rng,taper=(.75,1,.42),camber=.22,var=4,shade=(.62,1.05),twist=.25,col0=0):
    """locks -> strips two quads wide; uv: column of the strand sheet, v along; colour: r shade, g lock number, b along"""
    vm=.98
    if CH['on']: ll=np.linalg.norm(np.diff(P,axis=1),axis=2).sum(1); lk=np.clip((ll-.035)/.055,0,1); w=np.asarray(w)*(1.02+.73*lk); camber=np.interp(np.median(ll),[.035,.09],[.13,.33]); twist*=.35; taper=(taper[0],1,.10); vm=.66
    n,M=P.shape[:2]; T=nrm(np.gradient(P,axis=1)); a=rng.normal(0,twist,n)[:,None,None]; Nn=nrm(N-(N*T).sum(2,keepdims=True)*T); X=nrm(np.cross(T,Nn)); X=X*np.cos(a)+Nn*np.sin(a); Nn=np.cross(X,T); t=np.linspace(0,1,M); wd=np.interp(t,[0,.45,.80,1],[taper[0],1,.72 if CH['on'] else taper[1]+(taper[2]-taper[1])*.636,taper[2]])[None,:,None]*np.broadcast_to(w,(n,))[:,None,None]/2
    V=np.stack([P-X*wd,P+Nn*wd*camber*2,P+X*wd],2); off=nrm(Nn[:,:,None]+np.stack([-X*.55,0*X,X*.55],2)); c=rng.randint(0,var,n)+col0; fl=rng.rand(n)<.5
    U=np.broadcast_to(np.array([.04,.5,.96]),(n,3)).copy(); U[fl]=U[fl][:,::-1]; uv=np.stack([np.broadcast_to(((c[:,None]+U)/8)[:,None],(n,M,3)),np.broadcast_to(t[None,:,None]*vm+.01,(n,M,3))],-1)
    g=rng.uniform(.86,1.10,n)[:,None,None]*np.interp(t,[0,.5,1],[shade[0],(shade[0]+shade[1])/2+.06,shade[1]])[None,:,None]; C=np.broadcast_to(g,(n,M,3)).copy()
    I=np.arange(n*M*3).reshape(n,M,3); q=np.stack([I[:,:-1,:-1],I[:,:-1,1:],I[:,1:,1:],I[:,1:,:-1]],-1).reshape(-1,4); return dict(v=V.reshape(-1,3),n=off.reshape(-1,3),uv=uv.reshape(-1,2),c=C.reshape(-1),a=np.ones(n*M*3),q=q,root=np.repeat(P[:,0],M*3,0))
def cap(mask,edge,lift=.0011,shade=.62):
    """the scalp itself in hair: a skin just above the head that fades at the hairline. edge = metres inside the hairline"""
    f=(mask[T0].any(1))&OUT[T0].all(1); T=T0[f]; u,i=np.unique(T,return_inverse=True); v=HV[u]+HN[u]*lift; a=np.clip(edge[u]/.015,0,1)**.8; th=np.arctan2(v[:,0],v[:,2]); uv=np.c_[(4+ (th/6.283+.5)*7.0%1.0*1.0)/8*0+ (4.05+.9*np.abs(((th/6.283+.5)*5)%2-1))/8,.12+.5*np.clip((1.81-v[:,1])/.2,0,1)]; T=i.reshape(-1,3); q=np.c_[T,T[:,2]]; return dict(v=v,n=HN[u],uv=uv,c=np.full(len(u),shade),a=a,q=q,root=v.copy())
def merge(*ps):
    ps=[p for p in ps if p is not None and len(p['v'])]; o=0; out={k:[] for k in('v','n','uv','c','a','q','root')}
    for p in ps:
        for k in out: out[k].append(p[k]+o if k=='q' else p[k])
        o+=len(p['v'])
    return {k:np.concatenate(v) for k,v in out.items()}
CR=np.array([0,1.798,-.035])   # crown whorl
def f_crown(p,n): d=p-CR; d[:,1]*=.35; return nrm(d)
def f_back(p,n): return nrm(np.c_[p[:,0]*2.5,np.full(len(p),-.25),np.full(len(p),-1.)])
def f_part(x0=.018):
    def f(p,n): s=np.tanh((p[:,0]-x0)/.006); fr=np.clip((p[:,2]+.01)/.08,0,1); return nrm(np.c_[s*(.9+.3*fr),np.full(len(p),-.7),-.45*fr-.12])
    return f
def f_fwd(p,n): return nrm(np.c_[p[:,0]*3+.18,np.full(len(p),-.35),np.where(p[:,2]>-.03,.75,-.2)])
def mixf(a,b,k): return lambda p,n: nrm(a(p,n)*(1-k)+b(p,n)*k)
def roots(l,nat=NAT,band=None,mult=None):
    pad=lambda q:np.array(list(q)+[q[-1]]*(7-len(q)),float); l=None if l is None else pad(l); nat=pad(nat)
    y=HV[:,1]; hl=np.maximum(line(HV,np.maximum(l,nat) if l is not None else nat),0); e=y-hl
    if band is not None: e=np.minimum(e,band-y)
    e=np.where((HV[:,1]>1.60),e,-1); m=e>0
    if band is None or band>1.75:
        x,y_,z=np.abs(HV[:,0]),HV[:,1],HV[:,2]; m|=(x>.058)&(z>.009)&(z<.027)&(y_>1.690)&(y_<1.735)&OUT      # a short sideburn before the ear
        d=cKDTree(HV[~m&OUT]).query(HV)[0]; e=np.where(m,np.minimum(np.where(e>0,np.maximum(e,d),d),.05),-1)
    return m,e
def lens(root,l,lo,hi,rng): # length needed to reach the style's lower line
    y1=line(root,l); return np.clip((root[:,1]-y1)*1.12+.02,lo,hi)*rng.uniform(.88,1.12,len(root))
def order(root):  # upper locks lie on top
    return np.clip((root[:,1]-1.62)/.18,0,1)
@fine
def wisps(m,e,flow,r,n=120):
    """short fine hairs along the hairline, so it thins out instead of ending in a cut"""
    d=cKDTree(HV[m]).query(HV)[0]; b=((m&(e<.0130))|((~m)&(d<.0085)))&OUT&(HV[:,1]>1.665)&(HV[:,2]>-.03)
    if not b[T0].all(1).any(): return None
    R=scatter(b,n,r)
    P,N=grow(R,flow,r.uniform(.016,.034,len(R)),r,grav=.12,lift=.10,vol=.0024,wave=.30,layer=r.uniform(.2,1,len(R)),clump=.28,floor=.0008,M=4); return cards(P,N,r.uniform(.0022,.0046,len(R)),r,taper=(.35,1,.15),shade=(.70,1.0),camber=.05,twist=.15)
@big
def hair(style,seed=1):
    CH['n']=1.0 if style in(0,4) else .66
    r=np.random.RandomState(seed*31+7); S=None; Lk=lambda l:list(l)+[l[-1]]
    if style=='hero':
        l=[8.4,7.7,3.6,-.1,-5.5,-8.6]; m,e=roots(l); R=scatter(m,430,r); L=np.interp(R[:,1],[1.62,1.70,1.80],[.055,.075,.115])*r.uniform(.85,1.15,len(R)); P,N=grow(R,mixf(f_back,f_part(.02),.30),L,r,grav=.46,lift=.46,vol=.015,wave=.34,layer=.25+.75*order(R)*r.uniform(.6,1,len(R)),clump=.20); a=merge(cards(P,N,r.uniform(.0105,.0185,len(R)),r,taper=(.55,1,.34)),wisps(m,e,mixf(f_back,f_part(.02),.30),r))
        # loose strands at the forehead and over the ears
        fr=HV[:,1]>1.5; R2=R[(R[:,2]>.055)]; R2=R2[r.permutation(len(R2))[:5]]; P2,N2=grow(R2,lambda p,n:nrm(np.c_[np.sign(p[:,0]+.004)*.95,np.full(len(p),-.9),np.full(len(p),.25)]),r.uniform(.055,.085,len(R2)),r,grav=.8,lift=.9,vol=.013,wave=.3,clump=.2); return merge(cap(m,e),a,cards(P2,N2,r.uniform(.0035,.0070,len(R2)),r,taper=(.5,1,.2)))
    if style==0:
        m,e=roots([8,7.6,4,-1,-7,-9]); R=scatter(m,400,r); L=np.interp(R[:,1],[1.62,1.72,1.80],[.026,.038,.055])*r.uniform(.75,1.25,len(R)); sb=(np.abs(R[:,0])>.056)&(R[:,2]>.004)&(R[:,1]<1.735); R=R[~sb]; L=L[~sb]; P,N=grow(R,mixf(f_crown,f_fwd,.5),L,r,grav=.25,lift=.20,vol=.006,wave=.35,layer=order(R),clump=.34); return merge(cap(m,e),cards(P,N,r.uniform(.008,.014,len(R)),r,taper=(.5,1,.32),camber=.09,twist=.35),wisps(m,e,f_fwd,r))
    if style==1: return None
    if style in(2,5):
        band=Yk(6.8 if style==2 else 6.6); l=[3.6,3.6,2.6,-.5,-6,-8] if style==2 else [20,6.5,3.4,-1.5,-6,-8]; m,e=roots(None,NAT,band); 
        if style==5: q=(ang(HV)>1.95); m&=q; e=np.where(q,e,-1)
        R=scatter(m,250,r); L=lens(R,l,.028,.075,r) if style==2 else r.uniform(.036,.060,len(R)); P,N=grow(R,(lambda p,n:nrm(np.c_[p[:,0]*1.5,np.full(len(p),-1.),p[:,2]*.6])) if style==2 else (lambda p,n:nrm(np.c_[p[:,0]*9,np.full(len(p),.05),np.full(len(p),-.22)])),L,r,grav=.6 if style==2 else .15,lift=.35 if style==2 else 1.5,vol=.009 if style==2 else .024,wave=.1 if style==2 else .5,layer=order(R),clump=.10 if style==2 else .4); return merge(cap(m,e),cards(P,N,r.uniform(.014,.021,len(R)),r))
    if style==3:
        l=[3.4,3.2,2.2,.9,.4,0]; m,e=roots(None); R=scatter(m&(HV[:,1]>1.70),330,r); L=lens(R,l,.030,.135,r); P,N=grow(R,f_crown,L,r,grav=.55,lift=.35,vol=.017,wave=.05,layer=.2+.8*order(R),clump=.06); return merge(cap(m,e),cards(P,N,r.uniform(.017,.026,len(R)),r,taper=(.7,1,.8)))
    if style==4:
        l=[11.2,9.8,7.4,-1,-7,-9]; m,e=roots(l,[7.6,7.4,4.2,.8,-5.5,-8.6,-9]); R=scatter(m,280,r); L=np.interp(R[:,1],[1.62,1.80],[.022,.040])*r.uniform(.8,1.2,len(R)); P,N=grow(R,f_back,L,r,grav=.2,lift=.25,vol=.005,wave=.15,layer=order(R),clump=.15); return merge(cap(m,e,shade=.75),cards(P,N,r.uniform(.008,.013,len(R)),r,taper=(.5,1,.34)),wisps(m,e,f_back,r))
    if style in(6,10):
        l=[9,7,.5,-15,-17,-18] if style==6 else [8.8,6.6,1.4,-11,-13,-14]; m,e=roots(None); R=scatter(m,300,r); L=np.interp(ang(R),[0,2,3,5],[.20,.21,.17,.16])*np.interp(R[:,1],[1.62,1.80],[.62,1.12])*r.uniform(.9,1.08,len(R))*(1 if style==6 else .80); P,N=grow(R,f_part(0),L,r,grav=.85,lift=.22,vol=.012,wave=.10 if style==6 else .06,layer=.15+.85*order(R),clump=.08); a=cards(P,N,r.uniform(.015,.023,len(R)),r); 
        if style==10: a=merge(a,braid(1,r),braid(-1,r))
        return merge(cap(m,e),a)
    if style==7:
        m,e=roots(None); R=scatter(m,360,r); L=np.interp(R[:,1],[1.62,1.80],[.075,.115])*r.uniform(.75,1.25,len(R)); P,N=grow(R,mixf(f_crown,f_fwd,.35),L,r,grav=.42,lift=1.2,vol=.038,wave=.75,layer=r.uniform(.3,1,len(R)),clump=.45); return merge(cap(m,e),cards(P,N,r.uniform(.016,.028,len(R)),r,twist=.5))
    if style==8:
        l=[5.6,9.2,5.8,.6,-5.5,-8.6]; m,e=roots(l,[5.6,7.4,4.2,.8,-5.5,-8.6,-9]); R=scatter(m,330,r); L=np.interp(R[:,1],[1.62,1.74,1.80],[.045,.075,.095])*r.uniform(.9,1.1,len(R)); P,N=grow(R,f_back,L,r,grav=.35,lift=.25,vol=.008,wave=.04,layer=.2+.8*order(R),clump=.05); return merge(cap(m,e),cards(P,N,r.uniform(.011,.018,len(R)),r,taper=(.5,1,.38)),wisps(m,e,f_back,r))
    if style==9:
        kn=np.array([0,1.806,-.050]); m,e=roots([8.6,8,5,1,-4,-7]); R=scatter(m,300,r); dst=np.linalg.norm(R-kn,axis=1); 
        def up(p,n): d=kn-p; return nrm(d)
        L=dst*1.10*r.uniform(.96,1.02,len(R)); P,N=grow(R,up,L,r,grav=0,lift=.12,vol=.005,wave=.03,layer=order(R),clump=.03); a=cards(P,N,r.uniform(.013,.019,len(R)),r,taper=(1,.9,.55)); b=[]
        for i in range(34): # the knot: locks wound round a ball
            th=r.rand()*6.28; ti=r.uniform(-.7,.7); s=np.linspace(0,1,7)*r.uniform(2.2,3.6)+th; rr=.024*np.sqrt(1-min(ti*ti,.9))+r.uniform(-.002,.003); p=np.c_[np.cos(s)*rr,ti*.024+np.sin(s*1.5+i)*.004+.020+0*s,np.sin(s)*rr]; b.append(p+kn)
        b=np.array(b); nn=nrm(b-(kn+[0,.020,0])); f=[]
        for i in range(12): s=np.linspace(0,1,7); th=r.rand()*6.28; f.append(kn+[0,.036,0]+np.c_[np.cos(th)*s*.045,.022*np.sin(s*2.6)-.018*s*s,np.sin(th)*s*.045-.012*s])
        f=np.array(f); return merge(cap(m,e),wisps(m,e,up,r),a,cards(b,nn,.018,r,taper=(1,1,1)),cards(f,nrm(f-kn),.013,r))
def braid(s,r):
    """a three-strand plait from the temple, over the collar bone"""
    pts=np.array([(.074*s,1.700,.030),(.083*s,1.655,.030),(.088*s,1.600,.036),(.092*s,1.545,.060),(.090*s,1.490,.088),(.084*s,1.435,.108),(.080*s,1.385,.118)]); t=np.linspace(0,1,64); u=np.linspace(0,1,len(pts)); c=np.stack([np.interp(t,u,pts[:,i]) for i in range(3)],1)
    for _ in range(30): c[1:-1]=(c[:-2]+2*c[1:-1]+c[2:])/4
    T=nrm(np.gradient(c,axis=0)); X=nrm(np.cross(T,[0,0,1.])); Y=np.cross(X,T); out=[]
    for k in range(3):
        a=t*2*np.pi*5.5+k*2.094; w=np.interp(t,[0,.85,1],[.0125,.0095,.004]); p=c+X*(np.sin(a)*w)[:,None]+Y*(np.sin(2*a)*w*.55)[:,None]; idx=np.linspace(0,63,29).astype(int); p=p[idx]; tt=nrm(np.gradient(p,axis=0)); xx=nrm(np.cross(tt,Y[idx])); yy=np.cross(xx,tt); m=6; an=np.arange(m+1)/m*6.283; rr=np.interp(np.linspace(0,1,29),[0,.85,1],[.0088,.0070,.0030]); v=p[:,None]+(xx[:,None]*np.cos(an)[None,:,None]*1.15+yy[:,None]*np.sin(an)[None,:,None]*.8)*rr[:,None,None]; n=nrm(v-p[:,None]); I=np.arange(29*(m+1)).reshape(29,m+1); q=np.stack([I[:-1,:-1],I[:-1,1:],I[1:,1:],I[1:,:-1]],-1).reshape(-1,4)[:,::-1]
        uv=np.stack(np.broadcast_arrays((4.1+.8*an/6.283)[None]/8,.1+.5*((np.linspace(0,4,29)[:,None])%1.0)),-1); out.append(dict(v=v.reshape(-1,3),n=n.reshape(-1,3),uv=uv.reshape(-1,2),c=np.full(v.shape[0]*v.shape[1],.9),a=np.ones(v.shape[0]*v.shape[1]),q=q,root=np.tile(pts[0],(v.shape[0]*v.shape[1],1))))
    e=pts[-1]; f=[]
    for i in range(7): s_=np.linspace(0,1,7); f.append(e+np.c_[r.uniform(-.010,.010)*s_,-.050*s_,r.uniform(-.006,.008)*s_])
    f=np.array(f); out.append(cards(f,np.tile([0,0,1.],f.shape[:2]+(1,)),.012,r)); return merge(*out)
def mouthout(p): # 0 on the lips
    return np.maximum((np.abs(p[:,0])/.0305)**2+((p[:,1]-1.6165)/.0105)**2,0)>1
@fine
def fringe(m,e,fl,r,n=380):
    """fine short hairs along the edge of a beard, some just outside it, so it thins out into the skin"""
    d=cKDTree(HV[m]).query(HV)[0]; y,z=HV[:,1],HV[:,2]; b=((m&(e<.0125))|((~m)&(d<.0090)))&OUT&(z>.004)&(y>1.575)&(y<1.712)&mouthout(HV)&(np.abs(HV[:,0])<.084); b&=~((y<1.655)&(np.abs(HV[:,0])<.020)); R=scatter(b,n,r)
    if len(R)<4: return None
    P,N=grow(R,fl,r.uniform(.009,.017,len(R)),r,grav=.25,lift=.12,vol=.0022,wave=.45,layer=r.uniform(.2,1,len(R)),clump=.34,floor=.0009,M=4); return cards(P,N,r.uniform(.0018,.0032,len(R)),r,taper=(.35,1,.12),shade=(.66,.98),camber=.05,twist=.2)
@big
def beard(style,seed=1):
    CH['n']=.62
    r=np.random.RandomState(seed*17+3); x,y,z=HV.T; A=ang(HV); full=[[-10.3,-6.8,-5.0,-.5],[-16,-15,-12,-7]]
    B={'hero':(full,None,.90,.9,0,1.2,3.4,.5),4:(full,None,1.3,.75,0,1.4,3.6,.6),5:([full[0],[-25,-22,-14,-7]],None,1.7,.5,0,1.7,3.8,1.),6:([[-10.3,-6.8,-5,-1],[-17,-22,-12,-6]],None,1.2,1.05,1.5,1.3,3,.8),7:([[None,-7.5,-4.4,-.3],[None,-10.6,-11.6,-7.5]],None,1.7,.75,0,1.2,3.8,.8),8:([[-10.2,-9.6,None,None],[-17,-14,None,None]],None,.9,.35,0,.9,3,.9),9:([[-11.4,-10.8,-8,-1],[-15.5,-15,-13,-7]],None,1.4,.75,0,0,0,0),2:(None,None,0,0,0,1.5,3.7,.5),3:(None,None,0,0,0,2.5,4.4,2.4)}
    if style in(0,1): return None
    bd,_,vol,taper,fork,mous,mlen,mdrop=B[style]; parts=[]
    face=(z>.004)&(y>1.556)&(y<1.70)&(np.abs(x)<.082)
    if bd is not None:
        up=[(-30 if u is None else u) for u in bd[0]]; top=np.interp(A,[0,1,2,3],Yk(up)+[ -.004,.004,.004,.0]); jaw=np.interp(np.abs(x),[0,.03,.055,.068,.080],[1.5655,1.5675,1.574,1.583,1.612]); m=face&(y<top)&(y>jaw-.006)&mouthout(HV); 
        soul=(np.abs(x)<.010)&(y<1.603)&(y>1.58); 
        if style in('hero',4,5,6,8): m|=soul&face
        if style in('hero',4,5,6,8): m|=face&(np.abs(np.abs(x)-.0345)<.006)&(y<1.628)&(y>1.58)     # joins the moustache
        if style in('hero',4,5,6,7,9): m|=(np.abs(x)>.062)&(z>.010)&(z<.034)&(y<1.712)&(y>1.63)&(np.abs(x)<.084)   # sideburns, up to the hair
        if style==7: m&=(A>.55)
        if style==9: m&=(y<1.598)|(A>1.6)
        d_=cKDTree(HV[~m&OUT]).query(HV)[0]; d_=np.where((np.abs(x)<.032)&(y<1.601)&(y>1.560),np.maximum(d_,.022),d_); e=np.where(m,d_,-1); n_={'hero':430,4:380,5:420,6:390,7:260,8:130,9:290}[style]; R=scatter(m,n_,r); a=ang(R); low=np.interp(a,[0,1,2,3],Yk([(x_ if x_ is not None else -11) for x_ in bd[1]])); L=np.clip((R[:,1]-low)*1.02,.016,.16)*r.uniform(.85,1.1,len(R))
        if style=='hero': L=r.uniform(.022,.036,len(R))*np.interp(a,[0,1.5,3],[1.25,1.0,.62])
        tp=taper
        def fl(p,n):
            cx=np.clip(p[:,0]/.05,-1,1); out=-(1-tp)*1.2*cx*np.clip((1.60-p[:,1])/.05,0,1)
            if fork: out=out+np.sign(p[:,0])*.55*np.clip((1.585-p[:,1])/.03,0,1)*fork
            return nrm(np.c_[out+.12*np.sign(p[:,0]),np.full(len(p),-1.),np.full(len(p),.22)-np.clip((1.56-p[:,1])/.05,0,1)*.35])
        P,N=grow(R,fl,L,r,grav=.35,lift=.60 if style!='hero' else .45,vol=.0065*vol if style!='hero' else .0056,wave=.32,layer=r.uniform(.2,1,len(R)),clump=.20,floor=.0008,M=7 if style in(5,6) else 5); 
        if style in(5,6,8): # below the chin the hair hangs together instead of following the throat
            pass
        np.save('beardzone.npy',HV[m]) if style=='hero' else None; parts+=[cap(m,(e-.0035)*1.15,.0009,.55),cards(P,N,r.uniform(.0072,.0120,len(R)) if style!='hero' else r.uniform(.0048,.0084,len(R)),r,taper=(.62,1,.22),shade=(.60,1.05),camber=.22 if style!='hero' else .08,twist=.35)]
        parts+=[fringe(m,e,fl,r)]
    if mous>0:
        t=np.linspace(-1,1,92 if mous<2 else 110); R=[]
        for k in range(2 if mous<2 else 3):
            for u in t+r.uniform(-.02,.02,len(t)): R.append((u*(.024+.002*k),1.6305+.0035*k-.0045*np.abs(u)**1.5,.125))
        R=np.array(R); s,i=KD.query(R*[1,1,1]); 
        for _ in range(6): s_,n_=surf(R); R=R-n_*s_[:,None]
        L=(.010+.0060*mous*np.clip(np.abs(R[:,0])/.024,.35,1)+.0085*mdrop*np.clip(np.abs(R[:,0])/.024-.3,0,1)+.0022*mlen*np.clip(np.abs(R[:,0])/.024,0,1))*r.uniform(.85,1.12,len(R)); sx=np.sign(R[:,0]+r.normal(0,.0006,len(R)))
        def fm(p,n): return nrm(np.c_[sx*(.95-.25*min(mdrop,2)),np.full(len(p),-.62-.30*mdrop),np.full(len(p),.10)])
        P,N=grow(R,fm,L,r,grav=.18+.12*mdrop,lift=.8,vol=.0036*mous,wave=.22,layer=r.uniform(.2,1,len(R)),clump=.20,floor=.0008,M=5); parts.append(cards(P,N,r.uniform(.0034,.0060,len(R)),r,taper=(.7,1,.22),shade=(.62,1.0),camber=.10))
    return merge(*parts)
def brows(seed=2):
    """eyebrows, with their own movements for each slider (skin movement is added on top)"""
    r=np.random.RandomState(seed); P=[];U=[];Vv=[];Sg=[]; M=4; dv=HV-V0; kd0=cKDTree(V0[SK])
    # the arch, drawn on the plain head and carried along by the sculpt
    ux=np.linspace(0,1.02,30); base=np.c_[.0100+.0440*ux,1.7088+.0034*np.sin(ux*np.pi*.92)-.0010*ux,np.full(30,.10)]; zf=lambda p:V0[SK][np.argmin(((V0[SK][:,:2]-p[:2])**2).sum(1)-1e-4*V0[SK][:,2])]
    base=np.array([zf(b) for b in base]); d_,i_=kd0.query(base,k=6); w_=1/(d_+.003); w_/=w_.sum(1,keepdims=True); arch=np.c_[.0100+.0440*ux,1.7088+.0034*np.sin(ux*np.pi*.92)-.0010*ux]+(dv[SK][i_]*w_[...,None]).sum(1)[:,:2]
    for _ in range(4): arch[1:-1]=(arch[:-2]+2*arch[1:-1]+arch[2:])/4
    midy=lambda u:np.interp(u,ux,arch[:,1]); midx=lambda u:np.interp(u,ux,arch[:,0]); hgt=lambda u:.0043*np.interp(u,[0,.10,.35,.7,1],[.34,.74,.92,.58,.20])
    for sg_ in (1,-1):
        for i in range(118):
            u=(i+r.uniform(-.5,.5))/117*.97; vv=np.clip(r.normal(0,.55),-1,1); x=midx(u); y=midy(u)+vv*hgt(u); ln=np.interp(u,[0,.25,1],[.0070,.0105,.0080])*r.uniform(.75,1.2); dirx=np.interp(u,[0,.22,.6,1],[.30,.85,1,1])+r.normal(0,.10); diry=np.interp(u,[0,.22,.6,1],[.95,.45,.02,-.38])-.42*vv+r.normal(0,.10); t=np.linspace(0,1,M)
            P.append((np.array([x,y,.11])+np.c_[dirx*t*ln,diry*t*ln,0*t])*[sg_,1,1]); U.append(u); Vv.append(vv); Sg.append(sg_)
    P=np.array(P); sh_=P.shape; Q=P.reshape(-1,3)
    for _ in range(12): s_,n_=surf(Q); Q[:,2]-=np.clip(s_/np.maximum(n_[:,2],.35),-.02,.02)
    s_,n_=surf(Q); t=np.tile(np.linspace(0,1,M),sh_[0]); lay=np.repeat(r.uniform(.3,1,sh_[0]),M); Q=Q+n_*(.0004+.0011*lay*np.sin(t*np.pi*.75))[:,None]; P=Q.reshape(sh_); N=n_.reshape(sh_); h=cards(P,N,r.uniform(.0016,.0030,sh_[0]),r,taper=(.6,1,.18),shade=(.66,.92),camber=.05,twist=.10)
    rep=lambda a:np.repeat(np.array(a),M*3); u=rep(U); s=rep(Sg); v=h['v']; mid=midy(u); z0=np.zeros(len(v)); mk=lambda a=0,b=0,c=0:np.stack(np.broadcast_arrays(z0+a,z0+b,z0+c),-1); wi=np.clip(1-u*2.2,0,1); wo=np.clip(u*2.2-1.2,0,1); wm=1-wi-wo
    d,i_=KD.query(v,k=1); n=HN[SK[i_]]
    X={'bIn':mk(0,.0032*wi),'bMid':mk(0,.0032*wm),'bOut':mk(0,.0032*wo),'aB':mk(0,.0030*(s>0)),'bW':mk(0,(v[:,1]-mid)*(1-.6*u))+n*.0008,'bW2':mk(0,(v[:,1]-mid)*.6*u)+n*.0004,'bLen':mk(s*.0080*np.clip(u,0,2)**1.5),'bGap':mk(s*.0085*(1-u)**2),'bT':n*.0022}
    return h,X
def shell(line_y,off,NA=72,NV=26,front_roll=.006,folds=.0015,seed=1,flare=0,tail=0):
    """a cloth cap over head and ears: rays from the middle of the head"""
    r=np.random.RandomState(seed); from scipy.spatial import ConvexHull
    pts=HV[(HV[:,1]>1.60)&((HV[:,2]<.092)|(HV[:,1]>1.70))]; h=ConvexHull(pts); c=np.array([0,1.700,-.004]); eq=h.equations; k=-(eq[:,:3]@c+eq[:,3]); th=np.linspace(0,2*np.pi,NA+1); 
    ly=np.interp(np.abs((th+np.pi)%(2*np.pi)-np.pi)/np.radians(30),np.arange(7),Yk(line_y)); V=np.zeros((NV,NA+1,3)); 
    for j in range(NV):
        t=j/(NV-1); yy=1.8035+(ly-1.8035)*t**1.0; el=np.where(yy>c[1]-.02,0,0); 
        # direction whose hull point lands at height yy: walk along elevation
        lo=np.full(NA+1,-1.45); hi=np.full(NA+1,1.5707)
        for _ in range(26):
            m=(lo+hi)/2; d=np.stack([np.cos(m)*np.sin(th),np.sin(m),np.cos(m)*np.cos(th)],1); den=d@eq[:,:3].T; R=np.where(den>1e-6,k/np.maximum(den,1e-6),9).min(1); up=c[1]+R*np.sin(m)>yy; hi=np.where(up,m,hi); lo=np.where(up,lo,m)
        p=c+d*R[:,None]; rad=nrm(p-c); fo=folds*(np.sin(th*7+3*t+r.rand()*0+seed)+.6*np.sin(th*13+5*t))*t; p=p+rad*(off+fo)[:,None]; below=np.clip(1.64-yy,0,1); p[:,1]=np.where(yy<1.64,yy,p[:,1]); p=p+np.c_[np.sin(th),0*th,np.cos(th)]*(flare*below)[:,None]; V[j]=p
    V=np.concatenate([np.broadcast_to(V[0].mean(0)+[0,.0012,0],V[:1].shape),V])   # close the crown
    # rolled edge
    e=V[-1]; rd=nrm((e-c)*[1,.2,1]); up=np.array([0,1.,0]); roll=np.stack([e+rd*.0030-up*.0015,e+rd*.0045+up*.004,e+rd*.0015+up*front_roll,e-rd*.003+up*.006]); V=np.concatenate([V,roll]); nv=len(V); I=np.arange(nv*(NA+1)).reshape(nv,NA+1); q=np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,4); v=V.reshape(-1,3); a=v[q[:,0]]; n=np.cross(v[q[:,2]]-a,v[q[:,3]]-v[q[:,1]]); 
    if ((v[q].mean(1)-c)*n).sum()<0: q=q[:,::-1]
    return v,q,V
def clothhead(kind):
    if kind==11: v,q,V=shell([6.6,6.2,2.6,-7.5,-9.2,-9.4,-9.4],.0035,seed=2); ties=[(.064,1.622,.030)]
    else: v,q,V=shell([7.0,6.0,1.6,-8.5,-14,-17.5,-18.5],.0050,folds=.0032,seed=5,flare=.10)
    n=np.zeros_like(v); f=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]]); 
    for k in range(4): np.add.at(n,q[:,k],f)
    nu=V.shape[1]; n=nrm(n).reshape(-1,nu,3); n[:,0]=n[:,-1]=nrm(n[:,0]+n[:,-1]); n=n.reshape(-1,3); lap=np.zeros(len(v)); 
    t=np.repeat(np.linspace(0,1,len(V)),nu); h=dict(v=v,n=n,uv=np.c_[np.arctan2(v[:,0],v[:,2])*.10,v[:,1]],c=.86+.18*np.sin(t*3),a=np.ones(len(v)),q=q,root=v.copy())
    from geo import tube,nrm as _n
    P=[]
    if kind==11:   # cord under the chin
        for s in (1,-1): P.append(np.array([(.080*s,1.655,.008),(.066*s,1.608,.034),(.050*s,1.583,.048),(.026*s,1.5645,.058),(.004*s,1.5590,.060),(.010*s,1.545,.066),(.016*s,1.520,.070)]))
        rad=.0017
    else:          # scarf ends knotted at the throat
        for s in (1,-1): P.append(np.array([(.079*s,1.655,.010),(.064*s,1.604,.044),(.040*s,1.575,.066),(.014*s,1.560,.076),(.004*s,1.556,.080),(.020*s,1.530,.086),(.030*s,1.490,.096)]))
        rad=.0068
    out=[h]
    for p in P:
        u=np.linspace(0,1,7); t=np.linspace(0,1,26); c=np.stack([np.interp(t,u,p[:,i]) for i in range(3)],1)
        for _ in range(3): c[1:-1]=(c[:-2]+2*c[1:-1]+c[2:])/4
        d,nn=surf(c); c=c+nn*np.clip(rad+.0015-d,0,.03)[:,None]; tb=tube(c,rad,8,caps=False); w=tb['v']; ctr=c[np.clip(np.arange(len(w))//9,0,25)]; out.append(dict(v=w,n=nrm(w-ctr),uv=tb['g'],c=np.full(len(w),.9),a=np.ones(len(w)),q=tb['q'],root=w.copy()))
    return merge(*out)
def follow(h,DS):
    """how hair moves with each face slider: like the skin nearest to it"""
    d,i=KD.query(h['v'],k=4); w=1/(d+.004); w/=w.sum(1,keepdims=True); i=SK[i]; out={}
    for k,D in DS.items():
        m=(D[i]*w[...,None]).sum(1)
        if np.abs(m).max()>2.5e-4: out[k]=m
    return out
if __name__=='__main__':
    import sys,time; t0=time.time(); HS=['hero',0,2,3,4,5,6,7,8,9,10]; BS=['hero',2,3,4,5,6,7,8,9]; T={}
    from concurrent.futures import ProcessPoolExecutor
    for k in HS: h=hair(k); np.savez(f'hair_h{k}.npz',**h); T[f'h{k}']=2*len(h['q'])
    h,X=brows(); np.savez('hair_brow.npz',**h,**{'x_'+k:v for k,v in X.items()}); T['brow']=2*len(h['q'])
    for k in (11,12): h=clothhead(k); np.savez(f'cloth_h{k}.npz',**h); T[f'h{k}']=2*len(h['q'])
    for k in BS: h=beard(k); np.savez(f'hair_b{k}.npz',**h); T[f'b{k}']=2*len(h['q'])
    print(T,round(time.time()-t0,1),'s')
