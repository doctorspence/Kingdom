"""a quick clay picture of a mesh, for looking at shapes"""
import numpy as np
def tri(q): t=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); return t[(t[:,2]!=t[:,1])&(t[:,0]!=t[:,2])]
def vn(v,t):
    f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); n=np.stack([np.bincount(t.ravel(),np.repeat(f[:,a],3),len(v)) for a in range(3)],1); return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-12)
def raster(x,y,z,t,W,H):
    """-> triangle no and the two weights for each pixel"""
    X,Y=x[t],y[t]; x0=np.clip(np.floor(X.min(1)),0,W-1).astype(int); x1=np.clip(np.ceil(X.max(1)),0,W-1).astype(int); y0=np.clip(np.floor(Y.min(1)),0,H-1).astype(int); y1=np.clip(np.ceil(Y.max(1)),0,H-1).astype(int)
    w=x1-x0+1; h=y1-y0+1; c=w*h; k=np.repeat(np.arange(len(t)),c); o=np.arange(c.sum())-np.repeat(np.cumsum(c)-c,c); px=x0[k]+o%w[k]; py=y0[k]+o//w[k]
    d=(Y[:,1]-Y[:,2])*(X[:,0]-X[:,2])+(X[:,2]-X[:,1])*(Y[:,0]-Y[:,2]); d=np.where(np.abs(d)<1e-9,1e-9,d)
    a=((Y[k,1]-Y[k,2])*(px-X[k,2])+(X[k,2]-X[k,1])*(py-Y[k,2]))/d[k]; b=((Y[k,2]-Y[k,0])*(px-X[k,2])+(X[k,0]-X[k,2])*(py-Y[k,2]))/d[k]; g=1-a-b; m=(a>-.002)&(b>-.002)&(g>-.002)
    k,px,py,a,b,g=[q[m] for q in(k,px,py,a,b,g)]; Z=z[t]; zz=Z[k,0]*a+Z[k,1]*b+Z[k,2]*g; o=np.argsort(zz); I=np.full((H,W),-1); I[py[o],px[o]]=o; return I,k,np.stack([a,b,g],1)
def clay(v,t,yaw,c,scale,W=360,H=440,col=None,pitch=0,n=None):
    a=np.radians(yaw); R=np.array([[np.cos(a),0,-np.sin(a)],[0,1,0],[np.sin(a),0,np.cos(a)]]); b=np.radians(pitch); R=np.array([[1,0,0],[0,np.cos(b),-np.sin(b)],[0,np.sin(b),np.cos(b)]])@R
    n=(vn(v,t) if n is None else n)@R.T; p=(v-c)@R.T; S=2; x=p[:,0]*scale*S+W*S/2; y=H*S/2-p[:,1]*scale*S; T=t[n[t].mean(1)[:,2]>-.2]; I,k,w=raster(x,y,p[:,2],T,W*S,H*S)
    m=I>=0; nb=np.zeros((H*S,W*S,3)); nb[m]=(n[T[k[I[m]]]]*w[I[m]][...,None]).sum(1); cb=np.full((H*S,W*S,3),.55)
    if col is not None: cb[m]=(col[T[k[I[m]]]]*w[I[m]][...,None]).sum(1)
    nb/=np.linalg.norm(nb,axis=2,keepdims=True)+1e-9; L=np.array([-.45,.55,.70]); L/=np.linalg.norm(L); L2=np.array([.8,.1,.4]); L2/=np.linalg.norm(L2)
    s=.14+.80*np.clip(nb@L,0,1)+.18*np.clip(nb@L2,0,1); im=np.where(m[...,None],cb*s[...,None],.10); im=im.reshape(H,S,W,S,3).mean((1,3)); return (np.clip(im,0,1)**(1/2.2)*255).astype(np.uint8)
