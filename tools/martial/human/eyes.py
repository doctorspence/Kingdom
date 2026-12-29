"""Eyeballs with a cornea, the shade under the lids, the wet line, the lashes; and their pictures. -> eyes2.pkl, tex/martial_eye.png, tex/martial_lashes.png"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np,pickle,cv2; from PIL import Image
from scan import *; from headshape import sst
H='../human_dec29/'; Z=pickle.load(open(H+'head2.pkl','rb')); X,F,D=Z['X'],Z['F'],Z['D']; z=np.load('ict.npz'); uv,qt=z['uv'],z['qt']; N=vn(X,TE); KX=cKDTree(X)
IR,RC=.00615,.0084      # iris radius, cornea radius
out={}
def quadt(q): t=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); return t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
def outward(v,t,n): f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); return t if (f*n[t].mean(1)).sum()>0 else t[:,::-1]
# ---- the ball
def ball():
    vs=[];ns=[];ts=[];uv_=[];o=0; R=ER0-.0001; thI=np.arcsin(IR/R); th=np.r_[np.linspace(0,thI,8),np.linspace(thI,1.45,11)[1:]]; ph=np.linspace(0,2*np.pi,33); m=len(th)
    for s in(1,-1):
        d=np.stack([np.outer(np.sin(th),np.cos(ph)),np.outer(np.sin(th),np.sin(ph)),np.outer(np.cos(th),np.ones(33))],-1); rho=R*np.sin(th); cz=R*np.cos(thI)-np.sqrt(RC**2-IR**2); zc=cz+np.sqrt(np.maximum(RC**2-rho**2,0)); k=sst(IR*1.10,IR*.80,rho); p=d*R; p[...,2]+=((zc-p[...,2].mean(1))*k*.75)[:,None]
        I=np.arange(m*33).reshape(m,33); q=np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,4); v=(EYE0*[s,1,1]+p).reshape(-1,3); vs.append(v); ns.append(d.reshape(-1,3)); uv_.append(d[...,:2].reshape(-1,2)*.5+.5); ts.append(outward(v,quadt(q),d.reshape(-1,3))+o); o+=m*33
    v=np.vstack(vs); side=(v[:,0]>0)*1.; near=np.where((np.linalg.norm(X-EYE0,axis=1)<.0195)&(X[:,2]>.075))[0]; es={}
    for k in D:
        if k in('lidU','lidL','aE','bag','eW','eT','mO','tuck') or k[:3]=='who': continue
        a=D[k][near].mean(0)
        if np.abs(a).max()>1e-4: es[k]=np.where(v[:,:1]>0,1,-1)*np.array([[1,0,0]])*a[0]+np.array([[0,a[1],a[2]]])
    bulge=max((np.linalg.norm(v-EYE0*np.c_[np.sign(v[:,0]),np.ones(len(v)),np.ones(len(v))],axis=1)).max()-R,0); print('cornea stands out mm',bulge*1000,'eye moves with',list(es))
    out['eyes']=dict(mat='eye',v=v,n=np.vstack(ns),tan=np.tile([1.,0,0,1],(len(v),1)),uv=np.vstack(uv_),t=np.vstack(ts),c=np.c_[side,side*0,side*0,side*0+1],shapes=es)
ball()
def fol(p,k=4,e=.0006): d,i=KX.query(p,k=k); w=1/(d+e)**2; return i,w/w.sum(1,keepdims=True)
def piece(a,b):
    q=Q_[a:b]; t=qt[a:b]; key=np.stack([q.ravel(),t.ravel()],1); k,inv=np.unique(key,axis=0,return_inverse=True); return F[k[:,0]],uv[k[:,1]],inv.reshape(q.shape),k[:,0]
def both(name,L,R_,mat):
    vs=[];us=[];ts=[];o=0
    for a,b in(L,R_): v,u,q,_=piece(a,b); vs.append(v); us.append(u%1); ts.append(quadt(q)+o); o+=len(v)
    v,u,t=np.vstack(vs),np.vstack(us),np.vstack(ts); c=EYE0*np.c_[np.sign(v[:,0]),np.ones(len(v)),np.ones(len(v))]; n=vn(v,t); 
    if (n*(v-c)).sum()<0: t=t[:,::-1]; n=-n
    out[name]=dict(mat=mat,v=v,n=n,uv=u,t=t,follow=fol(v)); print(name,'x',v[:,0].min(),v[:,0].max(),len(v),len(t)); return out[name]
tear=both('tear',(24692,24855),(24855,25018),'tear'); occ=both('lidshade',(25048,25176),(25176,25304),'lidshade'); occ['v']=occ['v']+occ['n']*.00012
# ---- lashes: three layers above, three below, on the scan model's strips
vs=[];us=[];ts=[];ns=[];fi=[];fw=[];cs=[];o=0
for base in(25304,25844):
    for i in range(6):
        v,u,q,_=piece(base+i*90,base+i*90+90); c=EYE0*[np.sign(v[:,0].mean()),1,1]; r=np.linalg.norm(v-c,axis=1); u=(u-u.min(0))/np.ptp(u,0); g=[np.corrcoef(u[:,k],r)[0,1] for k in(0,1)]; k=int(np.argmax(np.abs(g))); t_=u[:,k] if g[k]>0 else 1-u[:,k]; s=u[:,1-k]; up=i<3
        root=np.array([np.where((np.abs(s-x)<1e-3)&(t_<.02))[0][0] for x in s]); L=.88 if up else .62; v=v[root]+(v-v[root])*L; a,w=fol(v[root]); fi.append(a); fw.append(w)
        n=np.tile([0,.55,.83],(len(v),1)); vs.append(v); ns.append(n); ts.append(quadt(q)+o); o+=len(v); us.append(np.c_[(s*.88+.04+.035*i)%1.0001 if 1 else s,(0 if up else .5)+(.5 if 1 else 0)*(1-t_)*.98+.01]); cs.append(np.c_[np.full((len(v),3),.75),np.ones(len(v))])
out['lashes']=dict(mat='lashes',v=np.vstack(vs),n=np.vstack(ns),uv=np.vstack(us),t=np.vstack(ts),c=np.vstack(cs),follow=(np.vstack(fi),np.vstack(fw))); print('lash tris',len(out['lashes']['t']))
pickle.dump(out,open(H+'eyes2.pkl','wb'))
# ---- pictures: iris and white
r=np.random.default_rng(11)
def ring(n,k,seed): a=np.random.default_rng(seed).standard_normal(k); x=np.arange(n)/n*k; from scipy.ndimage import map_coordinates as mc; return mc(a,[x],order=3,mode='grid-wrap')
nt,nr=4096,512; rr=np.linspace(0,1,nr)[:,None]; T_=np.arange(nt)[None]
def fib(k,seed,warp): 
    a=ring(nt,k,seed); w=ring(nt,14,seed+50)*warp; idx=(T_+w[None]*rr*nt/60).astype(int)%nt; return a[idx]
f=np.zeros((nr,nt)); 
for k,a,s,wp in((60,.5,1,1.2),(130,.8,2,.9),(260,.9,3,.7),(520,.6,4,.5)): b=fib(k,s,wp); f+=a*(1-np.abs(b))*(.75+.25*np.sin(rr*7+ring(nt,30,s+9)[None]*2))
f=(f-f.min())/np.ptp(f); f=f**1.5
pup=.33; col_=.50+.035*ring(nt,46,21)[None]; inner=sst(col_+.02,col_-.02,rr); v=.30+.75*f; v=np.where(inner>.5,v*(.72+.25*np.sin((rr-pup)*90+ring(nt,90,5)[None])*.4),v); v+=.38*np.exp(-((rr-col_)/.035)**2)*(.5+.8*f)
for i in range(46):   # crypts
    t0=r.integers(nt); r0=r.uniform(.50,.70); dt=((T_-t0+nt/2)%nt-nt/2)/nt*2*np.pi*r0; q=np.exp(-((dt/r.uniform(.012,.03))**2+((rr-r0)/r.uniform(.03,.075))**2)**1.5); v*=1-.55*q
for i in range(7): r0=r.uniform(.72,.93); t0=r.uniform(0,1); a=np.clip(np.cos((T_/nt-t0)*2*np.pi)*1.6-.3,0,1); v*=1-.16*a*np.exp(-((rr-r0)/.012)**2)
v*=sst(1.03,.84,rr)*.75+.25; amber=np.exp(-((rr-.45)/.11)**2)*(.6+.5*f); 
S=512; g_=(np.arange(S)+.5)/S*2-1; xx,yy=np.meshgrid(g_,g_); R2=np.hypot(xx,yy); th=(np.arctan2(yy,xx)/(2*np.pi))%1; mx=(th*nt).astype(np.float32); my=np.clip(R2*(nr-1),0,nr-1).astype(np.float32); get=lambda a:cv2.remap(np.hstack([a,a[:,:8]]).astype(np.float32),mx,my,cv2.INTER_LINEAR)
iris=np.dstack([np.clip(get(v)*.62,0,1),np.clip(get(np.broadcast_to(amber,v.shape)),0,1),np.clip(get(f),0,1)]); iris=cv2.GaussianBlur(iris,(0,0),.7)
wc=np.ones((S*2,S*2,3))*np.array([.800,.745,.700]); g2=(np.arange(S*2)+.5)/S-1; X2,Y2=np.meshgrid(g2,g2); RR=np.hypot(X2,Y2); wc=wc*(1-sst(.45,.95,RR)[...,None]*(1-np.array([.93,.74,.68]))); vein=np.zeros((S*2,S*2),np.float32)
def walk(x,y,a,w,d=0):
    n_=r.integers(40,110)
    for i in range(n_):
        a+=r.normal(0,.16); x2,y2=x+np.cos(a)*5,y+np.sin(a)*5
        if np.hypot(x2/S-1,y2/S-1)<.44: return
        cv2.line(vein,(int(x*8),int(y*8)),(int(x2*8),int(y2*8)),float(min(w,1)),max(1,int(round(w*1.6))),cv2.LINE_AA,3); x,y=x2,y2; w*=.985
        if r.random()<.05 and d<3: walk(x,y,a+r.choice([-1,1])*r.uniform(.4,.9),w*.65,d+1)
for i in range(34):
    s=r.choice([-1,1]); y0=r.normal(0,.35); walk(S*(1+s*.97*np.cos(y0)),S*(1+.97*np.sin(y0)),(np.pi if s>0 else 0)+r.normal(0,.35),r.uniform(.35,1.))
vein=cv2.GaussianBlur(vein,(0,0),1.0)+.6*cv2.GaussianBlur(vein,(0,0),4); bl=cv2.GaussianBlur(r.standard_normal((S*2,S*2)),(0,0),40); bl/=bl.std(); wc*=(1+.025*bl[...,None]); wc=wc*(1-np.clip(vein,0,1)[...,None]*.42*(1-np.array([.92,.42,.38])))
im=np.zeros((S,S*2,3)); im[:,:S]=iris; im[:,S:]=cv2.resize(wc,(S,S),interpolation=cv2.INTER_AREA); Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save(H+'tex/martial_eye.png')
# lashes: single hairs gathered in little tufts; above on top, below underneath. root at the bottom of each half
W_,H_=2048,512; a=np.zeros((H_,W_),np.float32)
def lash(x,y0,h,lean,bend,w):
    t=np.linspace(0,1,16); px=x+lean*t*h+bend*t*t*h; py=y0-t*h
    for i in range(15): cv2.line(a,(int(px[i]*16),int(py[i]*16)),(int(px[i+1]*16),int(py[i+1]*16)),1.,max(1,int(round(w*(1-t[i])**.7))),cv2.LINE_AA,4)
for half,n_,hh_,w in((0,120,.95,8),(1,64,.62,5)):
    y0=255 if half==0 else 511
    for i in range(n_//2):
        x=(i+.5+r.uniform(-.3,.3))/(n_//2)*W_; s=x/W_
        for k in range(2+(r.random()<.45)): hl=hh_*256*r.uniform(.62,1.0)*(.70+.30*np.sin(np.pi*np.clip(s,.12,.88))); lash(x+r.normal(0,9),y0,hl,r.normal(0,.10)+(s-.5)*.35,r.normal(0,.16)+(s-.5)*.45,w*r.uniform(.7,1.05))
a=cv2.GaussianBlur(np.clip(a,0,1),(0,0),.8); Image.fromarray(np.dstack([np.full_like(a,90)]*3+[np.clip(a*1.1,0,1)*255]).astype(np.uint8)).save(H+'tex/martial_lashes.png')
v=np.hstack([cv2.resize((np.clip(im,0,1)*255).astype(np.uint8),(1024,512)),]); v=np.vstack([v,cv2.resize((np.dstack([a]*3)*255).astype(np.uint8),(1024,256))]); Image.fromarray(v).save(H+'shots/eyetex.png')
