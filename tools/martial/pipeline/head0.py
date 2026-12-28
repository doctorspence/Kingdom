from headshape import *
from rigdef import *
from scipy.spatial import cKDTree
def normals(v,T):
    n=np.zeros_like(v); f=np.cross(v[T[:,1]]-v[T[:,0]],v[T[:,2]]-v[T[:,0]])
    for k in range(3): np.add.at(n,T[:,k],f)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
b0=np.load('body0.npz'); fs=b0['fs']; li,ls,lt=b0['li'],b0['ls'],b0['lt']; qv=np.repeat(np.arange(len(lt)),lt); V0=b0['vs'].astype(float); T0=tris(li,ls,lt); N0=normals(V0,T0)
def lipside():
    low=np.full(len(V0),-1); u=np.unique(li[fs[qv]==7]); l=np.unique(li[fs[qv]==8]); only=lambda a,b:np.setdiff1d(a,b); low[only(u,l)]=0; low[only(l,u)]=1; return low
LOW=lipside()
def earmask():
    e=np.zeros(len(V0)); e[np.unique(li[(fs[qv]==4)|(fs[qv]==5)])]=1; ed=np.unique(np.sort(np.vstack([T0[:,[0,1]],T0[:,[1,2]],T0[:,[2,0]]]),1),axis=0)
    inner=e.copy(); out=np.unique(li[~((fs[qv]==4)|(fs[qv]==5))]); inner[out]=0      # rim of the ear patch stays put
    d=np.where(e==0,0.,np.where(inner==0,0.,9.))
    for _ in range(12): 
        nd=d.copy(); np.minimum.at(nd,ed[:,0],d[ed[:,1]]+1); np.minimum.at(nd,ed[:,1],d[ed[:,0]]+1); d=nd
    return np.clip(d/4,0,1)**.8
EAR=earmask()
def apply(v,T,low=None,vals={}):
    n=normals(v,T); d=rugged(v,n); hd=neckfade(v)>0; d[~hd]=0; v1=v+d; 
    if vals:
        D=shapes(v,n,low,EAR if len(v)==len(V0) else None); 
        for k,x in vals.items(): v1=v1+D[k]*x
    return v1
if __name__=='__main__':
    import sys
    # hd versions for looking at and baking
    b2=np.load('body2.npz'); T2=tris(b2['li'],b2['ls'],b2['lt']); v2=b2['vs'].astype(float); m=v2[:,1]>1.45
    v2n=v2+rugged(v2,normals(v2,T2))*(neckfade(v2)>0)[:,None]; np.savez('body_h2.npz',vs=v2n,li=b2['li'],ls=b2['ls'],lt=b2['lt'])
    tests={'plain':{},'roar':{'mO':2.3,'bIn':-1,'bOut':.7,'lidU':.05,'mC':-.4},'wide':{'w':.08,'jaw':.25,'fat':1,'nW':1,'nOut':1,'tip':1,'ear':.4,'earOut':1,'lidU':.22},'thin':{'w':-.14,'jaw':-.2,'long':.17,'cheek':.9,'nLen':.5,'hump':1.3,'nOut':1.2,'nDrop':1,'chin':1.5,'lidU':-.25,'mC':-1.3}}
    for k,x in tests.items(): np.savez(f'body_t{k}.npz',vs=apply(V0,T0,LOW,x),li=li,ls=ls,lt=lt)
    print('ok')
