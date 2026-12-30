"""The Mystic's hood, cut like a real one: a rectangle of wool folded over the head and sewn up the back, its lower edge sewn to the
habit's neckline. Longer than the head needs, so it sags over its own seam and folds on the shoulders. Blender: hood.py -- up|down
Pattern coordinates kept per point: h = 0 at the neck seam .. 1 at the crown, d = 0 at the face edge .. 1 at the back seam."""
import sys,os; os.chdir('F:/Kingdom-Martial-source/work'); sys.path.insert(0,'.')
from cloth import *
from mathutils.kdtree import KDTree
which=argv()[0]; O='../classes/'; E=lambda k,x:float(os.environ.get(k,x)); L,D=E('L',.50),E('D',.375); NH,ND=int(E('NH',60)),int(E('ND',46))
sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
R=np.load(O+'robe_hi.npz'); rv=R['v']; B=np.load('body1.npz')
def ring(d):      # where it is sewn on: round the neck, lower in front
    p=np.pi*d; x=E('RX',.112)*np.sin(p); z=np.where(p<np.pi/2,-.022+E('RF',.112)*np.cos(p),-.022+E('RB',.116)*np.cos(p)); y=np.empty(len(d)); top=rv[(rv[:,1]>1.36)&(np.abs(rv[:,0])<.2)]
    for i in range(len(d)): r=np.hypot(top[:,0]-x[i],top[:,2]-z[i]); y[i]=np.median(np.sort(top[r<.014,1])[-8:]) if (r<.014).sum()>3 else np.nan
    g=np.isfinite(y); y=np.interp(d,d[g],y[g]); k=np.ones(5)/5; y=np.convolve(np.pad(y,2,'edge'),k,'valid'); return np.c_[x,y+.004,z]
dd=np.linspace(0,1,ND); hh=np.linspace(0,1,NH); RG=ring(dd); print('seam',RG[0].round(3),RG[ND//2].round(3),RG[-1].round(3),'length',np.linalg.norm(np.diff(RG,axis=0),axis=1).sum().round(3))
W=np.interp(dd,[0,.12,.3,.5,.7,.86,.95,1],[E('W0',.066),.108,.146,.158,.150,.112,.064,0]); CY=np.interp(dd,[0,.3,.7,1],[E('FY',1.822),E('CM',1.862),E('CM',1.862)-.002,1.80]); CZ=np.interp(dd,[0,.5,1],[E('FZ',.182),.012,-.165])
def side(sg):
    H,_=np.meshgrid(hh,dd,indexing='ij'); q=sst(0,.24,H); x=RG[None,:,0]*(1-q)+W[None]*q; t=np.clip((H-.45)/.55,0,1); x=x*np.sqrt(np.maximum(1-t**2.6,0)); y=RG[None,:,1]+(CY[None]-RG[None,:,1])*np.clip(H*1.0,0,1)**.92*(1-0*H); y=y-.0*H; z=RG[None,:,2]*(1-sst(0,.75,H))+CZ[None]*sst(0,.75,H); x=x*(1-E('WN',0)*np.exp(-((H-.38)/.16)**2)*sst(.5,0,dd)[None]); z=z-E('ZD',0)*np.exp(-((H-.66)/.17)**2)*sst(.45,0,dd)[None]; 
    # cut too long on purpose: just above its seam the cloth rolls outward and hangs over it, more in some places than others
    b=np.exp(-((H-.13)/.075)**2); dv=dd[None]; m=(sst(.02,.16,dv))*(1+E('BV',.35)*np.sin(dv*19+sg*1.1+E('SEED',4))*np.sin(dv*11+2.)); rx,rz=RG[None,:,0],RG[None,:,2]+.022; rr=np.hypot(rx,rz)+1e-6
    x=x+E('BO',0)*b*m*rx/rr; z=z+E('BO',0)*b*m*rz/rr; y=y-E('BD',0)*b*m
    return np.stack([sg*x,y,z],-1)
# points: left and right panels share the crown (h=1) and the back seam (d=1)
idx=np.zeros((2,NH,ND),int); v=[];hd=[];n=0; REF=E('REF',0)>0
if REF: sys.path.insert(0,'../classes'); from refcut import surface
P=[surface(RG,hh,dd,s_) for s_ in(1,-1)] if REF else [side(1),side(-1)]
for s in(0,1):
    for i in range(NH):
        for j in range(ND):
            if s==1 and (i==NH-1 or j==ND-1 or (j==0 and hh[i]<=E('V',.11))): idx[s,i,j]=idx[0,i,j]; continue
            idx[s,i,j]=n; n+=1; v.append(P[s][i,j]); hd.append((hh[i],dd[j],1-2*s))
v=np.array(v); hd=np.array(hd); q=np.vstack([(np.stack([idx[s][:-1,:-1],idx[s][:-1,1:],idx[s][1:,1:],idx[s][1:,:-1]],-1).reshape(-1,4))[:,::(1 if s==0 else -1)] for s in(0,1)])
v0_ref=v.copy()
rng=np.random.default_rng(int(E('SEED',4))); asy=E('ASY',.35); ns=lambda p,f,s:np.sin(p@(np.array([1.,.6,1.3])*f)+s)*np.sin(p@(np.array([-.7,1.2,.5])*f)+2*s)
mid=hd[:,0]*(1-hd[:,0])*4; va=np.c_[np.abs(v[:,0]),v[:,1:]]; NZ=lambda f,s:(1-asy)*ns(va,f,s)+asy*ns(v,f,s); v=v+(np.stack([NZ(38,1)*np.sign(v[:,0]),NZ(33,2.2),NZ(41,3.1)],1)*E('NA',.0045)+rng.normal(0,E('NA',.0045)*.13,v.shape))*mid[:,None]
v[(hd[:,1]==1)|(hd[:,0]==1)|((hd[:,1]==0)&(hd[:,0]<=E('V',.11))),0]*=.1
rest=np.c_[hd[:,2]*.0012*(hd[:,0]<1)*(hd[:,1]<1),hd[:,0]*L+1.,-hd[:,1]*D]
rest[:,1]*=1; rest[:,2]*=1+.05*(1-hd[:,0])*0
if REF: rest=v0_ref.copy()
seam=hd[:,0]==0; edge=(hd[:,1]==0)&(hd[:,0]>E('V',.11))
def run(v0,target,pin,frames,colls,cf=(1,14),mass=.10,bend=None,seed=0):
    clear(); o=from_faces('hood',G2B(v0),q)
    for c in colls: c()
    sc=bpy.context.scene; sc.frame_start=1; sc.frame_end=frames
    o.shape_key_add(name='Basis'); k=o.shape_key_add(name='rest'); k.data.foreach_set('co',np.asarray(G2B(rest),np.float32).ravel()); k.value=0
    if target is not None: c=o.shape_key_add(name='t'); c.data.foreach_set('co',np.asarray(G2B(target),np.float32).ravel()); c.value=0; c.keyframe_insert('value',frame=cf[0]); c.value=1; c.keyframe_insert('value',frame=cf[1])
    m=o.modifiers.new('cl','CLOTH'); s=m.settings; s.quality=int(E('Q',8)); s.mass=mass; s.tension_stiffness=20; s.compression_stiffness=20; s.shear_stiffness=6; s.bending_model='ANGULAR'; s.bending_stiffness=bend or E('B',.8); s.tension_damping=s.compression_damping=s.shear_damping=6; s.bending_damping=.5; s.air_damping=2
    gz=sst(0,.10,hd[:,0])*sst(.85,.45,hd[:,0])*(.35+.65*sst(.05,.25,hd[:,1])); g2=o.vertex_groups.new(name='grow'); [g2.add([i],float(w_),'REPLACE') for i,w_ in enumerate(gz) if w_>0]; s.vertex_group_shrink='grow'; s.shrink_min=0; s.shrink_max=-E('G',.2)
    g=o.vertex_groups.new(name='pin'); [g.add([i],float(w),'REPLACE') for i,w in enumerate(pin) if w>0]; s.vertex_group_mass='pin'; s.pin_stiffness=4
    c=m.collision_settings; c.collision_quality=3; c.distance_min=.004; c.use_self_collision=True; c.self_distance_min=.0045; c.self_friction=8; m.point_cache.frame_start=1; m.point_cache.frame_end=frames
    for f in range(1,frames+1): sc.frame_set(f)
    return B2G(verts(o,True))
qq=R['q'][(rv[:,1]>1.20)[R['q']].all(1)]; HC=np.load(O+'head_col.npz')
robe=lambda:collider('robe',rv,qq,.004); head=lambda:collider('head',HC['v'],HC['t'],E('HC',.012))
def torso():      # neck and shoulders without the head, for laying it back
    T=tris(B['li'],B['ls'],B['lt']); V=B['vs'].astype(float); collider('torso',V,T[(V[T][:,:,1]<1.585).all(1)],.006)
pin=np.where(seam,1.,0.); up_pin=np.maximum(pin,np.where(edge&(hd[:,0]>.30),E('PE',.05),0)); up_pin=np.maximum(up_pin,E('PC',.02)*sst(.8,1,hd[:,0])*(sst(.02,.3,hd[:,1]) if REF else 1))
up_pin=np.maximum(up_pin,E('PA',0)*sst(.30,.75,hd[:,0])*(.35+.65*sst(.2,.8,hd[:,1])))      # wool stands by itself a little, most at the back of the crown
up_pin=np.maximum(up_pin,E('PK',0)*sst(.62,.85,hd[:,0])*sst(.35,.7,hd[:,1]))      # the sewn corner behind the crown keeps its shape
if which=='up': w=run(v,None,up_pin,int(E('F',46)),[body_collider,robe,head])
else:
    u=np.load(O+'hood_up'+os.environ.get('TAG','')+'_hi.npz')['v']; h=hd[:,0]; th=2.75*sst(.04,.62,h); py,pz=1.535,-.075; y,z=u[:,1]-py,u[:,2]-pz; t=u.copy(); t[:,1]=py+y*np.cos(th)+z*np.sin(th)*1.; t[:,2]=pz+z*np.cos(th)-y*np.sin(th); t[:,0]*=1+.25*sst(0,.4,h)
    s1=run(u,t,np.maximum(pin,.30*sst(.25,.7,h)),26,[robe,torso],(1,20)); print('laid back',s1.min(0).round(3),s1.max(0).round(3)); w=run(s1,None,pin,int(E('F',44)),[robe,torso])
al=np.unique(np.sort(np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]),1),axis=0); free=~(seam|edge)
ek=np.where((hd[:,1]==0)&(hd[:,0]>0))[0]; ek=np.r_[ek[hd[ek,2]>0][np.argsort(hd[ek[hd[ek,2]>0],0])],ek[hd[ek,2]<0][np.argsort(-hd[ek[hd[ek,2]<0],0])]]; m0=(hd[ek,0]>E('V',.11)-.03)
for it in range(6): e_=w[ek]; w[ek]=np.where(m0[:,None],.5*e_+.25*(np.roll(e_,1,0)+np.roll(e_,-1,0)),e_)      # an even face edge
for it in range(2):
    a=np.zeros_like(w); c=np.zeros(len(w)); np.add.at(a,al[:,0],w[al[:,1]]); np.add.at(a,al[:,1],w[al[:,0]]); np.add.at(c,al.ravel(),1); w=w+(free*.35)[:,None]*(a/c[:,None]-w)
e=np.sort(np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]),1); u_,c_=np.unique(e,axis=0,return_counts=True)
print('nan',np.isnan(w).sum(),w.min(0).round(3),w.max(0).round(3)); np.savez(O+f'hood_{which}{os.environ.get("TAG","")}_hi.npz',v=w,q=q,v0=hd,bd=u_[c_==1])
