"""The Watcher's own clothes and kit as game meshes in the resting pose -> watcher.json/.bin (tools/build_watcher.gd packs them).
hood (from hood_lo.npz), cape (cloth points for cape_sim.gd), wrap over the face, belt, straps, quiver, trophies."""
import sys,os,json,pickle; os.chdir('F:/Kingdom-Martial-source/work'); sys.path.insert(0,'.')
import numpy as np; from scipy.spatial import cKDTree; from scipy.ndimage import gaussian_filter,gaussian_filter1d; import scipy.sparse as sp; from rigdef import *; from geo import nrm
O='F:/Kingdom-Watcher-source/'; BM=np.load('BM.npy'); d=np.load('body1.npz'); V=d['vs'].astype(float); BW=d['W'].astype(float); I=lambda n:IX[n]
sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def noise(p,fr=9.): return np.sin(p@[fr,fr*.7,fr*1.3]+1)*np.sin(p@[-fr*.8,fr*1.2,fr*.6]+2)+.6*np.sin(p@[fr*2.1,-fr*1.7,fr*1.9])*np.sin(p@[fr*1.6,fr*2.3,-fr*1.1]+4)
def rot(n,W): X=np.einsum('vb,bij->vij',W,BM[:,:3,:3]); return nrm(np.linalg.solve(X,n[...,None])[...,0])
def edges(t): return np.unique(np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1),axis=0,return_counts=True)
def nor(v,t):
    n=np.zeros_like(v); f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); [np.add.at(n,t[:,k],f) for k in range(3)]; return nrm(n)
def bone(**k): w=np.zeros(len(BN)); [w.__setitem__(I(b),x) for b,x in k.items()]; return w/w.sum()
parts=[]     # (surface, v, n, uv, t, W, colour: shadow, dirt, wear, metres to the hem/.2)
def add(s,v,n,uv,t,W,c):
    v,n,t=np.asarray(v,float),np.asarray(n,float),np.asarray(t); W=np.broadcast_to(W,(len(v),len(BN))); c=np.broadcast_to(c,(len(v),4)); f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); b=(f*n[t].mean(1)).sum(1)<0; b=np.full(len(b),b.mean()>.5) if s=='wool_hood' else b; t=t.copy(); t[b]=t[b][:,::-1]; parts.append((s,v,n,np.asarray(uv,float),t,W,c))
def grid(nu,nv): g=np.arange(nu*nv).reshape(nv,nu); q=np.stack([g[:-1,:-1],g[:-1,1:],g[1:,1:],g[1:,:-1]],-1).reshape(-1,4); return np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]])
def sweep(s,P,prof,outd,W,c,closed=False,caps=True,flat=False):
    """prof m x 2 or n x m x 2: (outward, across) in metres round a path"""
    P=np.asarray(P,float); k=len(P); tg=nrm(np.roll(P,-1,0)-np.roll(P,1,0)) if closed else nrm(np.gradient(P,axis=0)); od=np.broadcast_to(outd,P.shape); od=nrm(od-(od*tg).sum(1,keepdims=True)*tg); sd=np.cross(tg,od); pr=np.broadcast_to(prof,(k,)+np.asarray(prof).shape[-2:]); Q=P[:,None]+od[:,None]*pr[...,:1]+sd[:,None]*pr[...,1:]
    W=np.broadcast_to(W,(k,len(BN))); c=np.broadcast_to(c,(k,4))
    if closed: Q=np.concatenate([Q,Q[:1]]); W=np.vstack([W,W[:1]]); c=np.vstack([c,c[:1]])
    m=Q.shape[1]; ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(Q.mean(1),axis=0),axis=1))]; pl=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.concatenate([pr.mean(0),pr.mean(0)[:1]]),axis=0),axis=1))]; ctr=Q.mean(1,keepdims=True)
    if flat:      # hard edges between the sides
        for a in range(m):
            q=np.stack([Q[:,a],Q[:,(a+1)%m]],1); v=q.reshape(-1,3); t=grid(2,len(Q)); n=nor(v,t); o=((v-np.repeat(ctr[:,0],2,0))*n).sum()
            add(s,v,n if o>0 else -n,np.stack(np.broadcast_arrays(pl[[a,a+1]][None],ln[:,None]),-1).reshape(-1,2),t,np.repeat(W,2,0),np.repeat(c,2,0))
    else:
        q=np.concatenate([Q,Q[:,:1]],1); v=q.reshape(-1,3); t=grid(m+1,len(Q)); n=nor(v,t).reshape(len(Q),m+1,3); n[:,0]=n[:,-1]=nrm(n[:,0]+n[:,-1])
        if closed: n[0]=n[-1]=nrm(n[0]+n[-1])
        n=n.reshape(-1,3); n=n if ((v-np.repeat(ctr[:,0],m+1,0))*n).sum()>0 else -n
        add(s,v,n,np.stack(np.broadcast_arrays(pl[None],ln[:,None]),-1).reshape(-1,2),t,np.repeat(W,m+1,0),np.repeat(c,m+1,0))
    if caps and not closed:
        for r,g in((0,-1),(-1,1)):
            v=np.vstack([Q[r],Q[r].mean(0)]); t=np.array([(a,(a+1)%m,m) for a in range(m)]); add(s,v,np.repeat((tg[r]*g)[None],m+1,0),v[:,:2],t,W[r],c[r])
ring=lambda r,m=8,ry=None:(lambda a:np.c_[np.cos(a)*r,np.sin(a)*(ry or r)])(np.arange(m)/m*2*np.pi)
rect=lambda th,w:np.array([[th/2,-w/2],[th/2,w/2],[-th/2,w/2],[-th/2,-w/2]])
def torus(s,c,ax,R,r,W,col,k=28,m=7,sy=1.):
    ax=nrm(np.array(ax,float)); u=nrm(np.cross(ax,[.3,1,.2])); w=np.cross(ax,u); a=np.arange(k)/k*2*np.pi; D=np.outer(np.cos(a),u)*1+np.outer(np.sin(a),w)*sy; sweep(s,c+D*R,ring(r,m),D,W,col,True)
# ================= hood and shoulder cape
L=np.load(O+'hood_lo.npz'); v,n,t,ao=[L[k] for k in('v','n','t','ao')]; v=v.astype(float); n=n.astype(float)
# the brim has sunk: it hangs over the forehead, down to the brows (owner, 2026-12-29)
v0_=v.copy(); fr_=sst(.0,.17,v[:,2])*sst(1.55,1.785,v[:,1])*sst(.135,.05,np.abs(v[:,0])); v[:,1]-=fr_*(.066+.006*np.cos(v[:,0]*38+.6)); v[:,2]-=fr_*.022
n1=nor(v,t); n1*=np.sign((n1*n).sum(1).mean()); k_=np.clip(fr_*6,0,1)[:,None]; n=nrm(n*(1-k_)+n1*k_)
# outwards = away from the axis of head and trunk
ax=np.array([0,0,-.02]); on=v[:,1]>1.60; o_=np.where(on[:,None],v-[0,1.70,0],(v-ax)*[1,.0,1]); n=n if ((n*o_).sum(1)>0).mean()>.5 else -n
e,cn=edges(t); A=sp.coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(len(v),)*2).tocsr(); A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
KB=cKDTree(V); q,i=KB.query(v,k=12); w=1/(q+.01)**2; w/=w.sum(1,keepdims=True); W=(BW[i]*w[...,None]).sum(1)
for k,b in enumerate(BN):
    if b=='Head' or any(s in b for s in('index','middle','ring','pinky','thumb','hand','lowerarm','pelvis','thigh')): W[:,k]=0
    if 'upperarm' in b: W[:,k]*=.62
y=v[:,1]; h=sst(1.50,1.60,y)*(np.hypot(v[:,0],v[:,2])<.24); W[W.sum(1)<1e-6,I('spine_03')]=1; W/=W.sum(1,keepdims=True)
for _ in range(26): W=.5*W+.5*(A@W)
H=np.zeros_like(W); H[:,I('Head')]=sst(1.52,1.60,y); H[:,I('neck_01')]=1-H[:,I('Head')]; W=W*(1-h)[:,None]+H*h[:,None]
for _ in range(4): W=.5*W+.5*(A@W)
W=top4(W); vr=unskin(v,W,BM); nr=rot(n,W)
bd=e[cn==1]; low=v[bd].mean(1)[:,1]<1.36; hem=np.unique(bd[low]); face=np.unique(bd[~low]); dh=cKDTree(v[hem]).query(v)[0]; df=cKDTree(v[face]).query(v)[0]
th=np.arctan2(v[:,0],v[:,2]+.03); R=np.interp(y,[1.1,1.3,1.45,1.52,1.6,1.9],[.38,.34,.24,.15,.14,.14])
dirt=np.clip(.16+.30*noise(v)+.45*np.exp(-dh/.05)+.25*np.exp(-df/.03),0,1); C=np.c_[ao,dirt,np.maximum(np.exp(-df/.008),.55*np.exp(-dh/.01)),np.clip(dh/.2,0,1)]
top=(v[t].mean(1)[:,1]>1.79)     # one clean patch on the crown: small islands get lost when the mesh is simplified far away
def chart(sel,uvf):
    T=t[sel]; 
    if not len(T): return
    a=th[T]; a=np.where(a-a.max(1,keepdims=True)<-np.pi,a+2*np.pi,a); sh=np.round((a-th[T])/(2*np.pi)).astype(int); ids=np.stack([T.ravel(),sh.ravel()],1); uq,inv=np.unique(ids,axis=0,return_inverse=True); inv=inv.reshape(-1,3); j=uq[:,0]; uv=np.c_[(th[j]+2*np.pi*uq[:,1])*R[j],y[j]] if uvf else np.c_[v[j,0]*1.15+.31,v[j,2]*1.15]
    add('wool_hood',vr[j],nr[j],uv,inv,W[j],C[j])
chart(~top,True); chart(top,False)
# the edge of the face opening is rolled over and sewn
from collections import defaultdict
nb=defaultdict(list); [(nb[a].append(b),nb[b].append(a)) for a,b in bd[~low]]; lp=[min(nb)]; seen=set(lp)
while True:
    nx=[b for b in nb[lp[-1]] if b not in seen]
    if not nx: break
    lp.append(nx[0]); seen.add(nx[0])
P=vr[lp]; 
for _ in range(2): P=(np.roll(P,1,0)+2*P+np.roll(P,-1,0))/4
sweep('wool_hood',P,ring(.0034,6,.0085),nr[lp],W[lp],np.c_[np.maximum(ao[lp],.6),np.full(len(lp),.35),np.full(len(lp),.55),np.ones(len(lp))],True); print('hood',len(t),'opening',len(lp))
# ================= the long cloak
b=json.load(open('bundle.json')); oc=b['cape']; assert b['bones']==BN; NC,NR,nu,nv=7,11,72,64; YT,LN=1.445,1.325
def shape(u,t_,folds=True):
    top_=YT-.055*np.abs(u)**2.2; x=u*(.215+.045*sst(0,.35,t_)+.085*t_); z=-np.interp(t_,[0,.10,.30,.45,.65,1],[.198,.212,.226,.234,.262,.292])+.055*np.abs(u)**3*(1-.3*t_)
    if folds:
        ph=u*2*np.pi*3.4+.9*np.sin(u*4.3+.6)+.5*np.sin(u*8.9+2.1)+.35*np.sin(t_*5+u*3); amp=(.55+.45*np.sin(u*3.7+1.2)**2)*(.005+.030*sst(.05,.55,t_)); f=np.sin(ph); z=z-amp*(f+.28*np.sin(2*ph+.6)); x=x+amp*.35*np.cos(ph)
    return np.stack([x,top_-LN*t_,z],-1)
uu,vv_=np.meshgrid(np.linspace(-1,1,nu),np.linspace(0,1,nv)); S=shape(uu,vv_); T=grid(nu,nv); fl=S.reshape(-1,3); n=nor(fl,T); n=n if n[:,2].mean()<0 else -n
cu,cv=np.linspace(-1,1,NC),np.linspace(0,1,NR); a,b_=np.meshgrid(cu,cv); CP=shape(a,b_,False)
fj=np.clip((uu+1)/2*(NC-1),0,NC-1.0001).ravel(); fi=np.clip(vv_*(NR-1),0,NR-1.0001).ravel(); j0,i0=fj.astype(int),fi.astype(int); sm=lambda x:x*x*(3-2*x)*.5+x*.5; a,b_=sm(fj-j0),sm(fi-i0); CB=np.stack([i0*NC+j0,i0*NC+j0+1,(i0+1)*NC+j0,(i0+1)*NC+j0+1],1); CWt=np.stack([(1-a)*(1-b_),a*(1-b_),(1-a)*b_,a*b_],1)
fold=(S[...,2]-shape(uu,vv_,False)[...,2]); shade=np.clip(.80-9*np.clip(fold,-.02,.05),.35,1).ravel(); yy=fl[:,1]
dirt=np.clip(.12+.24*noise(fl,7)+.95*sst(.62,.16,yy)*(.8+.25*noise(fl,5)),0,1); ed=np.minimum((1-np.abs(uu.ravel()))*.30,1); wear=np.exp(-ed/.012)*.6+.25*np.clip(-fold.ravel()/.03,0,1)
cape=dict(v=fl,n=n,uv=np.c_[uu.ravel()*.34,(1-vv_.ravel())*LN],t=T,B=CB,Wt=CWt,c=np.c_[shade,dirt,wear,np.clip((1-vv_.ravel())*LN/.4,0,1)])
rows=[min(r,oc['rows']-1) for r in range(NR)]; cbones=[oc['bones'][r*NC+c] for r in rows for c in range(NC)]; cw=[oc['weights'][r*NC+c] for r in rows for c in range(NC)]
# ================= the cloth over mouth and nose, down into the collar
h=pickle.load(open('../human_dec29/head2.pkl','rb'))['head']['v']; bt=pickle.load(open('../human_dec29/body2.pkl','rb')); nk=bt['bare_neck']['v'] if 'bare_neck' in bt else unskin(V,top4(BW),BM); hv=np.vstack([h,nk[(np.abs(nk[:,0])<.15)]])
na,nr_=96,30; an=np.linspace(-np.pi,np.pi,na+1)[:-1]; front=.5+.5*np.cos(an); ytop=1.602+.072*sst(.30,.97,front)+.004*np.sin(3*an+1); ybot=np.full(na,1.505)-.030*front
tt=np.linspace(0,1,nr_); Y=ytop[None]+(ybot-ytop)[None]*tt[:,None]; cz=np.interp(Y,[1.50,1.56,1.62,1.68],[-.045,-.03,-.005,.0]); ha=np.arctan2(hv[:,0],hv[:,2]-np.interp(hv[:,1],[1.50,1.56,1.62,1.68],[-.045,-.03,-.005,.0])); hr=np.hypot(hv[:,0],hv[:,2]-np.interp(hv[:,1],[1.50,1.56,1.62,1.68],[-.045,-.03,-.005,.0])); K=cKDTree(np.c_[np.sin(ha)*.1,np.cos(ha)*.1,hv[:,1]])
qr=K.query_ball_point(np.c_[np.tile(np.sin(an)*.1,nr_),np.tile(np.cos(an)*.1,nr_),Y.ravel()],.014); rr=np.array([hr[k].max() if len(k) else np.nan for k in qr]).reshape(nr_,na); rr=np.where(np.isnan(rr),np.nanmedian(rr),rr)
f=lambda x:gaussian_filter(x,(2.2,3.0),mode=('nearest','wrap')); rs=np.maximum(f(f(rr)),rr)          # stretched like cloth from nose to cheek
rs=np.maximum(gaussian_filter(rs,(1,1.6),mode=('nearest','wrap')),rr)+.0055
A2=np.broadcast_to(an,(nr_,na)); g=.0032*np.sin(30*tt[:,None]+2.4*np.abs(np.sin(A2*.5+.4))*3+1.3*np.sin(2*A2))*sst(.12,.45,tt)[:,None]+.010*(sst(.55,.80,tt)*sst(1.06,.86,tt))[:,None]*(1+.4*np.sin(26*tt[:,None]+3*A2)); rs=rs+g+.0016*np.sin(9*A2+5*tt[:,None])
P=np.stack([np.sin(A2)*rs,Y,cz+np.cos(A2)*rs],-1); P=np.concatenate([P,P[:,:1]],1); inner=P[:1].copy(); inner[...,[0,2]]*=.955; inner[...,1]-=.004; P=np.concatenate([inner,P]); nn_=nr_+1
v=P.reshape(-1,3); T=grid(na+1,nn_); n=nor(v,T).reshape(nn_,na+1,3); n[:,0]=n[:,-1]=nrm(n[:,0]+n[:,-1]); n=n.reshape(-1,3); n=n if (n*((v-[0,1.6,-.02])*[1,0,1])).sum()>0 else -n
k=sst(1.60,1.52,v[:,1]); W=np.outer(1-k,bone(Head=1))+np.outer(k,bone(neck_01=.7,spine_03=.3)); gg=np.concatenate([g[:1],g]); gg=np.concatenate([gg,gg[:,:1]],1).ravel(); fr=np.concatenate([np.zeros(1),tt]); aa=np.r_[an,np.pi]
mouth=np.exp(-((v[:,0]/.035)**2+((v[:,1]-1.625)/.022)**2))*(v[:,2]>0)          # breath and grime where the mouth is
add('linen_wrap',v,n,np.stack(np.broadcast_arrays(aa[None]*.11,-fr[:,None]*.16),-1).reshape(-1,2),T,W,np.c_[np.clip(.80+22*gg,.35,1),np.clip(.30+.25*noise(v,14)+.5*mouth+.3*k,0,1),np.exp(-np.repeat(fr,na+1)/.03)*.6,np.ones(len(v))]); print('wrap',v.min(0).round(3),v.max(0).round(3))
# ================= belt and what hangs on it: measured from the coat he wears
cj=json.load(open('../classes/coat.json')); cb=open('../classes/coat.bin','rb').read(); G=lambda r,ty:np.frombuffer(cb,ty,r[1],r[0]); s=cj['surfaces']['cloth']; cv_=G(s['v'],'<f4').reshape(-1,3).astype(float); cw_=np.zeros((len(cv_),len(BN))); np.put_along_axis(cw_,G(s['b'],'<i4').reshape(-1,4),G(s['w'],'<f4').reshape(-1,4).astype(float),1); KC=cKDTree(cv_)
def coat_r(a,y,win=.020):
    p=cv_[(np.abs(cv_[:,1]-y)<win)&(np.abs(cv_[:,0])<.36)]; q=np.arctan2(p[:,0],p[:,2]); r=np.hypot(p[:,0],p[:,2]); return np.array([r[np.abs(np.angle(np.exp(1j*(q-x))))<.10].max() for x in np.atleast_1d(a)])
def at(a,y,out=0.): r=coat_r(a,y)[0]+out; return np.array([np.sin(a)*r,y,np.cos(a)*r])
pel=bone(pelvis=.8,spine_01=.2); dark=[.85,.30,.15,1]
def belt(y0,w_,tilt,name,gap=.0045):
    a=np.linspace(0,2*np.pi,96,endpoint=False); r=gaussian_filter1d(np.maximum(coat_r(a,y0,.03),gaussian_filter1d(coat_r(a,y0,.03),3,mode='wrap')),2,mode='wrap')+gap; P=np.c_[np.sin(a)*r,y0+tilt*np.sin(a+.3),np.cos(a)*r]; pr=np.array([[.0024,-w_/2+.002],[.0032,-w_/2+.006],[.0032,w_/2-.006],[.0024,w_/2-.002],[-.002,w_/2],[-.002,-w_/2]]); sweep(name,P,pr,np.c_[np.sin(a),0*a,np.cos(a)],pel,[.9,.25,.12,1],True); return lambda x:np.array([np.interp(x%(2*np.pi),np.r_[a,2*np.pi],np.r_[P[:,j],P[0,j]]) for j in range(3)])
bp=belt(1.045,.046,.0,'leather'); bq=belt(1.004,.026,-.020,'leather',.011)
def buckle(pf,a,h_,w_,s_='steel'):
    c=pf(a); o=nrm(c*[1,0,1]); sd=np.cross([0,1,0],o); k=np.arange(24)/24*2*np.pi; sq=lambda x:np.sign(x)*np.abs(x)**.45; P=c+o*.0065+np.outer(sq(np.cos(k))*w_/2,sd)+np.outer(sq(np.sin(k))*h_/2,[0,1,0]); sweep(s_,P,ring(.0034,7),o,pel,[.9,.4,.3,1],True); sweep(s_,np.array([c+o*.008-sd*w_*.48,c+o*.010,c+o*.0085+sd*w_*.52]),ring(.0024,6),o,pel,[.9,.4,.3,1])
buckle(bp,.02,.062,.046); buckle(bq,-.55,.038,.030)
p0=bp(.16); o=nrm(p0*[1,0,1]); y_=np.linspace(0,1,12); tail=np.array([at(.17+.03*q,1.045-.21*q,.006+.004*np.sin(3*q)) for q in y_]); wt=lambda p,k=8:cw_[KC.query(p,k=k)[1]].mean(0); sweep('leather',tail,rect(.0036,.026),o,np.array([wt(p) for p in tail]),dark,flat=True)      # the belt's loose end
def cord(a,b_,W,r=.0016,sag=.0): q=np.linspace(0,1,9)[:,None]; P=a+(b_-a)*q; P[:,1]-=sag*(4*q*(1-q))[:,0]; sweep('leather',P,ring(r,5),nrm(a*[1,0,1]),W,dark)
def local(a,y,out,lean=0.):
    c=at(a,y,out); o=nrm(c*[1,0,1]); s_=np.cross([0,1,0],o); u=np.array([0,1,0.]); return c,o,np.cos(lean)*s_+np.sin(lean)*u,np.cos(lean)*u-np.sin(lean)*s_
# --- a broken sword, hung by the grip: pommel up, guard, a hand of blade left
a0=-.62; c,o,s_,u=local(a0,.86,.027,.16); Ws=wt(c,30); st=[.92,.35,.35,1]; X=lambda x,y,z=0.:c+s_*x+u*y+o*z
sweep('steel',np.array([X(0,.128),X(0,.134),X(0,.146),X(0,.158),X(0,.164)]),np.stack([ring(r,12,r*.55) for r in(.009,.019,.0235,.019,.008)]),s_*1.,Ws,st)
g=np.linspace(0,1,14); sweep('leather',np.array([X(0,.128-.092*k) for k in g]),np.stack([ring(.0098+.0016*np.sin(k*40),10,.0072+.0012*np.sin(k*40)) for k in g]),s_,Ws,[.8,.5,.4,1])
sweep('steel',np.array([X(-.088,.026),X(-.080,.028),X(-.03,.031),X(0,.032),X(.03,.031),X(.080,.028),X(.088,.026)]),np.stack([rect(.010*k,.013*k) for k in(.9,1.1,.95,1,.95,1.1,.9)]),o,Ws,st,flat=True)
bl=[(.024,.021),(-.02,.0205),(-.07,.020),(-.105,.0195)]; dia=lambda w_:np.array([[w_,0],[0,.0034],[-w_,0],[0,-.0034]]); sweep('steel',np.array([X(0,y) for y,_ in bl]),np.stack([dia(w_) for _,w_ in bl]),s_,Ws,st,caps=False,flat=True)
E_=np.array([X(-.0195,-.105),X(0,-.105,.0034),X(.0195,-.105),X(0,-.105,-.0034),X(.012,-.150,.0004),X(-.004,-.122,.0004)]); 
for f_ in((0,1,5),(1,4,5),(1,2,4),(0,5,3),(3,5,4),(3,4,2)):
    q=E_[list(f_)]; n=np.cross(q[1]-q[0],q[2]-q[0]); n=nrm(n); n=n if n@(q.mean(0)-X(0,-.115))>0 else -n; add('steel',q,np.repeat(n[None],3,0),q[:,:2],np.array([[0,1,2]]),Ws,st)
top_=bp(a0+2*np.pi); cord(top_+nrm(top_*[1,0,1])*.004,X(-.010,.110,.008),np.vstack([np.linspace(1,0,9)[:,None]*pel+np.linspace(0,1,9)[:,None]*Ws]),.0022); torus('leather',X(0,.106),u,.0125,.0026,Ws,dark,18,6)
# --- finger rings of the dead on a thong
for i,(a_,ln) in enumerate(((-.27,.115),(-.215,.150))):
    q0=bq(a_+2*np.pi); o=nrm(q0*[1,0,1]); q1=at(a_,q0[1]-ln,.012); Wr=wt(q1,24); cord(q0+o*.003,q1,np.linspace(1,0,9)[:,None]*pel+np.linspace(0,1,9)[:,None]*Wr)
    for j in range(3): rv=np.random.default_rng(7*i+j); torus('steel' if (i+j)%3 else 'pewter',q1+np.array([.0,.004+.0135*j,0])+o*.002,nrm(rv.normal(size=3)*[1,.5,.6]+o*.4),.0112,.0021+.0006*(j%2),Wr,[.95,.35,.6,1],20,6)
# --- a knight's badge torn off with its cloth
a1=.44; c,o,s_,u=local(a1,.905,.026,-.10); Wb=wt(c,30); m,k=9,14; X=lambda x,y,z=0.:c+s_*x+u*y+o*z; gx,gy=np.meshgrid(np.linspace(-1,1,m),np.linspace(0,1,k)); Q=np.array([X(a*.036*(1+.10*b),.085-.185*b,.004*np.sin(a*4+b*5)+.004*b) for a,b in zip(gx.ravel(),gy.ravel())]); T=grid(m,k); n=nor(Q,T); n=n if (n@o).mean()>0 else -n
add('cloth_token',Q,n,np.c_[gx.ravel()*.036,(1-gy.ravel())*.185],T,Wb,np.c_[np.full(m*k,.85),np.clip(.25+.5*gy.ravel()+.2*noise(Q,30),0,1),np.full(m*k,.2),np.clip((1-gy.ravel())*.185/.2,0,1)])
r_=np.array([.0001,.006,.0105,.017,.0185,.0185]); z_=np.array([.0065,.006,.0045,.0045,.003,0]); sweep('pewter',np.array([X(0,.010,.012+z) for z in z_[::-1]]),np.stack([ring(r,20) for r in r_[::-1]]),s_,Wb,[.9,.45,.5,1],caps=False); q0=bp(a1); cord(q0+nrm(q0*[1,0,1])*.004,X(-.02,.080,.003),Wb*.5+pel*.5,.0018); cord(q0+nrm(q0*[1,0,1])*.004,X(.02,.080,.003),Wb*.5+pel*.5,.0018)
# --- quiver behind the right hip, four arrows
c,o,s_,u=local(-1.86,.985,.046,.0); d_=nrm(np.array([.10,1,-.24])); Wq=pel; st=[.92,.35,.35,1]; g=[(-.30,.030),(-.292,.034),(-.10,.037),(.12,.041),(.150,.0425),(.151,.038),(.10,.036)]; sweep('leather',np.array([c+d_*y for y,_ in g]),np.stack([ring(r,14,r*.86) for _,r in g]),o,Wq,[.8,.4,.2,1],caps=False)
for y in(-.20,.10): sweep('leather',np.array([c+d_*(y-.011),c+d_*(y+.011)]),ring(.0415 if y>0 else .0385,14,.036 if y>0 else .0335),o,Wq,dark)
sweep('leather',np.array([c+d_*.10,c+d_*.101]),ring(.036,14,.031),o,Wq,[.2,.6,0,1])
r=np.random.default_rng(4)
for k in range(7):
    e1=o*r.uniform(-.022,.022)+np.cross(d_,o)*r.uniform(-.022,.022); a_=c+e1+d_*.02; b2=c+e1*1.5+d_*r.uniform(.245,.30); dd=nrm(b2-a_); sweep('horn',np.array([a_,b2]),ring(.0036,6),o,Wq,[.8,.3,.2,1]); f0=r.uniform(0,2)
    for j in range(3):
        w1=np.cross(dd,o); f_=np.cos(f0+j*2.094)*o+np.sin(f0+j*2.094)*w1; q=np.array([b2-dd*.012,b2-dd*.016+f_*.013,b2-dd*.062+f_*.010,b2-dd*.075]); n=np.repeat(np.cross(dd,f_)[None],4,0); add('feather',q,n,np.array([[0,0],[.2,1],[.8,1],[1,0]])*.05,np.array([[0,1,2],[0,2,3]]),Wq,[.85,.3,.3,1])
# ================= gloves: his own hands in dark leather, and a wool sleeve down over the wrist
hd_=[bt[k] for k in('bare_wrists','bare_hands')]; gv=np.vstack([h['v'] for h in hd_]).astype(float); gn=nrm(np.vstack([h['n'] for h in hd_]).astype(float)); gu=np.vstack([h['uv'] for h in hd_]).astype(float); gt=np.vstack([hd_[0]['t'],hd_[1]['t']+len(hd_[0]['v'])]); gb=np.vstack([h['b'] for h in hd_]); gw=np.vstack([h['w'] for h in hd_]).astype(float)
gW=np.zeros((len(gv),len(BN))); np.add.at(gW,(np.repeat(np.arange(len(gv)),gb.shape[1]),gb.ravel().astype(int)),gw.ravel()); gW/=gW.sum(1,keepdims=True)
_,wi,wb=np.unique((gv/2e-5).round().astype(int),axis=0,return_index=True,return_inverse=True); wb=wb.ravel(); m_=len(wi); wn=np.zeros((m_,3)); np.add.at(wn,wb,gn); wn=nrm(wn); wv=gv[wi]; wt_=wb[gt]
e,_c=edges(wt_); e=e[e[:,0]!=e[:,1]]; A=sp.coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(m_,)*2).tocsr(); A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
g_=wv.copy()
for _ in range(5): g_=.5*g_+.5*(A@g_)          # leather bridges nails, knuckles and veins
lift=((g_-wv)*wn).sum(1); lift=np.clip(lift,0,.0016)+.0013+.0005*np.clip(noise(wv,60),-1,1); lift=np.maximum(lift,.0009); g_=wv+wn*lift[:,None]
gn2=nor(g_,wt_); gn2*=np.sign((gn2*wn).sum()); gn2=nrm(gn2+.35*wn); ax_=np.abs(wv[:,0]); crease=np.clip(noise(wv,95),-1,1)
gc=np.c_[np.clip(.88+.10*crease,.4,1),np.clip(.22+.18*noise(wv,24),0,1),np.clip(.10+.35*sst(.90,.965,ax_)+.18*np.clip(crease,0,1),0,1),np.ones(m_)]
add('gloves',g_[wb],gn2[wb],gu*.55,gt,gW,gc[wb]); print('gloves',len(gt))
KW=cKDTree(gv); ba=np.concatenate([bt['bare_forearms']['v'],gv])
for sd in(1,-1):
    xs=np.linspace(.668,.775,30); arm=ba[ba[:,0]*sd>0]; q_=(xs-.668)/(.775-.668); m=40; an_=np.arange(m)/m*2*np.pi; P=[]; pr=[]
    for x,q in zip(xs,q_):
        s_=arm[np.abs(arm[:,0]*sd-x)<.012]; s_=s_[s_[:,2]<.02] if x>.76 else s_; c_=(s_.min(0)+s_.max(0))/2; P.append([x*sd,c_[1],c_[2]]); a_=np.arctan2(s_[:,2]-c_[2],s_[:,1]-c_[1]); r_=np.hypot(s_[:,2]-c_[2],s_[:,1]-c_[1])
        pr.append([r_[np.abs(np.angle(np.exp(1j*(a_-b))))<.35].max() if (np.abs(np.angle(np.exp(1j*(a_-b))))<.35).any() else r_.max() for b in an_])
    P=np.array(P); P[:,1:]=gaussian_filter1d(P[:,1:],3,axis=0); R_=gaussian_filter(np.array(pr),(2.5,2),mode=('nearest','wrap')); fold_=(.0024*np.sin(q_[:,None]*24+1.6*np.sin(an_+sd)+.8*np.sin(2*an_+1))+.0014*np.sin(q_[:,None]*41+2*np.cos(an_)))*sst(.05,.35,q_)[:,None]*sst(1.05,.86,q_)[:,None]
    R_=R_+.0055+.0035*sst(.45,1.,q_)[:,None]+fold_; X_=np.repeat(P[:,None],m,1); X_[...,1]+=np.cos(an_)*R_; X_[...,2]+=np.sin(an_)*R_; X_[...,0]+=sd*q_[:,None]*(.004*np.sin(2*an_+1)+.003*np.sin(3*an_))
    inn=X_[-1:].copy(); inn2=X_[-5:-4].copy(); cc=P[-1]
    for k_,f_ in((inn,.94),(inn2,.90)): k_[...,1:]=cc[1:]+(k_[...,1:]-cc[1:])*f_
    X_=np.concatenate([X_,inn,inn2]); X_=np.concatenate([X_,X_[:,:1]],1); sv=X_.reshape(-1,3); T=grid(m+1,len(X_)); n=nor(sv,T).reshape(len(X_),m+1,3); n[:,0]=n[:,-1]=nrm(n[:,0]+n[:,-1]); n=n.reshape(-1,3); cn=np.repeat(P[np.minimum(np.arange(len(X_)),len(P)-1)],m+1,0); n=n if ((sv-cn)*n)[:(m+1)*28].sum()>0 else -n
    dq,iq=KW.query(sv,k=16); w_=1/(dq+.006)**2; w_/=w_.sum(1,keepdims=True); sW=(gW[iq]*w_[...,None]).sum(1)
    for k_,b_ in enumerate(BN):
        if any(f in b_ for f in('index','middle','ring','pinky','thumb')): sW[:,k_]=0
    sW/=sW.sum(1,keepdims=True); qq=np.repeat(np.r_[q_,1,.9],m+1); aa_=np.tile(np.r_[an_,2*np.pi],len(X_)); inside=np.repeat(np.r_[np.zeros(30),.4,1.],m+1); ff=np.concatenate([fold_,np.zeros((2,m))]); ff=np.concatenate([ff,ff[:,:1]],1).ravel()
    add('sleeve_wool',sv,n,np.c_[aa_*.034,qq*.107],T,top4(sW),np.c_[np.clip(.80+60*ff-.55*inside,.15,1),np.clip(.30+.3*noise(sv,30)+.45*sst(.6,1,qq),0,1),np.exp(-(1-qq)/.05)*.6,np.ones(len(sv))])
# ================= out
out=open(O+'watcher.bin','wb'); off=0; J=dict(bones=BN,surfaces={})
def put(a,ty):
    global off
    b=np.ascontiguousarray(a,dtype={'f':'<f4','i':'<i4'}[ty]).tobytes(); out.write(b); r=[off,len(b)//4]; off+=len(b); return r
for m in dict.fromkeys(p[0] for p in parts):
    q=[p for p in parts if p[0]==m]; o=0; T=[]
    for p in q: T.append(p[4]+o); o+=len(p[1])
    W=np.vstack([p[5] for p in q]); i4=np.argsort(-W,1)[:,:4]; w4=np.take_along_axis(W,i4,1); w4/=w4.sum(1,keepdims=True); T=np.vstack(T); v=np.vstack([p[1] for p in q]); J['surfaces'][m]=dict(v=put(v,'f'),n=put(np.vstack([p[2] for p in q]),'f'),uv=put(np.vstack([p[3] for p in q]),'f'),t=put(T[:,::-1],'i'),b=put(i4,'i'),w=put(w4,'f'),c=put(np.clip(np.vstack([p[6] for p in q]),0,1),'f')); print(m,len(T),'nan',np.isnan(v).sum())
f=np.cross(cape['v'][cape['t'][:,1]]-cape['v'][cape['t'][:,0]],cape['v'][cape['t'][:,2]]-cape['v'][cape['t'][:,0]]); t=cape['t'].copy(); bad=(f*cape['n'][t].mean(1)).sum(1)<0; t[bad]=t[bad][:,::-1]
J['cape']=dict(cols=NC,rows=NR,points=CP.reshape(-1,3).round(5).tolist(),aim=CP.reshape(-1,3).round(5).tolist(),bones=cbones,weights=cw,v=put(cape['v'],'f'),n=put(cape['n'],'f'),uv=put(cape['uv'],'f'),t=put(t[:,::-1],'i'),b=put(cape['B'],'i'),w=put(cape['Wt'],'f'),c=put(np.clip(cape['c'],0,1),'f')); print('cape',len(t)); json.dump(J,open(O+'watcher.json','w'))
