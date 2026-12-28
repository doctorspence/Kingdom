"""Where each point of the scan model lies on MakeHuman's head, so that its free skins (CC0) can be read -> mhuvmap.npz"""
from reg import *; from reg2 import smoothmv; import mhload; from quick import clay; from PIL import Image
from scipy.interpolate import griddata
v,vt,q,qt,J=mhload.load(); h=(v[q][:,:,1].min(1)>5.95)&(np.abs(v[q][:,:,0]).max(1)<1.2); q,qt=q[h],qt[h]
T=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); TT=np.vstack([qt[:,[0,1,2]],qt[:,[0,2,3]]]); g=(T[:,2]!=T[:,1])&(T[:,0]!=T[:,2]); T,TT=T[g],TT[g]; V=v*.1; n=vn(V,T)
# only what can be seen from outside: not the mouth bag, the eye sockets and the lids' backs
u=np.unique(T); hull=(n[u][:,2]>.05)|(V[u][:,2]<.10); seen=np.zeros(len(V),bool); seen[u]=hull
from scipy.spatial import cKDTree
fr=u[(n[u][:,2]>.1)]; 
for _ in range(1):   # behind another front surface = inside
    k=cKDTree(V[fr][:,:2]).query(V[u][:,:2],k=6)[1]; seen[u]&=(V[fr][k][...,2].max(1)-V[u][:,2]<.006)|(V[u][:,2]<.09)
sf=u[seen[u]&(n[u][:,2]>.1)]; zat=lambda P:griddata(V[sf][:,:2],V[sf][:,2],P,method='linear')
gg=np.linspace(-np.pi,np.pi,24,endpoint=False); a=np.stack([.0317+.0128*np.cos(gg),.72885+.0066*np.sin(gg)+.0004],1); E=np.vstack([a,a*[-1,1]])
c=u[(np.abs(V[u][:,0])<.0008)&(V[u][:,2]>.10)&seen[u]]; c=c[np.argsort(V[c][:,1])]; tip=c[V[c][:,2].argmax()]; print('profile',V[c][:,1:].round(4).tolist())
M=np.stack([np.array([-.0255,-.012,0,.012,.0255]),np.array([.6613,.6618,.6612,.6618,.6613])],1); LO=np.vstack([E,M,V[tip][None,:2],[[0,.683],[0,.6175],[0,.7300],[-.0135,.6862],[.0135,.6862]]]); z=zat(LO); LO=np.c_[LO,z]; LO[48:53,2]-=.001; print(LO[48:].round(4).tolist())
if __name__=='__main__':
    P=V[u][seen[u]]; PN=n[u][seen[u]]; s=.0101; wl=np.r_[np.full(48,2.),np.full(5,4.),3.,.6,.3,.3,1.5,1.5]; ok=np.isfinite(LO).all(1); LO=np.nan_to_num(LO,nan=0.); wl=wl*ok
    s,R,t,w,dm=fit(P,PN,LO,wl,s,np.array([0,.6613+3.32*s,z[50]-11.28*s])); F=(N0_+np.tensordot(w,D_[:len(w)],1))@R.T*s+t; print('fit mm',dm*1000,'scale',s,np.linalg.norm(marks(F)-LO,axis=1)[ok].mean()*1000); F=F[:NE]
    Ti=T[seen[T].all(1)]; Tu=TT[seen[T].all(1)]; KV=cKDTree(V[Ti].mean(1)); full=lambda F:np.vstack([F,np.zeros((26719-NE,3))])
    calm=lambda F:1-np.exp(-(np.linalg.norm(F[:,None]-F[None,[LM[31],LM[35]]],axis=2).min(1)/.012)**4)
    for sig in(.014,.010,.007,.005,.004,.003):
        nn_=vn(F,TE); f,b,d=closest(F,V,Ti,KV,12); c_=(V[Ti[f]]*b[...,None]).sum(1); m=nrm((n[Ti[f]]*b[...,None]).sum(1)); o=((m*nn_).sum(1)>.5)&(d<.012)&(F[:,1]>.60); F=F+smoothmv(F,m*((c_-F)*m).sum(1,keepdims=True)*calm(F)[:,None],o*1.,sig)
        L=marks(full(F)); dd=np.linalg.norm(F[:,None]-L[None,:53],axis=2); g_=np.exp(-(dd/.006)**2); F=F+np.einsum('ij,jk->ik',g_/np.maximum(g_.sum(1,keepdims=True),.7),(LO-L)[:53]*[1,1,.3])*.8
    np.savez('mhuvmap.npz',F=F,V=V,Ti=Ti,Tu=Tu,vt=vt); f1=TE[F[TE][:,:,1].min(1)>.6]; cc=np.array([0,.72,0])
    f,b,d=closest(F,V,Ti,KV,12); uv=(vt[Tu[f]]*b[...,None]).sum(1); im=Image.open(mhload.M+'makehuman_skins02/pack/skins/jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png').convert('RGB'); I=np.asarray(im)/255.; col=I[((1-uv[:,1])*2047).astype(int).clip(0,2047),(uv[:,0]*2047).astype(int).clip(0,2047)]**2.2
    Image.fromarray(np.hstack([clay(V,T,y,cc,2100,W=380,H=480) for y in(0,35)]+[clay(F,f1,y,cc,2100,W=380,H=480) for y in(0,35)]+[clay(F,f1,y,cc,2100,W=380,H=480,col=col*1.3) for y in(0,35)])).save('r/mhfit.png')
