"""Collects every light mesh, gives it bone weights and moves it to the game's rest pose. -> rig_parts.pkl"""
import numpy as np, pickle
from rigdef import *
from sdf import *
from head0 import normals
from scipy.spatial import cKDTree
BM=np.load('BM.npy'); b=np.load('body0.npz'); bv=b['vs'].astype(float); bW=b['W'].astype(float); T0=tris(b['li'],b['ls'],b['lt']); KB=cKDTree(bv)
I_=lambda n:IX[n]; NB=len(BN)
FING=[i for i,n in enumerate(BN) if any(k in n for k in('index','middle','ring','pinky','thumb'))]
def near(v,k=8,drop=()):
    d,i=KB.query(v,k=k); w=1/(d+.004)**2; w/=w.sum(1,keepdims=True); W=(bW[i]*w[...,None]).sum(1)
    for n in drop: W[:,I_(n)]=0
    return W/np.maximum(W.sum(1,keepdims=True),1e-9)
def smooth(W,t,v,n=10,a=.5):
    # joined through doubled points too
    _,u=np.unique(np.round(v,5),axis=0,return_inverse=True); u=u.ravel(); m=u.max()+1; X=np.zeros((m,NB)); c=np.bincount(u,minlength=m); np.add.at(X,u,W); X/=c[:,None]; e=np.unique(np.sort(u[np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]])],1),axis=0); e=e[e[:,0]!=e[:,1]]; deg=np.bincount(e.ravel(),minlength=m)
    for _ in range(n): s=np.zeros_like(X); np.add.at(s,e[:,0],X[e[:,1]]); np.add.at(s,e[:,1],X[e[:,0]]); X=np.where(deg[:,None]>0,(1-a)*X+a*s/np.maximum(deg,1)[:,None],X)
    return X[u]
def bone(n,m): W=np.zeros((m,NB)); W[:,I_(n)]=1; return W
def mixb(d,m): W=np.zeros((m,NB)); [W.__setitem__((slice(None),I_(k)),x) for k,x in d.items()]; return W
def sst(a,c,x): t=np.clip((x-a)/(c-a),0,1); return t*t*(3-2*t)
HEADB=('Head','neck_01')
belt_w=near(np.array([[s*np.sin(a)*.17,1.046,np.cos(a)*.11] for a in np.linspace(0,6.2,40) for s in (1,)])); belt_w=belt_w.mean(0,keepdims=True); belt_w[:,[I_('thigh_l'),I_('thigh_r')]]=0; belt_w/=belt_w.sum(); print('belt',{BN[i]:round(x,2) for i,x in enumerate(belt_w[0]) if x>.02})
THI=dict(top=1.00,low=.70,amt=.62)
def skirt(v,W,amt=.62,y0=.99,y1=.70,wid=.075):
    """below the belt a skirt hangs from the hips and is pushed along by the thighs"""
    k=amt*sst(y0,y1,v[:,1])[:,None]; s=sst(-wid,wid,v[:,0])[:,None]; H=bone('pelvis',len(v)); below=sst(1.03,.97,v[:,1])[:,None]; X=(1-k)*H+k*(s*bone('thigh_l',len(v))+(1-s)*bone('thigh_r',len(v))); return W*(1-below)+X*below
def tobelt(v,W,h=.030):
    k=np.exp(-(np.clip(np.abs(v[:,1]-1.046)-.028,0,1)/h)**2)[:,None]; return W*(1-k)+belt_w*k
trp=np.load('trousers_lo.npz'); KT=cKDTree(trp['v']); trW=None
def w_shirt(v,t):
    W=near(v,drop=HEADB); W=smooth(W,t,v,14); d,i=KT.query(v,k=14); w=1/(d+.012)**2; w/=w.sum(1,keepdims=True); S=(trW[i]*w[...,None]).sum(1); c=[I_('calf_l'),I_('calf_r')]; S[:,I_('thigh_l')]+=S[:,c[0]]; S[:,I_('thigh_r')]+=S[:,c[1]]; S[:,c]=0; k=sst(1.00,.93,v[:,1])[:,None]; W=smooth(W*(1-k)+S*k,t,v,12); return tobelt(v,W)
def w_trousers(v,t): W=near(v); W=smooth(W,t,v,8); k=sst(.99,1.03,v[:,1])[:,None]; return W*(1-k)+belt_w*k
def w_cowl(v,t):
    W=.5*near(v,12,drop=('Head',))+.5*from_shirt(v,12); n=I_('neck_01'); W[:,n]*=.6; W/=W.sum(1,keepdims=True); 
    for s in 'lr': # the cape rides on the shoulders, it does not wrap the arms
        u=I_(f'upperarm_{s}'); x=W[:,u]*.12; W[:,I_('spine_03')]+=x*.55; W[:,I_(f'clavicle_{s}')]+=x*.45; W[:,u]-=x
    return smooth(W,t,v,12)
def w_cloak(v,t):
    W=near(np.c_[v[:,0]*.9,np.maximum(v[:,1],1.05),v[:,2]+.05],16,drop=HEADB); 
    for s in 'lr': u=I_(f'upperarm_{s}'); W[:,I_('spine_03')]+=W[:,u]; W[:,u]=0
    y=v[:,1]; s=sst(-.13,.13,v[:,0]); P=bone('pelvis',len(v)); k=sst(1.18,.98,y)[:,None]; W=W*(1-k)+P*k; a=(CLO['thigh']*sst(1.0,.66,y)); c=CLO['calf']*sst(.62,.40,y); L=np.zeros_like(W); 
    for w,sd in ((s,'l'),(1-s,'r')): L[:,I_('thigh_'+sd)]+=a*w*(1-c); L[:,I_('calf_'+sd)]+=c*w
    W=W*(1-L.sum(1,keepdims=True))+L; return smooth(W,t,v,10)
CLO=dict(thigh=.92,calf=.55)
trW=w_trousers(trp['v'],trp['t']); shp=np.load('shirt_lo.npz'); shW=w_shirt(shp['v'],shp['t']); KS=cKDTree(shp['v'])
cwp=np.load('cowl1.npz'); 
def from_shirt(v,k=10): d,i=KS.query(v,k=k); w=1/(d+.006)**2; w/=w.sum(1,keepdims=True); return (shW[i]*w[...,None]).sum(1)
def rule(w,v,t,rest=False):
    n=len(v)
    if w=='pelvis': return np.repeat(belt_w,n,0)
    if w in('hip_r','hip_l'): s=w[-1]; return mixb({'pelvis':.72,f'thigh_{s}':.28},n)*0+(.55*np.repeat(belt_w,n,0)+.45*mixb({'pelvis':.55,f'thigh_{s}':.45},n))
    if w=='skirt_front': W=from_shirt(v); return smooth(W,t,v,4)
    if w=='strap': W=from_shirt(v,14); u=[I_('upperarm_r'),I_('upperarm_l')]; W[:,I_('spine_03')]+=W[:,u].sum(1); W[:,u]=0; return smooth(W,t,v,12)
    if w=='arm': W=np.zeros((n,NB)); s=np.where(v[:,0]>0,I_('upperarm_l'),I_('upperarm_r')); W[np.arange(n),s]=1; return W
    if w=='spine_03': return near(np.repeat(v.mean(0)[None],n,0),20,drop=HEADB)
    if w=='head': return bone('Head',n)
    if w[:4]=='calf': return smooth(near(v),t,v,6) 
    if w[:4]=='foot': return near(v,10)
    if w[:7]=='forearm': return bone('lowerarm_'+w[-1],n)
    raise KeyError(w)
def quads2tris(q): t=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); return t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
def gridlow(f,su,sv,nu,nv,closed):
    d=np.load(f); V=d['v'].reshape(nv,nu,3); iu=np.unique(np.r_[np.arange(0,nu,su),([] if closed else [nu-1])]).astype(int); iv=np.unique(np.r_[np.arange(0,nv,sv),nv-1]); 
    U=np.linspace(0,1,nu+1)[:nu] if closed else np.linspace(0,1,nu); X=V[np.ix_(iv,iu)]; u=U[iu]
    if closed: X=np.concatenate([X,X[:,:1]],1); u=np.r_[u,1.]
    s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(V,axis=0),axis=2).mean(1))][iv]; m,n=X.shape[:2]; I=np.arange(m*n).reshape(m,n); q=np.stack([I[:-1,:-1],I[:-1,1:],I[1:,1:],I[1:,:-1]],-1).reshape(-1,4); Q=d['q'][0]; a=d['v']; 
    # same facing as the simulated cloth
    c=np.cross(a[Q[2]]-a[Q[0]],a[Q[3]]-a[Q[1]]); v=X.reshape(-1,3); fn=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]]); k=cKDTree(v[q].mean(1)).query(a[Q].mean(0))[1]
    if fn[k]@c<0: q=q[:,::-1]
    return v,quads2tris(q),np.stack(np.broadcast_arrays(u[None],(s/s[-1])[:,None]),-1).reshape(-1,2),s[-1]
P=[]   # dict(piece,set,mat,vs,t,W,g,[uv],hi)
def add(piece,st,mat,vs,t,W,**k): P.append(dict(piece=piece,set=st,mat=mat,vs=np.asarray(vs,float),t=np.asarray(t),W=top4(W),**k))
if __name__=='__main__':
    
    cw=np.load('cowl1.npz'); from sdf import MeshSDF; CS=MeshSDF(cw['v'],cw['t'])
    def split(v,t,W,m,piece,sub,mat,hi):   # the part that is always covered becomes a piece of its own, one row of overlap
        f=m[t].all(1)
        for name,sel in ((piece,~f),(sub,f)):
            u,i=np.unique(t[sel],return_inverse=True); add(name,'cloth',mat,v[u],i.reshape(-1,3),W[u],hi=hi,whole=(mat,v,t,sel))
    v=shp['v']; d,i=CS.kd.query(v); edge=np.unique(np.load('cowl0.npz')['q'][-168:]); hem=cw['v'].reshape(64,168,3)[-1]; dh=cKDTree(hem).query(v)[0]; cov=(CS(v)<0)&(d<.07)&(dh>.045)&(v[:,1]>1.20)
    split(v,shp['t'],shW,cov,'shirt','shirt_yoke','shirt','shirt1.npz')
    d=np.load('trousers_lo.npz'); split(d['v'],d['t'],trW,d['v'][:,1]>.80,'trousers','trousers_top','trousers','trousers1.npz')
    v,t,uv,L=gridlow('cowl1.npz',2,2,168,64,True); add('cloak','cloth','cowl',v,t,w_cowl(v,t),uv=uv,hi='cowl1.npz')
    v,t,uv,L=gridlow('cloak2.npz',3,3,150,116,False); add('cloak','cloth','cloak',v,t,w_cloak(v,t),uv=uv,hi='cloak2.npz')
    d=np.load('sash1.npz'); n1=2244 if False else None
    # two hanging ends: rows of 34
    a=int(.395/.0052)*34; 
    for k,(s0,s1) in enumerate(((0,a),(a,len(d['v'])))):
        nv=(s1-s0)//34; q=d['q']; q=q[(q[:,0]>=s0)&(q[:,0]<s1)]-s0; np.savez(f'sash{k}hi.npz',v=d['v'][s0:s1],q=q,t=quads2tris(q)); v,t,uv,L=gridlow(f'sash{k}hi.npz',3,5,34,nv,False); W=from_shirt(v); add('belt','cloth','red',v,t,smooth(W,t,v,4),uv=uv,hi=f'sash{k}hi.npz')
    for f,rest in (('kit1.npz',False),('kit2.npz',True)):
        K=np.load(f); ks=sorted({k.rsplit('|',1)[0] for k in K.files},key=lambda s:int(s.split('|')[0]))
        for k in ks:
            _,pc,mt,w=k.split('|'); v=K[k+'|v']; t=quads2tris(K[k+'|q']); g=K[k+'|g']; top=K[k+'|top'] if k+'|top' in K.files else None; mirror=rest and w.endswith('_r')
            if rest:
                d_,i_=cKDTree(b['vr'].astype(float)).query(v,k=8); ww=1/(d_+.004)**2; ww/=ww.sum(1,keepdims=True); W=(bW[i_]*ww[...,None]).sum(1)
                if w[:7]=='forearm' and mt!='linen': W=bone('lowerarm_'+w[-1],len(v))
                else: W=smooth(W,t,v,5)
                W=top4(W); vs=skin(v,W,BM); add(pc,'cloth' if mt in('wrap','linen') else 'gear',mt,vs,t,W,g=g,vr=v,mirror=mirror,top=top)
            else: add(pc,'cloth' if mt in('red','linen') else 'gear',mt,v,t,rule(w,v,t),g=g,top=top)
    for nm,mt in (('boot','boot'),('sole','sole')):
        d=np.load(nm+'_lo.npz')
        for sd in (1,-1):
            v=d['v']*[sd,1,1]; t=d['t'] if sd>0 else d['t'][:,::-1]; d_,i_=cKDTree(b['vr'].astype(float)).query(v,k=8); ww=1/(d_+.004)**2; ww/=ww.sum(1,keepdims=True); W=top4(smooth((bW[i_]*ww[...,None]).sum(1),t,v,6)); add('boots','gear',mt,skin(v,W,BM),t,W,vr=v,mirror=sd<0,hirest=nm+'1.npz')
    n=0
    for p in P:
        if 'vr' not in p: p['vr']=unskin(p['vs'],p['W'],BM)
        n+=len(p['t'])
    c={}
    for p in P: c[p['piece']]=c.get(p['piece'],0)+len(p['t'])
    print(c,n); pickle.dump(P,open('rig_parts.pkl','wb'))
