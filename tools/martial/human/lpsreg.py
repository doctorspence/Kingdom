"""Lays the scan model's mesh (ICT topology) on the pore-detail scan: first by its own shape modes, then point by point.
-> lpsreg.npz: L (every ICT point on the scan's surface, in the scan's space)"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np, scipy.sparse as sp
from scipy.sparse.linalg import splu
from scipy.spatial import cKDTree
from reg import closest,N0_,D_,TE,LM,nrm,NE,Q_
from quick import vn,tri,clay
H='../human_dec29/'
m=np.load(H+'lps/mesh.npz'); LV=m['v']*[1,1,-1]; LUV=m['uv']; LT=m['t'].copy()
def uv3d(px):
    out=[]
    A,B,C=[LUV[LT[:,k]] for k in range(3)]; d=(B[:,0]-A[:,0])*(C[:,1]-A[:,1])-(B[:,1]-A[:,1])*(C[:,0]-A[:,0]); d=np.where(np.abs(d)<1e-14,1e-14,d)
    for p in np.asarray(px)/4096.:
        w1=((p[0]-A[:,0])*(C[:,1]-A[:,1])-(p[1]-A[:,1])*(C[:,0]-A[:,0]))/d; w2=((B[:,0]-A[:,0])*(p[1]-A[:,1])-(B[:,1]-A[:,1])*(p[0]-A[:,0]))/d; w0=1-w1-w2
        i=np.minimum(np.minimum(w0,w1),w2).argmax(); out.append(LV[LT[i]].T@np.array([w0[i],w1[i],w2[i]]))
    return np.array(out)
MK={36:(1640,1205),39:(1885,1212),42:(2215,1212),45:(2460,1205),37:(1715,1173),38:(1805,1173),40:(1805,1238),41:(1715,1240),43:(2290,1184),44:(2380,1184),46:(2380,1246),47:(2290,1246),
    30:(2045,1590),33:(2045,1700),31:(1950,1700),35:(2140,1700),48:(1815,1903),54:(2290,1903),51:(2045,1848),57:(2045,1982),62:(2045,1903),66:(2045,1907),27:(2045,1190),28:(2045,1320),8:(2045,2420)}
k=list(MK); LI=np.array([LM[i] for i in k]); LP=uv3d([MK[i] for i in k])
if LP[k.index(36),0]>0: LV=LV*[-1,1,1]; LP=LP*[-1,1,1]; LT=LT[:,::-1]
n=vn(LV,LT); c=LV[LT].mean(1); 
if ((n*(LV-LV.mean(0))).sum(1)).mean()<0: LT=LT[:,::-1]; n=-n
print('marks x',LP[k.index(36),0],LP[k.index(45),0],'nose z',LP[k.index(30)])
_,first=np.unique(np.round(LV,5),axis=0,return_index=True)
WL=np.array([1. if i!=8 else .4 for i in k])
# similarity from the marks
def sim(a,b):
    ca,cb=a.mean(0),b.mean(0); U,S,Vt=np.linalg.svd((b-cb).T@(a-ca)); d=np.diag([1,1,np.linalg.det(U@Vt)]); R=U@d@Vt; s=(S*np.diag(d)).sum()/((a-ca)**2).sum(); return s,R,cb-s*R@ca
s,R,t=sim(N0_[LI],LP); print('scale',s,'mark error',np.linalg.norm(N0_[LI]@R.T*s+t-LP,axis=1).mean()/s,'cm-units')
K=80; w=np.zeros(K); KL=cKDTree(LV[LT].mean(1)); nv=vn(LV,LT)
use=np.where((N0_[:NE,1]>-13))[0]
for it in range(16):
    v=N0_[:NE]+np.tensordot(w,D_[:K,:NE],1); vv=v@R.T*s+t; vm=vn(vv,TE); f,b,d=closest(vv[use],LV,LT,KL,10); q=(LV[LT[f]]*b[...,None]).sum(1); nq=nrm((nv[LT[f]]*b[...,None]).sum(1)); ok=(d<(.06 if it<5 else .025))&((nq*vm[use]).sum(1)>.6); i=use[ok]; nk=nq[ok]; y=((q[ok]-vv[i])*nk).sum(1)
    Dw=np.einsum('kmc,dc->mkd',D_[:K][:,i],R)*s; vr=vv[i]-t; J=np.concatenate([Dw,vr[:,None]/s,np.stack([np.cross(e,vr) for e in np.eye(3)],1),np.repeat(np.eye(3)[None],len(i),0)],1); A1=np.einsum('mkd,md->mk',J,nk)
    vl=vv[LI]-t; Dl=np.einsum('kmc,dc->mkd',D_[:K][:,LI],R)*s; Jl=np.concatenate([Dl,vl[:,None]/s,np.stack([np.cross(e,vl) for e in np.eye(3)],1),np.repeat(np.eye(3)[None],len(LI),0)],1); g=np.sqrt(len(i)/len(LI))*.35*WL; A2=(Jl.transpose(0,2,1)*g[:,None,None]).reshape(-1,K+7); y2=((LP-vv[LI])*g[:,None]).ravel()
    lam=np.sqrt(len(i))*.0022; A3=np.zeros((K,K+7)); A3[:,:K]=np.eye(K)*lam; x=np.linalg.lstsq(np.vstack([A1,A2,A3]),np.r_[y,y2,-w*lam],rcond=None)[0]
    w+=x[:K]; s+=x[K]; a=x[K+1:K+4]; U,_,Vt=np.linalg.svd(np.eye(3)+np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]])); R=U@Vt@R; t=t+x[K+4:]
print('model fit',np.median(d[ok])/s*10,'mm; marks',np.linalg.norm(LP-vv[LI],axis=1).mean()/s*10,'mm; modes max',np.abs(w).max())
# point by point: smooth movements that lay it on the surface
ed=np.unique(np.sort(np.vstack([TE[:,[0,1]],TE[:,[1,2]],TE[:,[2,0]]]),1),axis=0); I=np.r_[ed[:,0],ed[:,1]]; J_=np.r_[ed[:,1],ed[:,0]]; A=sp.csr_matrix((np.ones(len(I)),(I,J_)),(NE,NE)); L=sp.diags(np.asarray(A.sum(1)).ravel())-A; LL=(L.T@L).tocsc()
X0=vv.copy(); X=vv.copy()
for it,lam in enumerate([40,25,12,8,5,3,2,1.5,1.2,1.,1.,1.]):
    vm=vn(X,TE); f,b,d=closest(X,LV,LT,KL,10); q=(LV[LT[f]]*b[...,None]).sum(1); nq=nrm((nv[LT[f]]*b[...,None]).sum(1)); ok=((d<.05)&((nq*vm).sum(1)>.5)).astype(float)
    wl=np.zeros(NE); wl[LI]=WL*8; tl=np.zeros((NE,3)); tl[LI]=LP; M=(sp.diags(ok+wl+1e-4)+LL*lam).tocsc(); S=splu(M); X=X+S.solve(ok[:,None]*(q-X)+wl[:,None]*(tl-X)-lam*(LL@(X-X0)))
f,b,d=closest(X,LV,LT,KL,10); print('laid on: median',np.median(d)/s*10,'mm, 95%',np.quantile(d,.95)/s*10)
np.savez(H+'lpsreg.npz',X=X,s=s,R=R,t=t,LV=LV,LT=LT,LUV=LUV,mi=LI,mp=LP)
from PIL import Image,ImageDraw
im=np.asarray(Image.open(H+'lps/col.png').convert('RGB').resize((1024,1024)))/255.; u=(LUV[LT[f]]*b[...,None]).sum(1); col=im[np.clip((u[:,1]*1024).astype(int),0,1023),np.clip((u[:,0]*1024).astype(int),0,1023)]**2.2
c=X[:9409].mean(0); I_=np.vstack([np.hstack([clay(X,TE,y,c,1300/s/100*1.0*.75*.1*10/1.0 if 0 else 330/np.ptp(X[:,1]),W=360,H=440,col=cc) for y in(0,45,90,180)]) for cc in(None,col*1.5)]); Image.fromarray(I_).save(H+'shots/lpsreg.png')
B=Image.open(H+'lps/col.png').convert('RGB').resize((2048,2048)); d_=ImageDraw.Draw(B)
for q_ in Q_[Q_.max(1)<NE]:
    p=u[q_]*2048
    if np.ptp(p,0).max()<120: d_.line([tuple(x) for x in p]+[tuple(p[0])],fill=(0,60,255))
B.crop((280,300,1780,1700)).save(H+'shots/lpsuv.png')
