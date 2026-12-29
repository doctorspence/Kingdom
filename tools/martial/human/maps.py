"""Carries the scan's skin to the new head: colour, relief (mm), stubble -> maps_<W>.npz (linear work arrays in atlas space)"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np,cv2
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt
from reg import closest,NE
from quick import vn
H='../human_dec29/'; W=int(sys.argv[1]); HH=W*3//4
A=np.load(H+f'atlas_{W}.npz'); tid,bc,T=A['tid'],A['bc'],A['T']; Z=np.load(H+'lpsreg.npz'); X,LV,LT,LUV=Z['X'],Z['LV'],Z['LT'],Z['LUV']; L=np.load(H+'luv.npz'); u,bad=L['u'],L['bad']
# finer: every triangle cut in 16, each corner laid on the scan by itself
n=4; g=[(i,j) for i in range(n+1) for j in range(n+1-i)]; gi={p:k for k,p in enumerate(g)}; B=np.array([[1-(i+j)/n,i/n,j/n] for i,j in g]); P=np.einsum('gk,tkc->tgc',B,X[T]); U0=np.einsum('gk,tkc->tgc',B,u[T]); uniq,inv=np.unique(np.round(P.reshape(-1,3),7),axis=0,return_inverse=True)
KL=cKDTree(LV[LT].mean(1)); UU=np.zeros((len(uniq),2))
for a in range(0,len(uniq),40000): f,b,d=closest(uniq[a:a+40000],LV,LT,KL,8); UU[a:a+40000]=(LUV[LT[f]]*b[...,None]).sum(1)
Uf=UU[inv.ravel()].reshape(len(T),len(g),2); rel=bad[T].any(1); wbad=np.einsum('gk,tk->tg',B,bad[T].astype(float)); Uf=np.where(rel[:,None,None],U0,Uf)
jump=np.ptp(Uf,1).max(1)>.05; print('triangles',len(T),'relaxed',rel.sum(),'over the seam',jump.sum())
yy,xx=np.where(tid>=0); t=tid[yy,xx]; w1,w2=bc[yy,xx].T; fi=np.clip(w1,0,1)*n; fj=np.clip(w2,0,1)*n; i=np.minimum(fi.astype(int),n-1); j=np.minimum(fj.astype(int),n-1); over=i+j>n-1; j=np.where(over,n-1-i,j); a,b=fi-i,fj-j; up=(a+b>1)&(i+j<n-1); G=np.zeros((n+1,n+1),int)
for (p,q),k in gi.items(): G[p,q]=k
k0=np.where(up,G[np.minimum(i+1,n),np.minimum(j+1,n)],G[i,j]); k1=np.where(up,G[i,np.minimum(j+1,n)],G[np.minimum(i+1,n),j]); k2=np.where(up,G[np.minimum(i+1,n),j],G[i,np.minimum(j+1,n)]); c1=np.where(up,1-a,a); c2=np.where(up,1-b,b); c0=1-c1-c2
uv=Uf[t,k0]*c0[:,None]+Uf[t,k1]*c1[:,None]+Uf[t,k2]*c2[:,None]
sj=np.where(jump[t])[0]
if len(sj):
    Xp=(X[T[t[sj]]]*np.stack([1-w1[sj]-w2[sj],w1[sj],w2[sj]],1)[...,None]).sum(1)
    for a_ in range(0,len(sj),60000): f,b_,_=closest(Xp[a_:a_+60000],LV,LT,KL,6); uv[sj[a_:a_+60000]]=(LUV[LT[f]]*b_[...,None]).sum(1)
mu=np.zeros((HH,W,2),np.float32); mu[yy,xx]=uv; M=tid>=0; ii=distance_transform_edt(~M,return_distances=False,return_indices=True); mu=mu[ii[0],ii[1]]
mx,my=mu[...,0]*4096-.5,mu[...,1]*4096-.5
# millimetres per scan pixel (the scan man is the size of ours: head heights matched)
s=float(Z['s']); e=lambda a,b:np.linalg.norm(a-b,axis=1); A3=np.linalg.norm(np.cross(LV[LT[:,1]]-LV[LT[:,0]],LV[LT[:,2]]-LV[LT[:,0]]),axis=1); q=LUV[LT]*4096; A2=np.abs((q[:,1,0]-q[:,0,0])*(q[:,2,1]-q[:,0,1])-(q[:,1,1]-q[:,0,1])*(q[:,2,0]-q[:,0,0])); mm=np.sqrt(A3/np.maximum(A2,1e-9))/s*10; vm=np.zeros(len(LUV)); vc=np.zeros(len(LUV)); [np.add.at(vm,LT[:,c],mm) or np.add.at(vc,LT[:,c],1) for c in range(3)]; vm/=np.maximum(vc,1); ku=cKDTree(LUV); gx,gy=np.meshgrid((np.arange(256)+.5)/256,(np.arange(256)+.5)/256); mg=vm[ku.query(np.c_[gx.ravel(),gy.ravel()],k=6)[1]].mean(1).reshape(256,256).astype(np.float32); print('mm per scan pixel: face',mg[90:130,110:146].mean())
R=lambda a,i=cv2.INTER_LANCZOS4:cv2.remap(a,mx,my,i,borderMode=cv2.BORDER_REPLICATE)
def down(a):   # where the new layout is coarser than the scan
    return a
skin=np.load(H+'lps/skin2.npy').astype(np.float32)/65535; h=np.load(H+'lps/skin_h2.npy')*cv2.resize(mg,(4096,4096),interpolation=cv2.INTER_CUBIC); hb=np.load(H+'lps/h.npy')*cv2.resize(mg,(4096,4096),interpolation=cv2.INTER_CUBIC)
if W<4096: k=4096/W*.45; skin=cv2.GaussianBlur(skin,(0,0),k); h=cv2.GaussianBlur(h,(0,0),k)
out=dict(col=np.clip(R(skin),0,1).astype(np.float16),h=R(h).astype(np.float32),hhair=R(hb).astype(np.float32),stub=R(np.load(H+'lps/stub.npy').astype(np.float32)/255,cv2.INTER_LINEAR).astype(np.float16),lips=R(np.load(H+'lps/lips.npy').astype(np.float32)/255,cv2.INTER_LINEAR).astype(np.float16),uv=mu)
np.savez(H+f'maps_{W}.npz',**out)
from PIL import Image
Image.fromarray((np.clip(cv2.resize(out['col'].astype(np.float32),(1600,1200),interpolation=cv2.INTER_AREA),0,1)*255).astype(np.uint8)).save(H+'shots/atlas_col.png')
