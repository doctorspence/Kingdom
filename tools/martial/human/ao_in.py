import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np,pickle; from scan import *
H='../human_dec29/'; Z=pickle.load(open(H+'head2.pkl','rb')); P=Z['head']; HVs=V0+rugged(V0,N0)*(neckfade(V0)>0)[:,None]
c=HVs[T0]; m=(c[:,:,1].min(1)>1.2)&((c[:,:,1]-(1.519-.15*(c[:,:,2]-.04))).max(1)<.001); bt=T0[m]
th=np.linspace(0,np.pi,24); ph=np.linspace(0,2*np.pi,33); d=np.stack([np.outer(np.sin(th),np.cos(ph)),np.outer(np.sin(th),np.sin(ph)),np.outer(np.cos(th),np.ones(33))],-1).reshape(-1,3); I=np.arange(24*33).reshape(24,33); q=np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,4); et=tri(q)
bv=np.vstack([HVs]+[EYE0*[s,1,1]+d*(ER0-.0002) for s in(1,-1)]); bt=np.vstack([bt,et+len(HVs),et+len(HVs)+len(d)]); k=P['inside']<=0; t=P['t']; np.savez(H+'ao_in.npz',v=P['vs'],t=t,uv=P['uv'],n=P['n'],bv=bv,bt=bt)
