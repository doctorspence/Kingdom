"""Where each ICT point lies on the scan's picture; ears and eye rims are evened out -> luv.npz (u, relaxed mask)"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np, scipy.sparse as sp
from scipy.sparse.linalg import splu
from scipy.spatial import cKDTree
from reg import closest,N0_,TE,LM,nrm,NE,Q_
from quick import vn
H='../human_dec29/'; Z=np.load(H+'lpsreg.npz'); X,LV,LT,LUV,s=Z['X'],Z['LV'],Z['LT'],Z['LUV'],float(Z['s'])
f,b,d=closest(X,LV,LT,cKDTree(LV[LT].mean(1)),14); u=(LUV[LT[f]]*b[...,None]).sum(1); nq=nrm((vn(LV,LT)[LT[f]]*b[...,None]).sum(1)); dot=(nq*vn(X,TE)).sum(1)
N=N0_[:NE]; ax=np.abs(N[:,0])
ed=np.unique(np.sort(np.vstack([TE[:,[0,1]],TE[:,[1,2]],TE[:,[2,0]]]),1),axis=0); I=np.r_[ed[:,0],ed[:,1]]; J=np.r_[ed[:,1],ed[:,0]]; A=sp.csr_matrix((np.ones(len(I)),(I,J)),(NE,NE))
# the ear: everything that stands off the side of the head, by curvature of the mesh: points whose UV neighbours are far apart or folded, near the ear canal
earc=np.array([[7.6,1.2,-.2]]); 
e=(ax>6.6)&(N[:,1]>-4.2)&(N[:,1]<5.0)&(N[:,2]>-4.5)&(N[:,2]<3.2)
print('ear box',e.sum(),'x max',ax.max(),N[ax.argmax()])
bad=e&((d>.012)|(dot<.75)); 
for _ in range(3): bad=bad|((A@bad.astype(float)>1.5)&e)
rim=np.zeros(NE,bool)   # inside edges of the lids, nostrils and mouth
bad|=(dot<.35)&(N[:,2]>4)
print('evened',bad.sum()); free=np.where(bad)[0]; fix=np.where(~bad)[0]; W=A.copy(); L=(sp.diags(np.asarray(W.sum(1)).ravel())-W).tocsr(); Lff=L[free][:,free].tocsc(); u[free]=splu(Lff+sp.eye(len(free))*1e-9).solve(-(L[free][:,fix]@u[fix]))
np.savez(H+'luv.npz',u=u,bad=bad,d=d,dot=dot)
from PIL import Image,ImageDraw
B=Image.open(H+'lps/col.png').convert('RGB').resize((2048,2048)); d_=ImageDraw.Draw(B)
for q_ in Q_[Q_.max(1)<NE]:
    p=u[q_]*2048
    if np.ptp(p,0).max()<120: d_.line([tuple(x) for x in p]+[tuple(p[0])],fill=(0,60,255))
Image.fromarray(np.hstack([np.asarray(B.crop((380,480,680,960)).resize((600,960))),np.asarray(B.crop((750,520,1300,1000)).resize((1100,960)))])).save(H+'shots/lpsuv2.png')
