"""Matches the scanned faces (ict.npz) to the base head, point for point -> reg.npz"""
import numpy as np
from head0 import *
from quick import tri,vn
LM=[1225,1888,1052,367,1719,1722,2199,1447,966,3661,4390,3927,3924,2608,3272,4088,3443,268,493,1914,2044,1401,3615,4240,4114,2734,2509,978,4527,4942,4857,1140,2075,1147,4269,3360,1507,1542,1537,1528,1518,1511,3742,3751,3756,3721,3725,3732,5708,5695,2081,0,4275,6200,6213,6346,6461,5518,5957,5841,5702,5711,5533,6216,6207,6470,5517,5966]
NE=11248
nrm=lambda x:x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-12)
def closest(p,v,t,KD,k=14):
    """nearest point of a mesh -> triangle, weights, distance"""
    i=KD.query(p,k=k)[1]; A,B,C=[v[t[i,j]] for j in range(3)]; P=p[:,None]; ab,ac,ap=B-A,C-A,P-A
    d00=(ab*ab).sum(-1);d01=(ab*ac).sum(-1);d11=(ac*ac).sum(-1);d20=(ap*ab).sum(-1);d21=(ap*ac).sum(-1); de=np.maximum(d00*d11-d01*d01,1e-20); b=(d11*d20-d01*d21)/de; c=(d00*d21-d01*d20)/de; a=1-b-c
    w=np.stack([a,b,c],-1); out=(w<0).any(-1)
    def seg(o,u,l): s=np.clip(((P-o)*u).sum(-1)/np.maximum(l,1e-20),0,1); return s
    s1=seg(A,ab,d00); s2=seg(A,ac,d11); bc=C-B; s3=seg(B,bc,(bc*bc).sum(-1)); Z=0*s1; W=np.stack([np.stack([1-s1,s1,Z],-1),np.stack([1-s2,Z,s2],-1),np.stack([Z,1-s3,s3],-1)],0)
    pos=np.stack([A,B,C],-2); dd=np.linalg.norm((W[...,None]*pos[None]).sum(-2)-P[None],axis=-1); j=dd.argmin(0); We=np.take_along_axis(W,j[None,...,None],0)[0]; w=np.where(out[...,None],We,w)
    d=np.linalg.norm((w[...,None]*pos).sum(-2)-P,axis=-1); m=d.argmin(1); r=np.arange(len(p)); return i[r,m],w[r,m],d[r,m]
Z_=np.load('ict.npz'); N0_,D_,Q_=Z_['n'],Z_['D'].astype(float),Z_['q']; TE=tri(Q_[Q_.max(1)<NE]); D_=D_[:,:26719]
def rims(v):
    out=[]; F=Q_[Q_.max(1)<=9408]; ed=np.sort(np.vstack([F[:,[0,1]],F[:,[1,2]],F[:,[2,3]],F[:,[3,0]]]),1); ed=ed[ed[:,0]!=ed[:,1]]; u,c=np.unique(ed,axis=0,return_counts=True); r=np.unique(u[c==1]); r=r[(N0_[r][:,2]>7.5)&(np.abs(N0_[r][:,0])<5)]
    return r[(N0_[r][:,1]>0)&(N0_[r][:,0]>0)],r[(N0_[r][:,1]>0)&(N0_[r][:,0]<0)],r[N0_[r][:,1]<0]
def ring(P):   # a closed eye rim at 24 even angles, corners first
    c=np.array([(P[:,0].min()+P[:,0].max())/2,(P[:,1].min()+P[:,1].max())/2]); a0=(P[:,0].max()-P[:,0].min())/2; b0=(P[:,1].max()-P[:,1].min())/2; a=np.arctan2((P[:,1]-c[1])/b0,(np.abs(P[:,0])-abs(c[0]))/a0); o=np.argsort(a); g=np.linspace(-np.pi,np.pi,24,endpoint=False); return np.stack([np.interp(g,a[o],P[o,i],period=2*np.pi) for i in range(3)],1)
def marks(v):
    """landmarks of an ICT-shaped mesh"""
    r=RIM; a=[LM[k] for k in(60,61,62,63,64)]; b=[LM[k] for k in(60,67,66,65,64)]; mid=(v[a]+v[b])/2
    return np.vstack([ring(v[r[0]]),ring(v[r[1]]),mid,v[[LM[i] for i in(30,33,8,27,31,35)]]])
RIM=rims(N0_)
fv=lambda k:np.unique(li[np.isin(fs[qv],k)]); oth=[k for k in np.unique(fs)]
IN78=np.zeros(len(V0),bool); IN78[fv([7,8])]=1; IN23=np.zeros(len(V0),bool); IN23[fv([2,3])]=1; IN23[np.setdiff1d(li,li[np.isin(fs[qv],[2,3])])]=0
SEEN=~(IN23&(np.linalg.norm(V0*[1,1,1]-0,axis=1)>0))&~(IN78&((V0[:,2]<.092)|(N0[:,2]<.15)))
def ours():
    e=[np.intersect1d(fv([k]),fv([j for j in oth if j!=k])) for k in(2,3)]; m=np.intersect1d(fv([7]),fv([j for j in oth if j!=7])); M=V0[m]; M=M[(M[:,2]>.0935)]; o=np.argsort(M[:,0]); M=M[o]; X=np.array([-.0262,-.0124,0,.0124,.0262]); mid=np.stack([X,yline(X),np.interp(X,M[:,0],M[:,2])-.0010],1)
    c=np.where((np.abs(V0[:,0])<.002)&(V0[:,2]>.03)&(V0[:,1]>1.5))[0]; tip=c[V0[c][:,2].argmax()]; print('nose tip',V0[tip],'chin',V0[c[(V0[c][:,1]<1.60)&(V0[c][:,1]>1.57)]].round(4).tolist())
    return np.vstack([ring(V0[e[0]]),ring(V0[e[1]]),mid,[V0[tip],[0,1.6425,.1085],[0,1.572,.0905],[0,1.690,.1005],[-.0140,1.6440,.1005],[.0140,1.6440,.1005]]])
def fit(P,PN,LO,wl,s,t,ear=None,K=70,near=.008,iters=14,ltight=1.):
    """the scan model turned, scaled and shaped to lie on points P (normals PN) and landmarks LO"""
    R=np.eye(3); w=np.zeros(K); ear=np.zeros(len(P),bool) if ear is None else ear; u=near/.008
    # like the model: scale, turn, shift and the first 70 ways to differ
    for it in range(14):
        v=N0_[:NE]+np.tensordot(w,D_[:K,:NE],1); vv=v@R.T*s+t; KDt=cKDTree(vv[TE].mean(1)); f,b,d=closest(P,vv,TE,KDt,8); n=vn(vv,TE); nn=nrm((n[TE[f]]*b[...,None]).sum(1)); ok=(d<(.02*u if it<5 else near))&((nn*PN).sum(1)>.6)
        full=np.vstack([v,np.zeros((26719-NE,3))]); J=[]; r=[]
        c=(v[TE[f[ok]]]*b[ok][...,None]).sum(1); Dw=np.einsum('kmjc,mj->mkc',D_[:K][:,TE[f[ok]]],b[ok]); nk=nn[ok]; W=np.where(ear[ok],.4,1.)
        def rows(c,Dw,tg,nk,W):   # unknown: w step, ds, rotation(3), shift(3)
            cR=c@R.T; A=np.concatenate([np.einsum('mkc,cd->mkd',Dw,R.T)*s,(cR[:,None]),np.stack([np.cross(e,cR*s) for e in np.eye(3)],1),np.repeat(np.eye(3)[None],len(c),0)],1); y=tg-(cR*s+t)
            if nk is not None: return np.einsum('mkd,md->mk',A,nk)*W[:,None],(y*nk).sum(1)*W
            return (A.transpose(0,2,1)*W[:,None,None]).reshape(-1,K+7),(y*W[:,None]).ravel()
        A1,y1=rows(c,Dw,P[ok],nk,W); L=marks(full); eps=[]; LD=np.stack([marks(full+np.vstack([D_[k,:NE],np.zeros((26719-NE,3))]))-L for k in range(K)],1); A2,y2=rows(L,LD,LO,None,wl)
        lam=u*ltight*3e-4*len(ok)**.5*(1 if it<6 else .5); A3=np.zeros((K,K+7)); A3[:,:K]=np.eye(K)*lam; y3=-w*lam; sol=np.linalg.lstsq(np.vstack([A1,A2,A3]),np.r_[y1,y2,y3],rcond=None)[0]
        w+=sol[:K]; s+=sol[K]; a=sol[K+1:K+4]; t=t+sol[K+4:]; Rx=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]])+np.eye(3); U,_,Vt=np.linalg.svd(Rx); R=U@Vt@R
    return s,R,t,w,d[ok].mean()
if __name__=='__main__':
    import time; t0=time.time(); LO=ours(); 
    ext=np.where((V0[:,1]>1.545)&SEEN)[0]; P,PN=V0[ext],N0[ext]; K=70
    ear=np.isin(ext,fv([4,5])); wl=np.r_[np.full(48,3.),np.full(5,5.),2.,1.5,1.5,1,2,2]; s=.01061
    s,R,t,w,dm=fit(P,PN,LO,wl,s,np.array([0,1.6163+3.32*s,.112-11.28*s]),ear)
    v=N0_+np.tensordot(w,D_[:len(w)],1); F=v@R.T*s+t; print('fit mm',dm*1000,'marks mm',np.linalg.norm(marks(F)-LO,axis=1).mean()*1000,'scale',s); np.savez('reg0.npz',F=F,s=s,R=R,t=t,w=w,LO=LO)
