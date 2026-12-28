import numpy as np,time
from PIL import Image
from quick import *
def tr(li,ls,lt):
    o=[]; 
    for k in np.unique(lt):
        i=np.where(lt==k)[0]; q=li[ls[i][:,None]+np.arange(k)]; o+= [q[:,[0,j,j+1]] for j in range(1,k-1)]
    return np.vstack(o)
def near(v,T,c,r): m=np.linalg.norm(v[T].mean(1)-c,axis=1)<r; u,i=np.unique(T[m],return_inverse=True); return v[u],i.reshape(-1,3)
if __name__=='__main__':
    c=np.array([.004,1.648,.10]); I=[]
    for f in('body2.npz','body0.npz','body_h2.npz'):
        b=np.load(f); v=b['vs'].astype(float); T=tr(b['li'],b['ls'],b['lt']); v,T=near(v,T,c,.045); I.append(np.hstack([clay(v,T,y,c,7000,W=400,H=400) for y in(0,35,65)])); print(f,len(v))
    Image.fromarray(np.vstack(I)).save('r/base.png')
