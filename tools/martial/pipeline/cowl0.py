from sdf import *
def quadgrid(nu,nv,closed):
    q=[]; m=nu if closed else nu-1
    for j in range(nv-1):
        for i in range(m): a=j*nu+i; b=j*nu+(i+1)%nu; q.append((a,b,b+nu,a+nu))
    return np.array(q)
def q2t(q): return np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]])
B=BodySDF(); sh_=np.load('shirt1.npz'); allv=np.concatenate([B.v,sh_['v']]); LAY=MeshSDF(sh_['v'],sh_['t'])
def reach(ang,y,cz=-.03):
    # how far out body and shirt go at this angle and height
    a=np.arctan2(allv[:,0],allv[:,2]-cz); r=np.hypot(allv[:,0],allv[:,2]-cz); d=np.abs((a-ang+np.pi)%(2*np.pi)-np.pi); m=(d<.10)&(np.abs(allv[:,1]-y)<.015); return r[m].max() if m.any() else 0
# ---- cowl: a wide ring over the shoulders with a tall loose collar (the hood, thrown back) that falls into rolls
nu,nv=168,64; V=np.zeros((nv,nu,3)); UV=np.zeros((nv,nu,2)); cz=-.030
for i in range(nu):
    a=2*np.pi*i/nu; back=.5-.5*np.cos(a); side=abs(np.sin(a))
    # lower edge: longer to a soft point in front, round at the back
    front=np.clip(np.cos(a),0,1); drop=.105+.105*front**5+.055*back**2; hoodh=.075+.300*back**1.4
    p=[(.098+.012*side,1.560)]     # neck
    out=[(.150+.03*side,1.545),(.215+.03*side,1.505),(.250+.03*side,1.445)]
    fr=1-back; prof=[(.165+.02*fr+.015*back,1.560+hoodh)]+[(.138+.012*fr+.010*back,1.560+hoodh*.5)]+p+out+[(.262+.035*side+.015*front,1.445-drop)]
    prof=np.array(prof); seg=np.r_[0,np.cumsum(np.hypot(*np.diff(prof,axis=0).T))]; t=np.linspace(0,seg[-1],nv); r=np.interp(t,seg,prof[:,0]); y=np.interp(t,seg,prof[:,1])
    zoff=-.10*back*np.clip((y-1.57)/.25,0,1)   # the hood leans back
    V[:,i]=np.stack([np.sin(a)*r,y,cz+np.cos(a)*r+zoff],1); UV[:,i]=np.stack([np.full(nv,i/nu),t],1)
v=V.reshape(-1,3); q=quadgrid(nu,nv,True)[:,::-1]
for _ in range(12):
    m=(v[:,1]<1.56); d=np.minimum(LAY(v[m]),B(v[m])); x=v[m]; n=x-np.array([0,1.36,-.03]); n/=np.linalg.norm(n,axis=1,keepdims=True); x=x+np.clip(.013-d,0,.03)[:,None]*n; v[m]=x
ck=np.load('cloak1.npz')['v']
from scipy.spatial import cKDTree
T=cKDTree(ck[:,:2]); dd,ii=T.query(v[:,:2]); m=(dd<.03)&(v[:,2]<-.05)&(v[:,1]<1.52); v[m,2]=np.minimum(v[m,2],ck[ii[m],2]-.014)
print('cowl',len(v),'moved over cloak',m.sum()); np.savez('cowl0.npz',v=v,t=q2t(q),q=q,c=v,pin=np.zeros(len(v)),uv=UV.reshape(-1,2),nu=nu,nv=nv)
