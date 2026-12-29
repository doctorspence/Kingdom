"""Texel -> place on the new head. Atlas 4:3, the face 3/4 of the width, the back of the head the rest. -> atlas_<W>.npz"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np,numba as nb
from reg import N0_,NE,Q_,closest,TE
from scipy.spatial import cKDTree
from quick import tri
H='../human_dec29/'
z=np.load('ict.npz'); qt=z['qt']; uv=z['uv']; keep=Q_.max(1)<NE
def head_uv():
    """our atlas: v up, 0..1. Face chart in x 0-.75, back chart x .75-1"""
    u=uv.copy(); b=u[:,0]>1; o=u.copy(); o[~b,0]=.002+u[~b,0]*.746; o[b,0]=.752+(u[b,0]-1)*.246; o[:,1]=.002+u[:,1]*.996; return o
@nb.njit(cache=True)
def rast(P,W,HH,tid,bc):
    for i in range(len(P)):
        a,b,c=P[i,0],P[i,1],P[i,2]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d)<1e-12: continue
        x0=max(int(np.floor(min(a[0],b[0],c[0])-.5)),0); x1=min(int(np.ceil(max(a[0],b[0],c[0]))),W-1); y0=max(int(np.floor(min(a[1],b[1],c[1])-.5)),0); y1=min(int(np.ceil(max(a[1],b[1],c[1]))),HH-1)
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                X=x+.5; Y=y+.5; w1=((X-a[0])*(c[1]-a[1])-(Y-a[1])*(c[0]-a[0]))/d; w2=((b[0]-a[0])*(Y-a[1])-(b[1]-a[1])*(X-a[0]))/d; w0=1-w1-w2
                if w0>=-1e-4 and w1>=-1e-4 and w2>=-1e-4: tid[y,x]=i; bc[y,x,0]=w1; bc[y,x,1]=w2
def tris():
    """triangles as (vertex ids, uv ids)"""
    q,t=Q_[keep],qt[keep]; T=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); U=np.vstack([t[:,[0,1,2]],t[:,[0,2,3]]]); m=(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2]); return T[m],U[m]
if __name__=='__main__':
    W=int(sys.argv[1]); HH=W*3//4; T,U=tris(); hu=head_uv(); P=hu[U]*[W,-HH]+[0,HH]; tid=np.full((HH,W),-1,np.int32); bc=np.zeros((HH,W,2),np.float32); rast(P.astype(float),W,HH,tid,bc); print('covered',(tid>=0).mean()); np.savez(H+f'atlas_{W}.npz',tid=tid,bc=bc,T=T,U=U,hu=hu)
