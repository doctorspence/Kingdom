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
    front=np.clip(np.cos(a),0,1); drop=.105+.105*front**5+.055*back**2; hoodh=.075+.215*back**1.5
    p=[(.098+.012*side,1.560)]     # neck
    out=[(.150+.03*side,1.545),(.215+.03*side,1.505),(.250+.03*side,1.445)]
    fr=1-back; prof=[(.165+.02*fr+.015*back,1.560+hoodh)]+[(.138+.012*fr+.010*back,1.560+hoodh*.5)]+p+out+[(.262+.035*side+.015*front,1.445-drop)]
    prof=np.array(prof); seg=np.r_[0,np.cumsum(np.hypot(*np.diff(prof,axis=0).T))]; t=np.linspace(0,seg[-1],nv); r=np.interp(t,seg,prof[:,0]); y=np.interp(t,seg,prof[:,1])
    zoff=-.10*back*np.clip((y-1.57)/.25,0,1)   # the hood leans back
    V[:,i]=np.stack([np.sin(a)*r,y,cz+np.cos(a)*r+zoff],1); UV[:,i]=np.stack([np.full(nv,i/nu),t],1)
v=V.reshape(-1,3); q=quadgrid(nu,nv,True)[:,::-1]
for _ in range(12):
    m=(v[:,1]<1.56); d=np.minimum(LAY(v[m]),B(v[m])); x=v[m]; n=x-np.array([0,1.36,-.03]); n/=np.linalg.norm(n,axis=1,keepdims=True); x=x+np.clip(.013-d,0,.03)[:,None]*n; v[m]=x
print('cowl',len(v)); np.savez('cowl0.npz',v=v,t=q2t(q),q=q,c=v,pin=np.zeros(len(v)),uv=UV.reshape(-1,2),nu=nu,nv=nv)
# ---- cloak: hangs from the shoulders under the cowl
nu,nv=132,112; V=np.zeros((nv,nu,3)); L=1.02
wear=rag(np.linspace(0,2*np.pi,nu),11,[(.7,.16,.10),(1.6,.10,.06),(2.45,.22,.15),(3.3,.10,.07),(4.3,.17,.12),(5.2,.12,.07),(5.8,.10,.09)],.022)
def backof(x,y):
    m=(np.abs(allv[:,0]-x)<.025)&(np.abs(allv[:,1]-y)<.02); return allv[m,2].min() if m.any() else -.12
for i,u in enumerate(np.linspace(-1,1,nu)):
    x0=.205*u; ys=1.452-.030*u*u; z0=min(backof(x0,ys),backof(x0,ys-.03))-.012; z0=min(z0,-.115-.02*(1-u*u))
    for j in range(nv):
        t=j/(nv-1); e=np.clip(t*6,0,1); y=ys-(L-.03*u*u-wear[i])*t; w=np.sin(i/nu*2*np.pi*7.0)
        V[j,i]=(x0*(1+.42*t+.10*e),y,min(z0-.045*e,-.235-.0*u)-.05*t+.030*w*e+.055*u*u*t)
v=V.reshape(-1,3)
for _ in range(15):
    d=np.minimum(LAY(v),B(v)); m=d<.012; n=v[m]*[1,0,1]-np.array([0,0,cz]); n/=np.linalg.norm(n,axis=1,keepdims=True); v[m]+=np.clip(.012-d[m],0,.02)[:,None]*n
pin=np.zeros((nv,nu)); pin[:3]=1; q=quadgrid(nu,nv,False)
t=q2t(q); n=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); print('cloak facing back',(n[:,2]<0).mean())
np.savez('cloak0.npz',v=v,t=t,q=q,c=v,pin=pin.ravel(),nu=nu,nv=nv)
d=np.load('cowl0.npz'); v,t=d['v'],d['t']; n=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); m=v[t].mean(1)[:,1]>1.6; print('cowl outward',((n*(v[t].mean(1)-[0,1,cz])*[1,0,1]).sum(1)[m]>0).mean())
