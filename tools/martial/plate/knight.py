import sys; sys.path[:0]=['.','plate']
from shape import *; import shape
from scipy.ndimage import map_coordinates as mc
C_=np.load('plate/clothes.npz'); bootv=C_['v'][C_['k']=='boots']
def tube(C,ax,ref,P,ts,wid=.025,n=49,slim=lambda t:1.):
    old=shape.V; shape.V=P; th,R=reach(C,ax,ref,np.ones(len(P),bool),ts,n,wid); shape.V=old; R=R*np.array([slim(t) for t in ts])[:,None]; s2=nrm(np.cross(ax,ref))
    def f(t,a,off=0.):
        t,a=np.broadcast_arrays(np.asarray(t,float),np.asarray(a,float)); z=t.ndim==0; t,a=np.atleast_1d(t),np.atleast_1d(a); aw=(a+np.pi)%(2*np.pi)-np.pi; o=np.argsort(ts); r=mc(R,[np.interp(t,np.array(ts)[o],np.arange(len(ts))[o]),(aw+np.pi)/(2*np.pi)*(n-1)],order=1)+off; c=np.stack([C(x) for x in t.ravel()]).reshape(t.shape+(3,)); p=c+(np.cos(a)*r)[...,None]*ref+(np.sin(a)*r)[...,None]*s2; return p[0] if z else p
    return f
_tor=torso
def torso(y,a,off=0.):       # a narrower waist and ribs than the body's
    y,a=np.broadcast_arrays(np.asarray(y,float),np.asarray(a,float)); p=np.array(_tor(y,a,0.)); k=np.interp(y,[.84,.93,1.00,1.07,1.15,1.25,1.34,1.42],[.93,.92,.885,.855,.865,.90,.95,1.]); d=np.stack([np.sin(a),0*a,np.cos(a)],-1); c=np.stack([0*y,y,cz(y)],-1); rr=np.sqrt(((p-c)**2).sum(-1)); return c+d*(rr*k+off)[...,None]
UV=lambda nv,nu:np.meshgrid(np.linspace(0,1,nv),np.linspace(0,1,nu),indexing='ij')
nearW=None
from scipy.spatial import cKDTree
KB=cKDTree(V)
def soft(k=8):
    p=PL[-1]; d,i=KB.query(p['v'],k=k); w=1/(d+.004)**2; w/=w.sum(1,keepdims=True); p['W']=(Wb[i]*w[...,None]).sum(1)
C3=wt(spine_03=1); C32=wt(spine_03=.6,spine_02=.4); PEL=wt(pelvis=1)
from scipy.ndimage import gaussian_filter as GF
def sheet(*a,**k): pass
def out(f,x0,x1,nv,a0,a1,nu,off,close=False,**k):
    v,u=UV(nv,nu); x=x0+(x1-x0)*v; a=a0+(a1-a0)*u; o=off(v,u,a) if callable(off) else off; P=f(x,a,o); d=np.cross(P[1,nu//2]-P[0,nu//2],P[0,nu//2+1]-P[0,nu//2]); c=P.mean((0,1)) if close else f(np.array((x0+x1)/2),np.array(0.),-.2); 
    if (np.cross(P[0,nu//2+1]-P[0,nu//2],P[1,nu//2]-P[0,nu//2])@(P[0,nu//2]-(P[0].mean(0) if close else f(np.array(x0),np.array(0.),-.5*0-10*0)*0+f(np.array(x0),np.array(np.pi),0)*.5+f(np.array(x0),np.array(0.),0)*.5)))<0: P=P[:,::-1]
    return grid(P,close=close,**k)
def cup(c,axd,side,r,rng,flare,W,item,trim=.010,nv=13,nu=25,keel=.10,tag='cup'):
    """half a ball looking along axd, wider along side, with an edge that flares"""
    axd=nrm(np.asarray(axd,float)); side=nrm(np.asarray(side,float)); oth=np.cross(axd,side); v,u=UV(nv,nu); q=(1-v)*rng; a=2*np.pi*u; R=1+flare*np.clip(q/rng-.72,0,1)*3.5; R=R+keel*np.exp(-(np.sin(a)/.18)**2)*np.sin(np.clip(q/rng,0,1)*np.pi)
    d=np.cos(q)[...,None]*axd*r[0]+(np.sin(q)*np.cos(a)*R*r[1])[...,None]*side+(np.sin(q)*np.sin(a)*R*r[2])[...,None]*oth; P=c+d
    if np.cross(P[0,1]-P[0,0],P[1,0]-P[0,0])@(P[0,0]-c)<0: P=P[:,::-1]
    return grid(P,W=W,trim=trim,edges='v',close=True,item=item,tag=tag)

E_=dict(tm='same',lift=.0022,trim=.007)          # a narrow rolled edge, the same steel
def face(P,o_):                                    # turn a sheet so that it looks along o_
    m,n=P.shape[0]//2,P.shape[1]//2; return P[:,::-1] if np.cross(P[m,n+1]-P[m,n],P[m+1,n]-P[m,n])@np.asarray(o_,float)<0 else P
wrap=lambda a:(a+np.pi)%(2*np.pi)-np.pi
# ================= chest: a mail shirt with a smooth round breastplate over it
HIPW=lambda v,k=.78:(lambda q,l:(lambda W:W)(np.stack([np.where(np.arange(len(BN))==IX['pelvis'],1-a,0)+np.where(np.arange(len(BN))==IX['thigh_l'],a*b,0)+np.where(np.arange(len(BN))==IX['thigh_r'],a*(1-b),0) for a,b in zip(q,l)])))((1-ss(.80,.95,v[:,1]))*k,ss(-.055,.055,v[:,0]))
v,u=UV(20,49); a=-np.pi+2*np.pi*u; y=.96+(1.475-.96)*v; grid(torso(y,a,-.022*ss(1.37,1.45,y)*np.exp(-((np.abs(a)-1.0)/.45)**2)+.011-.013*ss(.99,1.04,y)*(1-ss(1.28,1.36,y))),mat='mail',W=C3,edges='',close=True,tag='mail'); soft()
v,u=UV(11,97); a=-np.pi+2*np.pi*u; y=.760+(.985-.760)*v; q=torso(np.maximum(y,.87),a,.014+.030*(1-v)**.55+.006*np.sin(a*9)*(1-v)); y=y+(v==0)*np.where(np.arange(97)%4<2,.012,-.004)[None,:]; q[...,1]=y; grid(q,mat='mail',W=PEL,edges='',close=True,tag='mail'); PL[-1]['W']=HIPW(PL[-1]['v'])
from quick import vn
nb_=vn(V,T); rn_=np.hypot(V[:,0]/.074,(V[:,2]+.010)/.080); keep=(V[:,1]>1.27)&(V[:,1]<1.54)&(Wb[:,IX['Head']]<.3)&(np.abs(V[:,0])<.30)&((rn_>1)|(V[:,1]<1.47)); tk=T[keep[T].all(1)]; ix_=np.unique(tk); inv=np.full(len(V),-1); inv[ix_]=np.arange(len(ix_)); vm=V[ix_]+nb_[ix_]*(.0085-.020*ss(1.42,1.33,V[ix_,1])-.013*ss(.18,.27,np.abs(V[ix_,0])))[:,None]; an=np.arctan2(vm[:,2]+.04,vm[:,1]-1.36); 
seam=(np.ptp(an[inv[tk]],axis=1)<2)
PL.append(dict(v=vm,n=nb_[ix_],uv=np.c_[vm[:,0],an*.12]+2,t=inv[tk][seam],W=Wb[ix_],mat='mail',item='chest',size=(.5,.5),trim=0,edges='',tm='brass',tag='mail',surf=None))
KV_=cKDTree(V)
def clear(q,pts,nrm_,gap,times=5,reach=.045):
    """moves points out until they lie `gap` outside a surface given by points and normals"""
    sh=q.shape; q=q.reshape(-1,3).copy(); t=cKDTree(pts) if pts is not V else KV_
    for _ in range(times):
        d,i=t.query(q,k=4); s_=((q[:,None]-pts[i])*nrm_[i]).sum(2); near=d[:,0]<reach; m_=nrm_[i].mean(1); m_/=np.linalg.norm(m_,axis=1,keepdims=True)+1e-9; q+=m_*(np.maximum(gap-s_.min(1),0)*near)[:,None]
    return q.reshape(sh)
def neckline(v,f,W,item='chest'):
    """trims the neck opening of a mail shirt to a clean oval and sews a leather edge round it; moves the points of v"""
    k=np.round(v/1e-4).astype(np.int64); _,inv=np.unique(k,axis=0,return_inverse=True); inv=inv.ravel(); t=inv[f]; e=np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); ue,c=np.unique(e,axis=0,return_counts=True); rim=np.isin(inv,np.unique(ue[c==1])); r=np.hypot(v[:,0]/.074,(v[:,2]+.010)/.080); m=rim&(r<1.75)&(v[:,1]>1.38)
    a=np.arctan2(v[m,0]/.074,(v[m,2]+.010)/.080); R=1.10; m2=~m&(r<R)&(v[:,1]>1.38); v[m2,0]*=R/r[m2]; v[m2,2]=-.010+(v[m2,2]+.010)*R/r[m2]; v[m,0]=np.sin(a)*.074*R; v[m,2]=-.010+np.cos(a)*.080*R; o=np.argsort(a); A=np.linspace(-np.pi,np.pi,65); y=np.interp(A,a[o],v[m,1][o],period=2*np.pi); y=GF(np.r_[y[:-1],y[:-1],y[:-1]],3.)[64:129]; v[m,1]=np.interp(a,A,y)
    hi_n=v[:,1]>1.40; v[hi_n]=clear(v[hi_n],V,nb_,.0065);
    c=np.stack([np.sin(A)*.074*R,y,-.010+np.cos(A)*.080*R],-1); c=clear(c,V,nb_,.0070); c=np.stack([GF(np.r_[c[:-1,j],c[:-1,j],c[:-1,j]],1.5)[64:129] for j in range(3)],1); tg=nrm(np.gradient(c,axis=0)); tg[0]=tg[-1]=nrm(c[1]-c[-2]); up=nrm(np.array([0,1.,0])-tg*tg[:,1:2]); sd=np.cross(tg,up); ph=np.linspace(0,2*np.pi,9); P=c[None]+.0050*(np.cos(ph)[:,None,None]*up[None]*1.25+np.sin(ph)[:,None,None]*sd[None])
    if np.cross(P[0,1]-P[0,0],P[1,0]-P[0,0])@(P[0,0]-c[0])<0: P=P[:,::-1]
    grid(P,mat='leather',W=C3,edges='',trim=0,item=item,tag='bind'); q=PL[-1]; d,i=cKDTree(v).query(q['v'],k=6); w=1/(d+.004)**2; w/=w.sum(1,keepdims=True); q['W']=(W[i]*w[...,None]).sum(1)
    # the quilted collar worn inside it: covers the root of the neck
    sel=(V[:,1]>1.47)&(V[:,1]<1.60)&(np.abs(V[:,0])<.085)&(V[:,2]<.075); zc=lambda y:np.interp(y,[1.48,1.53,1.58],[-.018,-.012,-.004]); nk=tube(lambda y:np.array([0,y,zc(y)]),Y,Z,V[sel],np.linspace(1.49,1.575,10),.010,49)
    v,u=UV(11,65); a=A[None,:]+0*v; b0=c*[.93,1,1]-[0,.010,0]; b0[:,2]=-.010+(b0[:,2]+.010)*.93; b0[:,1]+=.012*ss(.2,-.6,np.cos(A)); yt=1.536-.006*np.cos(A); y_=b0[:,1]+(yt-b0[:,1])*v; q_=nk(np.clip(y_,1.49,1.575),a,.0040); r1=np.hypot(q_[...,0],q_[...,2]-zc(y_)); r0=np.hypot(b0[:,0],b0[:,2]-zc(b0[:,1]))[None,:]; r_=np.maximum(r0+(r1[-1:]-r0)*np.minimum(v*1.25,1)**.8,np.where(y_>1.50,r1,0)); P=np.stack([np.sin(a)*r_,y_,zc(y_)+np.cos(a)*r_],-1); P=clear(P,V,nb_,.0045); P[:,-1]=P[:,0]
    if np.cross(P[5,33]-P[5,32],P[6,32]-P[5,32])@Z<0: P=P[:,::-1]
    grid(P,mat='cloth',W=C3,edges='',trim=0,item=item,tag='quilt',close=True,th=.003); soft(6)
neckline(PL[-1]['v'],PL[-1]['t'],PL[-1]['W'])
def shellplate(a0,a1,back,nu=41,nv=30):
    v,u=UV(nv,nu); m=np.pi if back else 0; s_=(u-.5)*2; bot=1.068-(.012*np.exp(-(s_/.5)**2)); top=(1.440 if back else 1.425)-.030*(1-np.abs(s_)**2)*(0 if back else 1)+.018*np.abs(s_); y=bot+(top-bot)*v
    half=np.interp(y,[1.06,1.14,1.24,1.32,1.38,1.45],[1.50,1.50,1.40,1.12,.92,.84] if not back else [1.52,1.52,1.42,1.22,1.05,.95]); a=m+s_*half; h=np.clip((y-1.06)/.38,0,1)
    if back: off=.016+.008*np.sin(h*np.pi)
    else: off=.014+.036*np.sin(np.clip(h*1.02,0,1)*np.pi)**.85*np.exp(-(np.abs(a)/1.05)**3)+.006*np.exp(-(a/.10)**2)*np.sin(h*np.pi)
    return grid(torso(y,a,off),W=C3,edges='uvUV',th=.004,tag='back' if back else 'breast',**E_)
s=shellplate(0,0,False); sb=shellplate(0,0,True)
for p in PL:                                      # the mail that the plates always cover is left out, so it cannot come through them
    if p['mat']=='mail':
        q=p['v']; w_=wrap(np.arctan2(q[:,0],q[:,2]-cz(q[:,1]))); H_=lambda b:np.interp(q[:,1],[1.06,1.14,1.24,1.32,1.38,1.45],[1.52,1.52,1.42,1.22,1.05,.95] if b else [1.50,1.50,1.40,1.12,.92,.84])
        in_=(q[:,1]>1.085)&(((np.abs(w_)<H_(0)+.05)&(q[:,1]<1.420))|((np.abs(wrap(w_-np.pi))<H_(1)-.12)&(q[:,1]<1.42))); p['t']=p['t'][~in_[p['t']].all(1)]
studs(s,[(x,.965) for x in np.linspace(.06,.94,13)]+[(x,y) for x in(.035,.965) for y in(.12,.26,.40,.54,.68,.82)],.0048,C3,'chest')
for sg in(-1,1):                                  # leather straps over the shoulders and under the arms
    O,no=s[0],s[1]; Ob=sb[0]; j=int(round((.5+sg*.40)*(O.shape[1]-1))); jb=int(round((.5-sg*.40)*(Ob.shape[1]-1))); p0,p1=O[-3,j],Ob[-3,jb]
    t=np.linspace(0,1,13); x=p0[0]+(p1[0]-p0[0])*t; z=p0[2]+(p1[2]-p0[2])*t; 
    KT0=V[(V[:,1]>1.36)&(np.abs(V[:,0])<.26)]; kt=cKDTree(KT0[:,[0,2]]); yb=np.array([KT0[i,1].max() if len(i) else 1.40 for i in kt.query_ball_point(np.c_[x,z],.022)]); from scipy.ndimage import gaussian_filter1d as g1
    yy=np.maximum(g1(yb+.0135,1.2),p0[1]+(p1[1]-p0[1])*t+.004); cen=np.c_[x,yy,z]; P=np.stack([cen+[w_,0,0] for w_ in np.linspace(-.016,.016,4)],1); grid(face(P,[0,1,0]),mat='leather',W=C3,trim=0,edges='',tag='strap')
# two waist plates
for k,(y0,y1,o,W) in enumerate([(1.028,1.095,.013,wt(spine_02=.8,spine_01=.2)),(.985,1.050,.015,wt(spine_01=.7,pelvis=.3))]):
    v,u=UV(6,49); a=-np.pi+2*np.pi*u; y=y0+(y1-y0)*v; grid(torso(y,a,o+.007*(1-v)**2),W=W,edges='v',close=True,tag='band',**E_)
# the knight's belt, low on the hips: a leather band set with square bronze plaques
bt=lambda a,yy,o:torso(.925+yy-.016*np.cos(a),a,o); PB=wt(pelvis=1)
v,u=UV(4,65); a=-np.pi+2*np.pi*u; grid(bt(a,.040*v-.020,.032),mat='leather',W=PB,trim=0,edges='',close=True,tag='belt')
nq=22
for i in range(nq):
    ac=2*np.pi*i/nq; big=i==0; v,u=UV(5,5); w_=.150 if not big else .200; h_=.020 if not big else .026; a=ac+(u-.5)*2*w_*.80; q=bt(a,(v*2-1)*h_,.037+(.007 if not big else .010)*np.clip(1-np.maximum(np.abs(u*2-1),np.abs(v*2-1))**2,0,1)); d_=torso(.925,ac,.2)-torso(.925,ac,0.); grid(face(q,d_),mat='brass',W=PB,trim=.0055,edges='uvUV',lift=.0022,tm='same',tag='plaque'); stud(bt(np.array(ac),0.,.043 if not big else .049),d_,.0075 if not big else .011,PB,'chest')
# ---- the left arm: mail sleeve, closed upper and lower arm plates, a small round elbow
first=len(PL); ax=V[np.array([any(s in BN[k] for s in('upperarm_l','lowerarm_l','hand_l','clavicle_l')) for k in w3])]
xs=np.linspace(.20,.74,28); armf=tube(lambda x:np.array([x,1.441,-.067]),X,Y,ax,xs,slim=lambda x:np.interp(x,[.20,.32,.45,.56,.66,.74],[.92,.88,.90,.86,.92,1.])); UA=wt(upperarm_l=1); LA=wt(lowerarm_l=1)
out(armf,.170,.565,24,-np.pi,np.pi,29,.006,True,mat='mail',W=UA,edges='',tag='mail'); soft()
out(armf,.300,.432,12,-2.35,2.35,33,lambda v,u,a:.012+.003*np.exp(-(a/.16)**2)+.003*np.abs(v*2-1)**4,W=UA,tag='rere',**E_)
s=out(armf,.512,.712,18,-np.pi,np.pi,37,lambda v,u,a:.009+.004*(1-v)**2+.004*np.clip(v-.85,0,1)*6+.003*np.exp(-(a/.16)**2),True,W=LA,edges='vV',tag='vam',**E_); studs(s,[(.93,y) for y in(.2,.8)],.0045,LA,'chest','steel')
E=wt(lowerarm_l=.5,upperarm_l=.5); c=np.array([.470,1.444,-.066])
cup(c+[0,0,.004],[0,.25,-1],[1,0,0],(.060,.056,.058),1.50,.05,E,'chest',trim=.007,keel=.05); PL[-1]['tm']='same'
v,u=UV(7,25); a=2*np.pi*u; r_=.031*(1-v)+.004; P=np.stack([c[0]+np.cos(a)*r_,c[1]+.057+.007*v,c[2]-.020+np.sin(a)*r_],-1); grid(face(P,[0,1,0]),W=E,edges='v',close=True,tag='disc',**E_)
for x_ in(.335,.400): out(armf,x_,x_+.016,3,2.2,2*np.pi-2.2,9,.012,mat='leather',W=UA,trim=0,edges='',tag='strap')
mirror(first)
# ================= shoulders: a plain round cap and three narrow lames that follow the arm
first=len(PL); c=np.array([.205,1.425,-.062])
def dome(x0,x1,off,phi,W,nv=13,nu=33,tag='lame',**k):
    v,u=UV(nv,nu); f=(u-.5)*2*phi; x_=x0+(x1-x0)*v; t=np.clip((x_-.215)/.150,-1,1); r=.088*np.sqrt(np.clip(1-np.where(t<0,.55,.24)*t*t,0,1))+off; P=np.stack([x_+.006*np.cos(f)*v,c[1]+np.cos(f)*r,c[2]+np.sin(f)*r*1.10],-1); e=dict(E_); e.update(k); return grid(face(P,[0,1,0]),W=W,item='shoulders',th=.004,tag=tag,edges='uvUV',**e)
A_=lambda k:wt(upperarm_l=k,clavicle_l=1-k)
s3=dome(.312,.352,.010,1.75,A_(1.),7,31); s2=dome(.282,.324,.0135,1.80,A_(.86),7,31); s1=dome(.250,.294,.017,1.85,A_(.72),7,33); s0=dome(.138,.262,.0215,1.85,A_(.55),19,37,tag='cap')
for s in(s0,s1,s2,s3): studs(s,[(.06,.62 if s is s0 else .5),(.94,.62 if s is s0 else .5)],.0045,UA,'shoulders','steel')
dc=np.array([.170,1.368,.092]); v,u=UV(9,29); a=2*np.pi*u; r_=.043*(1-v)+.0015; P=np.stack([dc[0]+np.cos(a)*r_,dc[1]+np.sin(a)*r_,dc[2]+.013*(1-(1-v)**2)],-1); DW=wt(spine_03=.45,clavicle_l=.35,upperarm_l=.20); grid(face(P,Z),W=DW,edges='v',close=True,item='shoulders',tag='disc',**E_); stud(dc+[0,0,.013],Z,.009,DW,'shoulders','brass')
mirror(first)
# ================= helm: a great helm of about 1350: tapering crown with a small flat top, one long sight, a riveted cross
HD=wt(Head=1); BROW,TOP=1.716,1.856
def shell(y,a,off=0.,keel=1.):
    t=np.clip((y-BROW)/(TOP-BROW),0,1); d=np.clip((BROW-y)/.2,0,1.2); k=np.where(y>BROW,1-.33*t**1.6,1+.075*d); f=np.cos(a); w=wrap(a); kz=.016*np.exp(-(w/.20)**2)*(1-.55*t)*keel; return np.stack([np.sin(a)*(.1035*k+off),y,.004-.010*t+f*(np.where(f>0,.133,.119)*k+off)+kz],-1)
edge=lambda b:1.548-.040*np.exp(-(b/.62)**2)-.010*np.exp(-(b/.16)**2)-.006*ss(1.6,3.1,b)+.026*np.exp(-((b-2.2)/.42)**2)+.012*ss(2.2,3.0,b)      # cut higher behind, clear of the shoulders
v,u=UV(20,73); a=-np.pi+2*np.pi*u; b=np.abs(a); hi=1.7225-.0155*ss(.085,.115,b)*ss(1.16,1.12,b); y=edge(b)+(hi-edge(b))*v; low_s=grid(shell(y,a),W=HD,edges='v',close=True,item='helm',th=.004,tag='ghelm',**E_)
v,u=UV(12,49); a=-np.pi+2*np.pi*u; y=1.7165+(TOP-1.7165)*v; cr=grid(shell(y,a,.0045*(1-v)**.5),W=HD,edges='v',close=True,item='helm',tag='skull',**(E_|dict(trim=.006)))
v,u=UV(6,49); a=-np.pi+2*np.pi*u; q=shell(np.full_like(v,TOP),a,.0015); cc=np.array([0,TOP,-.004]); q=cc+(q-cc)*(1-v)[...,None]; q[...,1]=TOP+.0035+.009*(1-(1-v)**2); grid(q,W=HD,edges='v',close=True,item='helm',tag='top',**(E_|dict(trim=.006)))
v,u=UV(4,61); a=(u-.5)*2*1.28; grid(face(shell(1.690+.045*v,a,-.010),Z),mat='dark',W=HD,edges='',item='helm',tag='dark')
bar=dict(mat='steel',W=HD,item='helm',tm='same',trim=.0035,lift=.0014,edges='uvUV',th=.0025)
# the cross: a strap down the ridge that opens at the foot, and one above and one below the sight
v,u=UV(26,9); y=edge(np.array(0.))+.006+(TOP-.012-edge(np.array(0.))-.006)*v; w_=.013+.019*np.exp(-((y-edge(np.array(0.))-.006)/.020)**2)+.010*np.exp(-((y-TOP+.012)/.016)**2); xx=(u-.5)*2*w_; a=np.arcsin(np.clip(xx/.1035,-1,1)); grid(face(shell(y,a,.0062),Z),tag='cross',**bar)
for y0,y1,A in((1.7255,1.7435,1.30),(1.687,1.7045,1.30)):
    v,u=UV(5,49); a=(u-.5)*2*A; fl=1+.75*np.exp(-((np.abs(a)-A)/.07)**2); ym=(y0+y1)/2; grid(face(shell(ym+(v-.5)*(y1-y0)*fl,a,.0052),Z),tag='cross',**bar)
R_=lambda y,a,r=.0046,m='steel':stud(shell(np.array(y),np.array(a),.0055),[np.sin(a),0,np.cos(a)],r,HD,'helm',m)
for y in(1.545,1.590,1.635,1.675,1.775,1.815): R_(y,0.,.0050)
for sg in(-1,1):
    for A in(.42,.80,1.24): R_(1.7345,sg*A); R_(1.6957,sg*A)
for i in range(9): R_(1.729,1.62+(2*np.pi-3.24)*i/8,.0045,'steel')
for i in range(12): R_(TOP-.010,2*np.pi*(i+.5)/12,.0040,'steel')
for sg in(-1,1):
    for y in(1.580,1.640,1.690): R_(y,sg*1.62,.0045,'steel')
# the collar: from the helm's lower edge over the shoulders
KA=np.vstack([p['v'] for p in PL if p['item']=='chest' and p['tag'] in('mail','bind','strap','quilt') and p['v'][:,1].max()>1.40]); KA=KA[(KA[:,1]>1.30)&(np.abs(KA[:,0])<.30)]; ka=cKDTree(KA[:,[0,2]])
v,u=UV(17,73); a=-np.pi+2*np.pi*u; b=np.abs(a); f=np.cos(a); ta=1-v; y_top=np.full_like(b,1.600); T_=shell(y_top,a,-.016,0.); rx=.142; rf=.160; rb=.158; B_=np.stack([np.sin(a)*rx,0*a,-.022+f*np.where(f>0,rf,rb)],-1); q=T_+(B_-T_)*(ss(.16,1.,ta)*.35+.65*np.clip((ta-.16)/.84,0,1))[...,None]
ht=np.array([KA[i,1].max() if len(i) else np.nan for i in ka.query_ball_point(q[...,[0,2]].reshape(-1,2),.018)]).reshape(v.shape); hang=1.600-.215*ta-.020*np.clip(f,0,1)*ta; hh=np.where(np.isfinite(ht),ht+.0085,-9); yq=np.maximum(hang,np.where(ta>.25,hh,-9)); yq=np.minimum(yq,y_top); yq=GF(np.c_[yq[:,:-1],yq[:,:-1],yq[:,:-1]],(1.1,1.6))[:,72:145]; yq=np.where(ta>.25,np.maximum(yq,np.minimum(hh-.0035,y_top)),yq); k=ss(.0,.10,ta); q[...,1]=y_top*(1-k)+yq*k; q[...,1]+=.0045*np.sin(a*13+1)*ta**2+(v==0)*np.where(np.arange(73)%4<2,.005,-.002)[None,:]; q[:,-1]=q[:,0]
tr_=torso(np.clip(q[...,1],1.30,1.50),a,0.); tr_=np.hypot(tr_[...,0],tr_[...,2]-cz(q[...,1])); r_now=np.hypot(q[...,0],q[...,2]-cz(q[...,1])); need=tr_+np.where(f>0,.056+.010*np.exp(-(a/.45)**2),.046); w_c=np.abs(f)**.7*ss(1.50,1.45,q[...,1]); up_=np.maximum(need-r_now,0)*w_c; up_=GF(np.c_[up_[:,:-1],up_[:,:-1],up_[:,:-1]],(1.,1.4))[:,72:145]; q[...,0]+=np.sin(a)*up_; q[...,2]+=f*up_
print('hem',[(round(float(a[0,j]),2),q[0,j].round(3).tolist()) for j in range(28,46,2)])
bv_=np.vstack([p['v'] for p in PL if p['item']=='chest' and p['tag'] in('bind','mail')]); bv_=bv_[(bv_[:,1]>1.46)&(np.hypot(bv_[:,0],bv_[:,2]+.02)<.17)]; i_=T_[...,1]>0; o_=(v<.72); q[o_]=clear(q[o_],bv_,nb_[KV_.query(bv_)[1]],.0085,4,.030); q[:,-1]=q[:,0]
P=q[::1]; grid(P,mat='mail',W=HD,edges='',close=True,item='helm',tag='mail'); p=PL[-1]; yy=p['v'][:,1]; r2=np.hypot(p['v'][:,0],p['v'][:,2]); hdw=ss(1.470,1.545,yy); nk=(1-hdw)*ss(1.42,1.52,yy)*.7; sd=np.clip(ss(.13,.24,np.abs(p['v'][:,0])),0,1)*.45*(1-hdw); W_=np.zeros((len(yy),len(BN))); W_[:,IX['Head']]=hdw; W_[:,IX['neck_01']]=nk; W_[:,IX['clavicle_l']]=sd*(p['v'][:,0]>0); W_[:,IX['clavicle_r']]=sd*(p['v'][:,0]<0); W_[:,IX['spine_03']]=np.clip(1-hdw-nk-sd,0,1); W_=W_/W_.sum(1,keepdims=True); d_,i_=KB.query(p['v'],k=14); w_=1/(d_+.01)**2; w_/=w_.sum(1,keepdims=True); S_=(Wb[i_]*w_[...,None]).sum(1); S_[:,[k for k,n in enumerate(BN) if 'arm' in n]]=0; S_+=1e-6*p['W']; S_/=S_.sum(1,keepdims=True); m_=(ss(.070,.115,np.abs(p['v'][:,0]))*(1-hdw))[:,None]; p['W']=W_*(1-m_)+S_*m_
# ================= legs: mail breeches, long smooth thigh plates, round knees, closed greaves
first=len(PL); isl=np.array([any(s in BN[k] for s in('thigh_l','calf_l','foot_l')) for k in w3]); LV=V[isl&(V[:,0]>.002)]; ob=np.load('../rig/armor_leather_boots.Mesh.v.npy').reshape(-1,3); ob=ob[(ob[:,0]>0)&(ob[:,1]>.14)]; print('boot cuffs',ob.min(0),ob.max(0)); LG=np.vstack([LV,bootv[(bootv[:,0]>0)&(bootv[:,1]<.165)],ob[ob[:,1]<.165]])
lc=lambda y:np.array([np.interp(y,[.1,.53,.75,.93],[.095,.089,.092,.092]),y,np.interp(y,[.104,.35,.53,.93],[-.036,-.018,.0,.006])])
yt=np.linspace(.45,.90,24); thf=tube(lc,Y,Z,LV,yt,slim=lambda y:np.interp(y,[.45,.55,.70,.90],[.90,.90,.875,.92])); yc=np.linspace(.13,.56,24); caf=tube(lc,Y,Z,LG,yc,slim=lambda y:np.interp(y,[.13,.18,.24,.32,.45,.56],[1.,1.,.96,.90,.875,.90])); TH=wt(thigh_l=1); CA=wt(calf_l=1); KN=wt(thigh_l=.5,calf_l=.5); K=dict(item='legs')
out(thf,.44,.885,22,-np.pi,np.pi,33,.005,True,mat='mail',W=TH,edges='',tag='mail',**K); soft(); w_=PL[-1]['W']; w_[:,IX['thigh_l']]+=w_[:,IX['thigh_r']]; w_[:,IX['thigh_r']]=0      # never pulled by the other leg
out(caf,.350,.500,9,-np.pi,np.pi,33,.005,True,mat='mail',W=CA,edges='',tag='mail',**K); soft()
s=out(thf,.590,.785,20,-1.95,1.95,35,lambda v,u,a:.012+.006*np.exp(-(a/.14)**2)+.003*np.sin(v*np.pi)+.003*(1-v)**3,W=wt(thigh_l=.96,pelvis=.04),tag='cuisse',**E_,**K); studs(s,[(.05,.25),(.05,.7),(.95,.25),(.95,.7)],.0045,TH,'legs','steel')
c=np.array([.090,.532,.020]); cup(c,[0,.03,1],[0,1,0],(.082,.068,.069),1.50,.04,KN,'legs',.007,17,33,.06,'knee'); PL[-1]['tm']='same'
for y0,y1,W in((.572,.612,wt(thigh_l=.80,calf_l=.20)),(.452,.492,wt(thigh_l=.20,calf_l=.80))): out(thf if y0>.5 else caf,y0,y1,6,-1.55,1.55,29,lambda v,u,a:.016+.007*np.exp(-(a/.16)**2),W=W,tag='klame',**E_,**K)
v,u=UV(7,29); a=2*np.pi*u; r_=(.036*(1-v)+.004)*(1+.16*np.cos(a-np.pi)); P=np.stack([c[0]+.067+.006*v,c[1]+np.sin(a)*r_,c[2]-.020+np.cos(a)*r_],-1); grid(face(P,X),W=KN,edges='v',close=True,tag='disc',**E_,**K); stud(c+np.array([.075,0,-.020]),[1,0,0],.006,KN,'legs','brass')
s=out(caf,.140,.462,26,-np.pi,np.pi,41,lambda v,u,a:.011+.004*ss(.35,.8,v)*ss(2.2,1.2,np.abs(wrap(a)))+.007*np.exp(-(a/.13)**2)+.010*(1-v)**4+.003*v**5,True,W=CA,edges='vV',tag='greave',**E_,**K); studs(s,[(.80,y) for y in(.15,.5,.85)],.0045,CA,'legs','steel')
for y_ in(.655,.755): out(thf,y_,y_+.018,3,1.8,2*np.pi-1.8,11,.012,mat='leather',W=TH,trim=0,edges='',tag='strap',**K)
mirror(first)
v,u=UV(9,49); a=-np.pi+2*np.pi*u; y=.845+.16*v; grid(torso(y,a,.004),mat='mail',W=PEL,edges='',close=True,item='legs',tag='mail'); soft()
HID=((V[:,1]<1.545)&(V[:,1]>.16)&(np.abs(V[:,0])<.70)); np.savez('plate/seen_body.npz',v=V,t=T[~HID[T].any(1)])
def show(PL,name,k):
    from quick import clay; from PIL import Image
    MC={'steel':(.62,.64,.68),'brass':(.72,.52,.25),'mail':(.38,.39,.42),'leather':(.40,.25,.15),'dark':(.03,.03,.03),'cloth':(.36,.09,.07),'suede':(.42,.24,.14)}; o=0; v=[V];t=[T];col=[np.full((len(V),3),.55)]; o=len(V)
    for p in PL:
        e=np.where((p['uv'][:,0]<0),9,np.minimum.reduce([np.where(np.array(c in p['edges']),d,9) for c,d in zip('uUvV',(p['uv'][:,0],p['size'][0]-p['uv'][:,0],p['uv'][:,1],p['size'][1]-p['uv'][:,1]))])) if p['trim'] else np.full(len(p['v']),9.); cc=np.where((e<p['trim'])[:,None],MC['brass'],MC[p['mat']]); v.append(p['v']);t.append(p['t']+o);col.append(cc);o+=len(p['v'])
    v=np.vstack(v);t=np.vstack(t);col=np.vstack(col); bare=t.max(1)<len(V); t=t[~bare|(~HID[np.minimum(t,len(V)-1)].any(1))]
    from rigdef import skin,game_mats,I as INF
    Wa=np.vstack([Wb]+[p['W'] for p in PL]); Wa=Wa/Wa.sum(1,keepdims=True); M=game_mats(k); q=skin(v,Wa,M)
    z=float(q[:,1].min()); hd=q[Wa[:,IX['Head']]>.9].mean(0)
    Image.fromarray(np.hstack([clay(q,t,y,np.array([q[:,0].mean(),z+.95,0]),470,W=460,H=930,col=col) for y in(0,40,90,180)])).save(f'r/{name}{k}.png'); Image.fromarray(np.hstack([clay(q,t,y,hd-[0,.12,0],1000,W=600,H=600,col=col) for y in(0,40,90)])).save(f'r/{name}_top{k}.png')
if __name__=='__main__':
    import pickle; pickle.dump([{k:x for k,x in p.items() if k not in('surf','of')}|{'of':next((i for i,z in enumerate(PL) if z is p.get('of')),-1)} for p in PL],open('plate/pl.pkl','wb'))
    from collections import Counter; c=Counter()
    for p in PL: c[p['item']]+=len(p['t'])
    print(len(PL),dict(c),'bad',sum(~np.isfinite(p['v']).all() for p in PL))
    show(PL,'plate',int(sys.argv[1]) if len(sys.argv)>1 else 0)
