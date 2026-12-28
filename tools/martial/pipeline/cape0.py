import numpy as np
from sdf import *
sh=np.load('shirt1.npz')['v']; b=np.load('body2.npz')['vs']; tr=np.load('trousers1.npz')['v']
allv=np.vstack([sh,b[np.abs(b[:,0])<.26],tr])
def backof(x,y,dx=.022,dy=.018):
    m=(np.abs(allv[:,0]-x)<dx)&(np.abs(allv[:,1]-y)<dy); return allv[m,2].min() if m.any() else None
nu,nv=150,116
rng=np.random.default_rng(5)
us=np.linspace(-1,1,nu)
# uneven folds: spacing and depth differ from fold to fold
ph=us*2*np.pi*3.1+.9*np.sin(us*4.3+.6)+.5*np.sin(us*8.9+2.1); amp=.55+.45*np.sin(us*3.7+1.2)**2
wear=rag(np.linspace(0,2*np.pi,nu),11,[(.7,.16,.10),(1.6,.10,.06),(2.45,.20,.15),(3.3,.10,.07),(4.3,.17,.12),(5.2,.12,.07),(5.8,.10,.09)],.022)
top=[]
for u in us:
    x=.232*u; y=1.462-.055*np.abs(u)**2.2; z=backof(x,y)
    if z is None: z=backof(x*.93,y) or -.1
    top.append((x,y,z))
top=np.array(top); 
for _ in range(6): top[1:-1,2]=(top[:-2,2]+2*top[1:-1,2]+top[2:,2])/4
V=np.zeros((nv,nu,3)); L=1.03
for i,u in enumerate(us):
    x0,y0,z0=top[i]; zmin=z0-.008; y=y0
    ln=L-.05*u*u-wear[i]
    for j in range(nv):
        t=j/(nv-1); yy=y0-ln*t; e=np.clip(t*3,0,1); e=e*e*(3-2*e)
        bz=backof(np.clip(x0*(1+.2*t),-.2,.2),yy,.03,.03); bz=z0 if bz is None else bz
        zmin=min(zmin,bz-.010)
        V[j,i]=(x0*(1+.42*t),yy,zmin-.006-.034*e*amp[i]*(1+np.sin(ph[i]))-.02*t)
q=quadgrid(nu,nv,False) if 'quadgrid' in globals() else None
if q is None:
    I=np.arange(nu*nv).reshape(nv,nu); q=np.stack([I[:-1,:-1],I[:-1,1:],I[1:,1:],I[1:,:-1]],-1).reshape(-1,4)
v=V.reshape(-1,3); n=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]])
if n[:,2].mean()>0: q=q[:,::-1]
t=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); pin=np.zeros(len(v)); pin[:nu*2]=1
uv=np.stack(np.meshgrid(np.linspace(0,1,nu),np.linspace(0,1,nv)),-1).reshape(-1,2)
np.savez('cloak0.npz',v=v,t=t,q=q,uv=uv,pin=pin,c=np.zeros((len(v),3))); print(len(t),v.min(0),v.max(0))
