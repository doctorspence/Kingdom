"""Final light meshes: split at texture seams, with normals from the welded shape. -> final.pkl (one entry per part)"""
import pickle,numpy as np
from rigdef import *
from head0 import *
P=pickle.load(open('rig_parts.pkl','rb')); U=np.load('uv_out.npz'); BM=np.load('BM.npy')
def wnormals(v,t):
    _,u=np.unique(np.round(v,5),axis=0,return_inverse=True); u=u.ravel(); f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); n=np.zeros((u.max()+1,3))
    for k in range(3): np.add.at(n,u[t[:,k]],f)
    n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-15); return n[u]
def split(v,t,uv,**per):
    key=np.c_[t.ravel(),np.round(uv.reshape(-1,2)*65536).astype(np.int64)]; k,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); src=t.ravel()[first]; return src,inv.reshape(-1,3),uv.reshape(-1,2)[first]
def rotn(n,W,M,inv=False):
    X=np.einsum('vb,bij->vij',W,M[:,:3,:3]); o=np.einsum('vij,vj->vi',np.linalg.inv(X) if inv else X,n); return o/np.linalg.norm(o,axis=1,keepdims=True)
F=[]; wholeuv={}
for i,p in enumerate(P):
    t=p['t']; vs=p['vs']; vr=p['vr']; W=p['W']
    if p.get('mirror'):
        q=P[i-1]; assert q['mat']==p['mat'] and len(q['vs'])==len(vs),(i,p['mat']); t=q['t'][:,::-1]; uv=U[str(i-1)][:,::-1]; N=wnormals(vs,t)
    elif 'whole' in p:
        mat,wv,wt,sel=p['whole']; 
        if mat not in wholeuv: wholeuv[mat]=U[str(i)]
        uv=wholeuv[mat][sel]; uq=np.unique(wt[sel]); N=wnormals(wv,wt)[uq]
    else: uv=U[str(i)]; N=wnormals(vs,t)
    src,t2,uv2=split(vs,t,uv); 
    if p['mat'] in('leather','leather2','leather3','rope','red','linen','wrap') and 'g' in p: g=p['g'][src]
    else: g=np.c_[vs[src][:,0],vs[src][:,1]]
    F.append(dict(piece=p['piece'],set=p['set'],mat=p['mat'],vs=vs[src],vr=vr[src],n=N[src],nr=rotn(N[src],W[src],BM,True),t=t2,uv=uv2,W=W[src],g=g,mirror=bool(p.get('mirror')),hi=p.get('hi'),hirest=p.get('hirest'),idx=i,top=p.get('top')))
# ---- skin: the bare body in sections, head included
v0=np.load('body0.npz'); vr0=v0['vr'].astype(float); Wb=top4(v0['W'].astype(float)); HVs=V0+rugged(V0,N0)*(neckfade(V0)>0)[:,None]; d=HVs-V0; vr1=vr0+d
loop=v0['uv'].astype(float); cor=[]; 
TILE={(0,0):(0,0,1000),(1,0):(0,1800,240),(2,0):(0,1000,800),(3,0):(800,1000,560),(4,0):(800,1560,300),(5,0):(1780,1000,266),(6,0):(1780,1266,266),(7,0):(1780,1532,250),(8,0):(1780,1782,250),(0,1):(1360,1000,420),(1,1):(1360,1420,420),(2,1):(1100,1560,250)}
fc=np.repeat(np.arange(len(lt)),lt); L2T=[]
tri=[];fid=[]
for f,(s,n) in enumerate(zip(ls,lt)):
    for j in range(1,n-1): tri.append((s,s+j,s+j+1)); fid.append(f)
tri=np.array(tri); fid=np.array(fid); T=li[tri]
c2=np.stack([loop[ls+k] for k in range(3)],1).mean(1); tx=np.floor(c2[:,0]).astype(int); ty=np.floor(c2[:,1]).astype(int); left=ty>=2; row=ty%2
uvb=np.zeros_like(loop)
for f,(s,n) in enumerate(zip(ls,lt)):
    x,y,sz=TILE[(tx[f],row[f])]; 
    if tx[f]==0 and row[f]==0 and not left[f]: x=1000
    q=loop[s:s+n]-[tx[f],ty[f]]; uvb[s:s+n]=(np.array([x,y])+3+q*(sz-6))/2048
UVT=uvb[tri]; cen=vr1[T].mean(1); cx=np.abs(cen[:,0]); cy=cen[:,1]; cz=cen[:,2]; inner=np.isin(fs[fid],[7,8]); eyeb=np.isin(fs[fid],[2,3])
arm=(cy>1.25)&(cx>.17); head=(cy>1.515)&(cx<.15); sec=np.full(len(T),'chest',object); sec[head]='head'; sec[~head&(cy>1.462)&(cx<.115)]='neck'; sec[arm]='upper_arms'; sec[arm&(cx>.375)]='forearms'; sec[arm&(cx>.68)]='wrists'; sec[arm&(cx>.742)]='hands'; sec[(cy<.96)]='legs'; sec[cy<.385]='shins'; sec[cy<.115]='feet'
Nb=wnormals(HVs,T); 
for s in ('head','neck','chest','upper_arms','forearms','wrists','hands','legs','shins','feet'):
    m=sec==s; src,t2,uv2=split(HVs,T[m],UVT[m]); F.append(dict(piece='bare_'+s if s!='head' else 'head',set='skin',mat='skin',vs=HVs[src],vr=vr1[src],n=Nb[src],nr=rotn(Nb[src],Wb[src],BM,True),t=t2,uv=uv2,W=Wb[src],g=HVs[src][:,:2],mirror=False,hi='body',hirest=None,idx=-1,src=src))
# linen braies: the top of the trousers in undyed cloth
i=[k for k,p in enumerate(P) if p['piece']=='trousers_top'][0]; q=dict(F[i]); q['piece']='bare_hips'; q['mat']='braies'; F.append(q)
pickle.dump(F,open('final.pkl','wb')); c={}
for f in F: c[f['piece']]=c.get(f['piece'],0)+len(f['t'])
print(c,'verts',sum(len(f['vs']) for f in F))
