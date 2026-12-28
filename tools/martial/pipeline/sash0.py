import numpy as np
from sdf import *
from geo import gridq,nrm
import kit
V=[];Q=[];PIN=[];o=0; sk=np.vstack([np.load('shirt1.npz')['v'],np.load('trousers1.npz')['v']])
for x0,w,L,seed,zoff in ((.134,.088,.395,1,0),(.165,.070,.300,5,.004)):
    nu,nv=34,int(L/.0052); r=np.random.RandomState(seed); u=np.linspace(-1,1,nu); hem=.012*np.sin(u*3+seed)+.006*np.sin(u*11+seed)+.018*np.exp(-((u-.45)/.10)**2)
    for j in range(nv):
        t=j/(nv-1); W=w*(.62+.38*min(t*3,1)); x=x0+u*W/2+.02*t; y=1.030-(L-hem)*t; m=(np.abs(sk[:,0]-x0)<.05)&(np.abs(sk[:,1]-(1.030-L*t))<.014)&(sk[:,2]>0); z0=sk[m,2].max() if m.any() else V[-1][:,2].max()
        ax=x/ .2; z=z0+.006+zoff+.0060*np.sin(u*6.5+seed+.6*np.sin(t*4))*(1-.3*t)-.35*np.clip(x-.10,0,1)*.55; V.append(np.c_[x,y,z])
    q=gridq(nu,nv,False,False)+o; Q.append(q); p=np.zeros(nu*nv); p[:nu*3]=1; PIN.append(p); o+=nu*nv
v=np.vstack(V); q=np.vstack(Q); n=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]]); q=q if n[:,2].mean()>0 else q[:,::-1]
# never start inside the clothes
sh=np.load('shirt1.npz'); S=MeshSDF(sh['v'],sh['t'])
for _ in range(10): d=S(v); v[:,2]+=np.clip(.006-d,0,.01)
uv=np.vstack([np.c_[np.tile(np.linspace(0,1,34),len(p)//34),np.repeat(np.arange(len(p)//34)*.0052,34)] for p in PIN])
np.savez('sash0.npz',v=v,t=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]),q=q,pin=np.concatenate(PIN),c=v,uv=uv); print(len(v),v.min(0),v.max(0))
