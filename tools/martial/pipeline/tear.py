"""finds every place on the detailed head where the scanned face tears or folds the skin"""
import numpy as np,time
t0=time.time()
from scan import *; from headshape import rugged,neckfade; from head0 import normals; from base import tr,near; from quick import clay; from PIL import Image
b=np.load('body2.npz'); v=b['vs'].astype(float); T=tr(b['li'],b['ls'],b['lt']); m=v[T][:,:,1].min(1)>1.50; u,i=np.unique(T[m],return_inverse=True); v=v[u]; T=i.reshape(-1,3); n=normals(v,T); print(len(v),round(time.time()-t0,1))
d=rugged(v,n)*(neckfade(v)>0)[:,None]; q=v+d; np.savez('hd.npz',v=q,v0=v,T=T); print(round(time.time()-t0,1))
e=np.unique(np.sort(np.vstack([T[:,[0,1]],T[:,[1,2]]]),1),axis=0); s=np.linalg.norm(d[e[:,0]]-d[e[:,1]],axis=1)/np.maximum(np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1),2e-4)
w=e[s>1.6].ravel(); w=np.unique(w); print('torn points',len(w)); col=np.full((len(v),3),.6); col[w]=[.9,.1,.1]
left=list(w)
while left:
    p=v[left[0]]; g=[k for k in left if np.linalg.norm(v[k]-p)<.012]; print('  at',v[g].mean(0).round(4),len(g)); left=[k for k in left if k not in set(g)]
c=np.array([0,1.675,.05]); I=[clay(q,T,y,c,2300,W=400,H=500,col=col) for y in(0,40,75)]+[clay(q,T,y,np.array([.004,1.648,.10]),7000,W=400,H=500) for y in(35,)]; Image.fromarray(np.hstack(I)).save('r/tear.png'); print(round(time.time()-t0,1))
