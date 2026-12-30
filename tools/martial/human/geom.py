"""The new head: scan topology in the default man's shape, eased onto the body's neck, with every slider of the
character creator, a mouth inside, eyes with a real cornea, the wet line and the shade under the lids. -> head2.pkl"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.'); sys.path.insert(0,'../human_dec29')
import pickle,numpy as np,scipy.sparse as sp
from scipy.sparse.linalg import splu
from scipy.sparse.csgraph import dijkstra
import scan
from scan import *; from headshape import shapes,sst; from rigdef import *; import atlas
H='../human_dec29/'
def YC(p): return 1.519-.15*(p[:,2]-.04)            # the cut between head and body: a tilted plane through the neck
hu=atlas.head_uv(); T,U=atlas.tris(); NEv=11248
ed=np.unique(np.sort(np.vstack([TE[:,[0,1]],TE[:,[1,2]],TE[:,[2,0]]]),1),axis=0); I=np.r_[ed[:,0],ed[:,1]]; J=np.r_[ed[:,1],ed[:,0]]; A=sp.csr_matrix((np.ones(len(I)),(I,J)),(NEv,NEv)); deg=np.asarray(A.sum(1)).ravel()
def smooth(d,free,n,l=.5):
    d=d.copy()
    for _ in range(n): d+=(A@d/np.maximum(deg,1)[:,None]-d)*(l*free)[:,None]
    return d
F0h=N0_[:NEv]
# ---- the shape: calmer where the statistics of the model leave ripples (cheeks, forehead, neck), untouched at eyes, nose, lips, ears
def keepout(p): 
    ax=np.abs(p[:,0]); g=lambda c,s:np.exp(-(((np.c_[ax,p[:,1:]]-c)/s)**2).sum(1))
    return np.clip(1-1.6*(g([.031,1.690,.085],[.022,.014,.03])+g([0,1.655,.10],[.020,.024,.03])+g([0,1.617,.10],[.032,.013,.03])+g([.078,1.665,0],[.014,.04,.035])),0,1)
def shape(w,big=22):
    w=np.asarray(w,float); full=face(w); lo=w.copy(); lo[big:]=0; base=face(lo); d=(full-base)[:NEv]; k=keepout(base[:NEv]); d=smooth(d,k,40); full[:NEv]=base[:NEv]+d; return full
F=shape(HERO)
def slim(p):   # the scan's jowls and chin are a little wide for a lean soldier
    ax=np.abs(p[:,0]); k=np.exp(-((ax-.052)/.022)**2-((p[:,1]-1.598)/.026)**2-((p[:,2]-.045)/.045)**2); c=np.exp(-((ax-.022)/.014)**2-((p[:,1]-1.580)/.016)**2-((p[:,2]-.085)/.03)**2); d=np.zeros_like(p); d[:,0]=-np.sign(p[:,0])*(.0024*k+.0014*c); return d
F=F+slim(F)
HVs=V0+rugged(V0,N0)*(neckfade(V0)>0)[:,None]; z0=np.load('body0.npz'); vr1=z0['vr'].astype(float)+HVs-V0; Wb=top4(z0['W'].astype(float)); Nb=normals(HVs,T0)
KB=cKDTree(HVs[T0].mean(1)); X=F[:NEv].copy()
use=X[:,1]>YC(X)-.012; idx=np.where(use)[0]
f,b,d=closest(X[idx],HVs,T0,KB,16); on=(HVs[T0[f]]*b[...,None]).sum(1); s=X[idx,1]-YC(X[idx]); k=1-sst(.008,.045,s); X[idx]+=(on-X[idx])*k[:,None]
f,b,d=closest(X[idx],HVs,T0,KB,16); W=np.zeros((NEv,Wb.shape[1])); W[idx]=(Wb[T0[f]]*b[...,None]).sum(1); off=np.zeros((NEv,3)); off[idx]=((vr1-HVs)[T0[f]]*b[...,None]).sum(1)
nb=nrm((Nb[T0[f]]*b[...,None]).sum(1)); n=vn(X,TE); s=X[idx,1]-YC(X[idx]); k=(1-sst(.004,.022,s))[:,None]; n[idx]=nrm(n[idx]*(1-k)+nb*k); X[idx]+=nb*(.0003*(1-sst(.006,.02,s)))[:,None]
W=top4(np.where(W.sum(1,keepdims=True)>0,W,1/65)); hd=W[:,IX['Head']]; print('weights: head bone alone above y',X[idx][W[idx][:,IX['Head']]<.98][:,1].max())
keep=(X[T][:,:,1]-np.stack([YC(X[T[:,j]]) for j in range(3)],1)).max(1)>0; T,U=T[keep],U[keep]; print('triangles',len(T))
# ---- lips: which side each point belongs to
bd={}; 
for t in TE:
    for a,b_ in((t[0],t[1]),(t[1],t[2]),(t[2],t[0])): bd[(min(a,b_),max(a,b_))]=bd.get((min(a,b_),max(a,b_)),0)+1
be=np.array([e for e,c in bd.items() if c==1]); m=np.unique(be); m=m[(np.abs(X[m]-[0,1.6163,.095])/[.036,.02,.04]).max(1)<1]; be=be[np.isin(be,m).all(1)]
nx={}; [nx.setdefault(a,[]).append(b_) or nx.setdefault(b_,[]).append(a) for a,b_ in be]; loop=[m[X[m][:,0].argmax()]]; prev=-1
while True:
    c=[q for q in nx[loop[-1]] if q!=prev]; prev=loop[-1]; c=c[0]
    if c==loop[0]: break
    loop.append(c)
loop=np.array(loop); a=X[loop][:,0].argmin(); h1,h2=loop[1:a],loop[a+1:]; up,lo=(h1,h2) if X[h1][:,1].mean()>X[h2][:,1].mean() else (h2,h1); print('lip loop',len(loop),'upper',len(up),'lower',len(lo),'gap mm',(X[up][:,1].mean()-X[lo][:,1].mean())*1000)
L=sp.csr_matrix((np.linalg.norm(X[I]-X[J],axis=1),(I,J)),(NEv,NEv)); dU=dijkstra(L,indices=up,min_only=True); dL=dijkstra(L,indices=lo,min_only=True); low=np.full(NEv,-1); near=np.minimum(dU,dL)<.012; low[near&(dU<dL*.8)]=0; low[near&(dL<dU*.8)]=1
# the lips meet
def lipsmeet(P,by=1.0):
    u_=P[[LM[k_] for k_ in(60,61,62,63,64)]]; l_=P[[LM[k_] for k_ in(60,67,66,65,64)]]; o=np.argsort(u_[:,0]); xs=u_[o,0]; gp=np.maximum((u_-l_)[o,1],0); gp[[0,-1]]=0; yc=(u_+l_)[o,1]/2
    from scipy.interpolate import PchipInterpolator as Pc
    x_=np.clip(P[:NEv,0],xs[0],xs[-1]); g_=np.maximum(Pc(xs,gp)(x_),0); y_=Pc(xs,yc)(x_); s_=np.where(low==1,.62,np.where(low==0,-.38,0)); r_=np.where(P[:NEv,2]>.07,1,0)
    fall=np.exp(-(np.clip(np.abs(P[:NEv,1]-y_)-g_/2-.002,0,1)/.0075)**2)*r_; q=P[:NEv].copy(); q[:,1]+=s_*(g_*1.04+.0002)*fall*by; return q
print('lip gap mm',((X[LM[62]]-X[LM[66]])*1000).round(2)); X=lipsmeet(X); print('closed',((X[LM[62]]-X[LM[66]])*1000).round(2)); F[:NEv]=np.where((np.abs(F[:NEv,1]-1.6163)<.03)[:,None]&(low>=0)[:,None],X,F[:NEv]); n1=vn(X,TE); nr_=np.where((X[:,1]>1.585)&(X[:,1]<1.645)&(X[:,2]>.05))[0]; n[nr_]=n1[nr_]
# ---- sliders, worked out where each point lies on the plain head
KV=cKDTree(V0); g=1/(KV.query(F0[:NEv],k=4)[0]+1e-4); ear=(EAR[KV.query(F0[:NEv],k=4)[1]]*g).sum(1)/g.sum(1); D=shapes(F0[:NEv],vn(F0,TE),low,ear)
base={'brow out':.8,'bridge':.7,'eye open':-.3,'brow high':-.6}; h=shape(HERO)
for i,(w,kk,*tt) in enumerate(WHO): D['who%d'%(i+1)]=(shape(ask({**base,**w},seed=kk,temp=(tt or [.95])[0]))-h)[:NEv]
fade=sst(.006,.044,X[:,1]-YC(X))[:,None]; D={k_:v*fade for k_,v in D.items()}
# the lids: rims must not cross; the inner rows follow their edge
# ---- the mouth inside: rings going back from the lips
cen=np.array([0,1.6155,.0]); R=[X[loop]]; side=np.where(np.isin(loop,up),1,np.where(np.isin(loop,lo),-1,0)); rx=X[loop]; mid=rx[:,1].mean()
for dz,op,sx in((-.0035,.0016,1.0),(-.009,.0065,1.02),(-.018,.0095,.98),(-.034,.0085,.72),(-.050,.003,.25)):
    p=rx.copy(); p[:,2]+=dz*(1-.55*(np.abs(rx[:,0])/np.abs(rx[:,0]).max())**2); p[:,1]=mid+(rx[:,1]-mid)*.6+side*op; p[:,0]*=sx; R.append(p)
nl=len(loop); MV=np.vstack(R[1:]); quads=[]; ids=np.arange(NEv); base_i=NEv; G_=np.vstack([loop]+[base_i+np.arange(nl)+nl*j for j in range(len(R)-1)])
for j in range(len(R)-1):
    for a_ in range(nl): b_=(a_+1)%nl; quads.append((G_[j,a_],G_[j,b_],G_[j+1,b_],G_[j+1,a_]))
mt=np.array([(q[0],q[1],q[2]) for q in quads]+[(q[0],q[2],q[3]) for q in quads]); XX=np.vstack([X,MV]); fn=np.cross(XX[mt[:,1]]-XX[mt[:,0]],XX[mt[:,2]]-XX[mt[:,0]]); 
if (fn*(np.array([0,mid,.075])-XX[mt].mean(1))).sum()<0: mt=mt[:,::-1]
mo=np.repeat(np.arange(len(R)-1),nl); inside=np.r_[np.zeros(NEv),np.array([.55,1,1,1,1])[mo]]; src_=np.tile(loop,len(R)-1)
# ---- points of the game mesh: one per (point, picture place)
allT=np.vstack([T,mt]); allU=np.vstack([U,np.full_like(mt,-1)]); loopuv={int(v):int(u) for v,u in zip(T.ravel(),U.ravel())}
key=np.c_[allT.ravel(),allU.ravel()]; 
for i_ in np.where(key[:,1]<0)[0]: key[i_,1]=loopuv.get(int(key[i_,0]),loopuv[int(src_[key[i_,0]-NEv])] if key[i_,0]>=NEv else 0)
kq,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel(); src=kq[:,0]; t2=inv.reshape(-1,3); uv2=hu[kq[:,1]]
ex=lambda a:np.vstack([a,a[src_]]) if a.ndim>1 else np.r_[a,a[src_]]
nn=np.vstack([n,vn(XX,mt)[NEv:]]); offx=ex(off); Wx=ex(W)
part=dict(v=(XX+offx)[src],vs=XX[src],n=nn[src],uv=uv2,t=t2,W=Wx[src],weld=src,inside=inside[src],neck=sst(.002,.045,(XX[:,1]-YC(XX)))[src],shapes={k_:ex(v)[src] for k_,v in D.items()})
print('points',len(src),'triangles',len(t2)); sizes={k_:int((np.abs(v).max(1)>1e-4).sum()) for k_,v in part['shapes'].items()}; print('slider points',sum(sizes.values()))
pickle.dump(dict(head=part,F=F,X=X,XX=XX,T=T,U=U,D=D,low=low,ear=ear,loop=loop,A=(I,J),YC=(1.519,.15,.04)),open(H+'head2.pkl','wb'))
if __name__=='__main__':
    from quick import clay; from PIL import Image; c=np.array([0,1.665,0]); P=part
    pics=[clay(P['vs'],P['t'],y,c,1500,W=380,H=520) for y in(0,40,90,180)]
    Image.fromarray(np.hstack(pics)).save(H+'shots/geom.png')
    pics=[]
    for ks in({'mO':2.2},{'lidU':.34},{'lidU':-.42},{'who3':1},{'who5':1},{'who9':1},{'nW':1,'tip':1,'lU':1,'lL':1},{'jaw':.3,'chin':1,'ear':.4},{'tuck':1}):
        v=P['vs'].copy(); 
        for k_,x in ks.items(): v+=P['shapes'][k_]*x
        pics.append(clay(v,P['t'],20,c,1300,W=300,H=420))
    Image.fromarray(np.vstack([np.hstack(pics[:5]),np.hstack(pics[5:]+[pics[0]*0])])).save(H+'shots/geom2.png')
