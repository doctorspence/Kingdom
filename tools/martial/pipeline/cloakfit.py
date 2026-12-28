"""After the drape: the cloak opens a little towards the hem and is eased clear of the belt gear."""
import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter
from scipy.spatial import cKDTree
d=dict(np.load('cloak1.npz')); nu,nv=150,116; V=d['v'].reshape(nv,nu,3).copy(); t=np.linspace(0,1,nv)[:,None]; V[...,0]*=1+.26*t**1.3; V[...,2]-=.034*t**1.5; V[...,1]=V[:1,:,1]+(V[...,1]-V[:1,:,1])*.895
k=np.load('kit1.npz'); G=np.vstack([k[x] for x in k.files if x.endswith('|v') and '|cloak|' not in x and '|shirt|' not in x]+[np.load('shirt1.npz')['v'],np.load('trousers1.npz')['v']]); G=G[G[:,2]<-.02]; T=cKDTree(G[:,:2]); need=np.zeros((nv,nu))
idx=T.query_ball_point(V[...,:2].reshape(-1,2),.012); f=V.reshape(-1,3); need=np.array([max(0,f[i,2]-(G[j,2].min()-.006)) if j else 0 for i,j in enumerate(idx)]).reshape(nv,nu); need[:3]=np.minimum(need[:3],.004)
n=np.maximum(gaussian_filter(maximum_filter(need,(7,7)),(4,4)),need); V[...,2]-=n; print('moved out up to',n.max().round(4)); d['v']=V.reshape(-1,3); np.savez('cloak2.npz',**d)
