"""Strand hair: layered locks that grow from the scalp along a flow field. -> hair2.pkl ; the lock pictures: hairgen2.py tex"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np,pickle,cv2; from PIL import Image
H='../human_dec29/'
NL=8                                       # different locks across the picture
def pictures():
    S=2048; T=1024; a=np.zeros((T,S),np.float32); idm=np.zeros((T,S),np.float32); dep=np.zeros((T,S),np.float32); r=np.random.default_rng(4); w=S//NL
    for k in range(NL):
        n=[40,36,32,30,22,16,10,5][k]; cx=(k+.5)*w; half=w*.43*[1,1,1,.95,.9,.85,.8,.7][k]
        cl=r.uniform(-.75,.75,4)*half
        for i in range(n):
            x0=r.uniform(-1,1)*half; tgt=cl[np.argmin(np.abs(cl-x0))]; g=r.uniform(.25,.75); L=r.uniform(.45,.985); t=np.linspace(0,1,40); wav=r.normal(0,5)*np.sin(t*r.uniform(2,5)+r.uniform(0,6)); px=cx+x0+(tgt-x0)*g*t**1.7+wav*t+r.normal(0,8)*t**3; st0=r.uniform(0,.42)*(1 if i%4 else .2); py=2+(st0+t*(L-st0))*(T-10); v=r.uniform(.35,1.); d=i/n
            for j in range(39):
                th=max(1,int(round((3.0 if i%5 else 4.4)*(1-t[j]**3)*min(1,.4+t[j]*8)))); p1=(int(px[j]*16),int(py[j]*16)); p2=(int(px[j+1]*16),int(py[j+1]*16)); cv2.line(a,p1,p2,1.,th,cv2.LINE_AA,4); cv2.line(idm,p1,p2,float(v),th,cv2.LINE_AA,4); cv2.line(dep,p1,p2,float(.25+.75*d),th,cv2.LINE_AA,4)
    m=a>.02
    from scipy.ndimage import distance_transform_edt as edt
    i=edt(~m,return_distances=False,return_indices=True); idm,dep=idm[i[0],i[1]],dep[i[0],i[1]]
    Image.fromarray((np.dstack([idm,dep,np.zeros_like(a),np.clip(a,0,1)])*255).astype(np.uint8)).save(H+'tex/martial_locks.png')
def fine():
    # little tufts of a few single hairs: eyebrows and short beards
    S=2048; T=512; a=np.zeros((T,S),np.float32); idm=np.zeros((T,S),np.float32)+.5; r=np.random.default_rng(8); w=S//NL
    for k in range(NL):
        n=[9,8,8,7,7,6,5,4][k]; cx=(k+.5)*w; xs=np.linspace(-1,1,n)*w*.34+r.normal(0,7,n)
        for i in r.permutation(n):
            t=np.linspace(0,1,40); s0=r.uniform(0,.30); L=r.uniform(.62,.98); b=r.normal(0,26); px=cx+xs[i]+b*t**1.8+r.normal(0,8)*t; py=6+(s0+t*(L-s0))*(T-14); v=r.uniform(.25,1.)
            for j in range(39):
                th=max(1,int(round(13*(1-t[j]**1.7)*min(1,.55+t[j]*4)))); p1=(int(px[j]*16),int(py[j]*16)); p2=(int(px[j+1]*16),int(py[j+1]*16)); cv2.line(a,p1,p2,1.,th,cv2.LINE_AA,4); cv2.line(idm,p1,p2,float(v),th,cv2.LINE_AA,4)
    from scipy.ndimage import distance_transform_edt as edt
    i=edt(~(a>.02),return_distances=False,return_indices=True); idm=idm[i[0],i[1]]
    Image.fromarray((np.dstack([idm,np.full_like(a,.8),np.zeros_like(a),np.clip(a,0,1)])*255).astype(np.uint8)).save(H+'tex/martial_locks_fine.png')
if sys.argv[1:]==['tex']: pictures(); fine(); sys.exit()
from scan import *; from headshape import sst
H='../human_dec29/'
Z=pickle.load(open(H+'head2.pkl','rb')); X=Z['X']; N=vn(X,TE); 
rows=(X[TE][:,:,1].min(1)>1.57); TS=TE[rows]; bw=np.array([[1,1,1],[4,1,1],[1,4,1],[1,1,4]],float); bw/=bw.sum(1,keepdims=True); SP=np.vstack([(X[TS]*b[None,:,None]).sum(1) for b in bw]); SN=nrm(np.vstack([(N[TS]*b[None,:,None]).sum(1) for b in bw])); KS=cKDTree(SP); ear_=np.zeros(len(SP)); er=Z['ear']; ear_=np.concatenate([(er[TS]*b).sum(1) for b in bw])
KN=cKDTree(SP[ear_<.15]); PN_,NN_=SP[ear_<.15],SN[ear_<.15]          # the skull without the ears
def surf(p): d,i=KN.query(p,k=6); w=1/(d+.002); w/=w.sum(1,keepdims=True); n=nrm((NN_[i]*w[...,None]).sum(1)); s=(((p[:,None]-PN_[i])*NN_[i]).sum(2)*w).sum(1); return s,n
KE=cKDTree(SP[ear_>.3])
HL_A=[0,20,34,46,58,70,84,97,110,125,150,180]
def hairline(p,back=0.): 
    a=np.degrees(np.arctan2(np.abs(p[:,0]),p[:,2])); return np.interp(a,HL_A,[1.7510,1.7525,1.7550,1.7450,1.7240,1.6920,1.6640,1.6700,1.6480,1.6200,1.6030,1.6000])+back*np.interp(a,[0,20,40,60,80],[.3,.6,1,.4,0])
WH=np.array([.014,1.788,-.055])
def flow(p,n,st):
    """which way hair lies here"""
    d=p-WH; d=nrm(d-(d*n).sum(1,keepdims=True)*n); a=np.degrees(np.arctan2(np.abs(p[:,0]),p[:,2])); top=np.maximum(sst(1.735,1.775,p[:,1]),sst(62,40,a)*sst(1.725,1.742,p[:,1])); fr=top*sst(-.04,.03,p[:,2]); side=(1-top)
    v=d*(1-.75*fr[:,None])+fr[:,None]*np.array(st['front'])*1.1+side[:,None]*np.array([0,-1.,st.get('sideback',-.25)])*1.2+np.c_[p[:,0]*0,0*p[:,0]-.2,0*p[:,0]]
    return nrm(v-(v*n).sum(1,keepdims=True)*n)
def grow(st,seed=1):
    r=np.random.default_rng(seed); m=np.where((st['region'](SP)>.30+.65*r.random(len(SP))) if 'region' in st else (SP[:,1]>hairline(SP,st.get('recede',0))+.0005)&(ear_<.1))[0]; area=1/(KN.query(SP[m],k=9)[0][:,8]**2*np.pi); w=1/np.maximum(area,1); n=st['n']
    # evenly spread roots: dart throwing by farthest of a few
    c=r.choice(m,n*7,p=w/w.sum()); P=SP[c]; keep=[]; 
    order=[0]; d=np.linalg.norm(P-P[0],axis=1)
    for _ in range(n-1): j=int(d.argmax()); order.append(j); d=np.minimum(d,np.linalg.norm(P-P[j],axis=1))
    P=P[order]; nw=int(n*(.05 if 'region' in st else .10)); a_=r.uniform(0,6.28,nw); rr=.016*np.sqrt(r.random(nw)); P[-nw:]=P[-nw:] if 'region' in st else SP[KS.query(WH+np.c_[np.cos(a_)*rr,0*rr,np.sin(a_)*rr])[1]]; nn=surf(P)[1]; y=P[:,1]; a=np.degrees(np.arctan2(np.abs(P[:,0]),P[:,2])); hl=y-hairline(P,st.get('recede',0)) if 'region' not in st else (st['region'](P)-.3)*.03; top=sst(1.725,1.775,y); frt=top*sst(.0,.06,P[:,2])
    L=st['side']+(st['top']-st['side'])*top+(st['fringe']-st['top'])*frt; L=(st['len'](P) if 'len' in st else L)*(.55+.45*sst(0,.016,hl)*1)*r.uniform(*st.get('even',(.72,1.25)),n); layer=r.random(n); H_=(st['lift'][0]+(st['lift'][1]-st['lift'][0])*top)*(.25+.95*layer)
    FL=st.get('flow',flow); D=FL(P,nn,st); L=L*(1+(0 if 'even' in st else .16)*np.sin(P[:,0]*210+1.3)*frt); clump=np.sin(P@r.normal(0,150,(3,3))+r.uniform(0,6,3))@np.array([.5,.35,.3]); ang=clump*st['mess']+r.normal(0,st['mess']*.55,n)
    side=np.cross(nn,D); D=nrm(D*np.cos(ang)[:,None]+side*np.sin(ang)[:,None]); K=st.get('seg',6); W_=st['w']*r.uniform(.7,1.25,n)*(.55+.45*sst(.0,.014,hl)); q=P-nn*.0015; pts=[q]; dirs=[D]; bend=r.normal(0,st['mess']*1.0,n)+clump*st['mess']*.8; cur=D; curl=st.get('curl',0); ph=r.uniform(0,6.28,n)
    for j in range(1,K+1):
        t=j/K; s,nb=surf(q); gv=np.array([0,-1.,0])*st.get('drop',.25)*t; f=FL(q,nb,st); cur=nrm(cur*.8+f*.2+gv); sd=np.cross(nb,cur); th=bend/K+curl*np.cos(ph+t*st.get('turns',7)); cur=nrm(cur*np.cos(th)[:,None]+sd*np.sin(th)[:,None]); cur=nrm(cur-(cur*nb).sum(1,keepdims=True)*nb*(.75))
        q=q+cur*(L/K)[:,None]; s,nb=surf(q); want=H_*np.sin(np.pi*np.clip(.12+.70*t,0,1))**.8+.0010+.0035*layer*0; q=q+nb*(want-s)[:,None]*np.where(s<want,1.,.45)[:,None]
        de,ie=KE.query(q); push=np.clip(.0065-de,0,1); q=q+nb*push[:,None]; pts.append(q); dirs.append(cur)
    PT=np.stack(pts,1)
    if 'region' not in st and st['side']<.06:   # short hair stops above the ear
        bad=KE.query(PT)[0]<(.0085 if 'even' in st else .0046); bad[:,0]=False; jb=np.where(bad.any(1),bad.argmax(1),K+1); end=np.clip(jb-1,.05 if 'even' in st else .45,K)/K; end=np.where(jb>K,1,end)
        for i in np.where(end<1)[0]: x_=np.linspace(0,end[i]*K,K+1); PT[i]=np.stack([np.interp(x_,np.arange(K+1),PT[i][:,c]) for c in range(3)],1); W_[i]*=.6+.4*end[i]
    TG=nrm(np.gradient(PT,axis=1)); Nr=np.stack([surf(PT[:,j])[1] for j in range(K+1)],1); roll=r.normal(0,.22,n)[:,None,None]; SD=nrm(np.cross(Nr,TG)); SD=nrm(SD*np.cos(roll)+Nr*np.sin(roll)); t=np.linspace(0,1,K+1); prof=np.interp(t,[0,.12,.6,1],[.6,1,.92,.50] if 'even' in st else [.6,1,.9,.35]); A=PT-SD*(W_[:,None]*prof)[...,None]/2; B=PT+SD*(W_[:,None]*prof)[...,None]/2
    lock=np.where(hl<.006,r.integers(4,8,n),np.where(layer>.8,r.integers(3,8,n),r.integers(0,5,n))); lock=r.integers(0,4,n) if 'even' in st else lock; V=np.stack([A,B],2).reshape(-1,3); nv=2*(K+1); u=np.stack([np.broadcast_to((lock[:,None]+.03)/NL,(n,K+1)),np.broadcast_to((lock[:,None]+.97)/NL,(n,K+1))],2); fl=r.random(n)<.5; u[fl]=u[fl][:,:,::-1]; vv=np.broadcast_to((.01+(.84 if 'even' in st else .97)*t)[None,:,None],(n,K+1,2)); UV=np.stack([u,vv],-1).reshape(-1,2)
    nn2=nrm(Nr*1.0+np.cross(TG,SD)*np.sign((np.cross(TG,SD)*Nr).sum(-1,keepdims=True))*.06); nn2=np.repeat(nn2[:,:,None],2,2).reshape(-1,3); TGs=nrm(TG-.85*(TG*Nr).sum(-1,keepdims=True)*Nr); tg=np.repeat(TGs[:,:,None],2,2).reshape(-1,3); occ=np.clip((.66+.34*layer)[:,None]*(.74+.26*sst(0,.6,t))[None],0,1); hue=r.random(n); C=np.stack([np.repeat(occ[...,None],2,2),np.repeat(np.broadcast_to(hue[:,None],occ.shape)[...,None],2,2),np.repeat(np.broadcast_to(t[None],occ.shape)[...,None],2,2),np.ones(occ.shape+(2,))],-1).reshape(-1,4)
    lay=np.argsort(layer,kind='stable'); b=(np.arange(K)[:,None]*2+np.array([[0,1,3,0,3,2]])).reshape(-1,3); T_=(b[None]+(lay*nv)[:,None,None]).reshape(-1,3); order=np.argsort(np.argsort(r.random(n))); half=T_.reshape(n,-1,3)[order[:]<n*.5].reshape(-1,3)
    return dict(per=nv,v=V,n=nn2,uv=UV,t=T_,lod=half,c=C,tan=np.c_[tg,np.ones(len(tg))])
BZ=np.load('beardzone.npy')
for _ in range(2):   # the marked points lie far apart over the jaw: fill in between them
    d_,i_=cKDTree(BZ).query(BZ,k=9); a_,b_=np.where((d_<.026)&(d_>.003)); BZ=np.vstack([BZ,(BZ[a_]+BZ[i_[a_,b_]])/2]); BZ=BZ[np.unique(np.round(BZ/.0015).astype(int),axis=0,return_index=True)[1]]
KB_=cKDTree(BZ); F0s=np.vstack([(F0[:NE][TS]*b[None,:,None]).sum(1) for b in bw])
_dz=KB_.query(F0s)[0]; lipd=np.linalg.norm((SP-[0,1.6163,.107])*[.36,1,.5],axis=1)
_x=np.abs(SP[:,0]); _bz=np.clip(1.45-_dz/.0075,0,1)**1.5*(lipd>.0088)*(SP[:,1]>1.578)*(ear_<.1); _nz=sum(np.sin(SP@k_+f_) for k_,f_ in((np.array([900,500,200]),1),(np.array([-600,1100,300]),2),(np.array([300,-700,900]),4)))/3; _mus=np.clip(1.0-np.maximum(np.maximum((SP[:,1]-(1.6375-.30*_x))/.0022,(_x-.0225)/.004),0),0,1)*(SP[:,1]>1.6225)*(_x>.0012)*(SP[:,2]>.085)*(lipd>.0068)*(1+.45*_nz*(_x>.012))
near=lambda f:(lambda p:f[KS.query(p)[1]].astype(float))
chin_=np.clip((1.0-np.maximum((_x-.015)/.008,0)),0,1)*(SP[:,1]<1.607-.25*_x)*(_bz>0)*(1+.5*_nz)
def bflow(p,n,st):
    ax=np.abs(p[:,0]); s=np.sign(p[:,0]); mus=np.exp(-((p[:,1]-1.630)/.007)**2)*(ax<.03)*(p[:,2]>.085); v=np.c_[-.25*s*sst(.01,.05,ax),-np.ones(len(p)),.25*sst(1.60,1.585,p[:,1])]; v=v*(1-mus[:,None])+mus[:,None]*np.c_[s*1.1*sst(0,.004,ax)+.02,-.75*np.ones(len(p)),0*ax]; return nrm(v-(v*n).sum(1,keepdims=True)*n)
def blen(side,chin,mus): return lambda p: np.where((p[:,1]>1.6215)&(np.abs(p[:,0])<.028)&(p[:,2]>.08),mus,side+(chin-side)*np.exp(-(p[:,0]/.030)**2)*sst(1.625,1.595,p[:,1]))
B0=dict(front=[0,0,1],top=.02,side=.02,fringe=.02,flow=bflow,seg=4,beard=1)
STY={
 'hair_14':dict(n=2700,front=[.45,-.10,.75],top=.050,side=.024,fringe=.040,lift=(.0032,.0120),mess=.34,w=.0062,seg=5,drop=.30,look=True),
 'hair_0':dict(n=3600,front=[.2,0,.9],top=.024,side=.013,fringe=.020,lift=(.0018,.0058),mess=.24,w=.0055,seg=3,drop=.15),
 'hair_13':dict(n=2500,front=[.12,.25,-1.4],top=.085,side=.034,fringe=.095,sideback=-1.1,lift=(.0035,.0135),mess=.15,w=.0070,seg=7,drop=.18),
 'hair_15':dict(n=2600,front=[1.5,.05,.12],top=.075,side=.028,fringe=.072,sideback=-.5,lift=(.0032,.0110),mess=.14,w=.0066,seg=6,drop=.25),
 'hair_4':dict(n=3200,front=[.2,.1,-.5],top=.030,side=.022,fringe=.022,recede=.022,lift=(.0025,.0060),mess=.24,w=.0055,seg=4,drop=.2),
 'hair_6':dict(n=2300,front=[1.3,.25,-1.3],top=.20,side=.125,fringe=.19,sideback=-.35,lift=(.0050,.0120),mess=.10,w=.0105,seg=11,drop=.42),
 'hair_16':dict(n=2700,front=[.3,.1,.5],top=.058,side=.036,fringe=.050,lift=(.0060,.0190),mess=.45,w=.0062,seg=7,drop=.12,curl=.95,turns=9),
 'hair_17':dict(n=3900,front=[.28,-.32,.85],top=.066,side=.034,fringe=.036,sideback=-.10,lift=(.0040,.0110),mess=.17,w=.0068,seg=7,drop=.42,cap=True,even=(.84,1.10)),      # bowl cut: thick, one clean edge
 'beard_10':dict(B0,n=4600,region=near(np.maximum(_bz,_mus)),len=blen(.010,.013,.0075),lift=(.0012,.0012),mess=.20,w=.0050,drop=.1),
 'beard_4':dict(B0,n=3600,region=near(np.maximum(_bz,_mus)),len=blen(.020,.040,.0095),lift=(.0036,.0036),mess=.26,w=.0052,seg=5,drop=.45),
 'beard_2':dict(B0,n=1000,region=near(_mus),len=blen(.013,.013,.0100),lift=(.0012,.0012),mess=.22,w=.0034,drop=.1),
 'beard_8':dict(B0,n=1500,region=near(np.maximum(_mus,chin_)),len=blen(.012,.024,.0090),lift=(.0016,.0016),mess=.22,w=.0040,drop=.35),
}
# ---- eyebrows: each its own shape along the ridge
def brow(seed=1,n=300,thick=1.22,arch=0.,low=0.,length=1.,gap=0.,L=.0088,split=None):
    r=np.random.default_rng(seed); out=[]
    for sx in(1,-1):
        u=np.sort(r.uniform(0,1,n)); x=.0105+.0015*gap+(.0375*length)*u; mid=1.7024+.0016*np.sin(np.pi*np.clip(u*.86,0,1))**1.3+arch*.0040*np.exp(-((u-.62)/.24)**2)-.0024*sst(.60,1,u)-.0009-.0010*sst(.30,0,u)-low*.0015; h_=(.0043*(1-sst(.45,1,u)*.72)*(.42+.58*sst(0,.28,u)))*thick; e=np.clip(r.normal(0,.42,n),-1,1); y=mid+e*h_*.95
        front=np.where((SP[:,2]>.05)&(np.abs(SP[:,1]-1.705)<.03))[0]; kf=cKDTree(SP[front][:,:2]); P=SP[front][kf.query(np.c_[x*sx,y])[1]]; P=np.c_[x*sx,y,P[:,2]]; s,nn=surf(P); P=P-nn*s[:,None]
        ang=np.interp(u,[0,.12,.35,.7,1],[.95,.55,.18,-.08,-.26])-e*.30+r.normal(0,.24,n); D=np.c_[np.cos(ang)*sx,np.sin(ang),0*ang]; 
        if split is not None: ok=np.abs(u-split-(e*.03))>.035; P,D,nn,e=P[ok],D[ok],nn[ok],e[ok]
        m=len(P); l=L*r.uniform(.7,1.15,m); K=3; q=P-nn*.0004; cur=nrm(D-(D*nn).sum(1,keepdims=True)*nn); pts=[q]
        for j in range(K):
            cur=nrm(cur+np.array([0,-.10,0])*(j+1)*.6); s_,nb=surf(q); cur=nrm(cur-(cur*nb).sum(1,keepdims=True)*nb); q=q+cur*(l/K)[:,None]; s_,nb=surf(q); q=q+nb*(([.0010,.0014,.0009][j])*r.uniform(.6,1.2,m)-s_)[:,None]; pts.append(q)
        out.append((np.stack(pts,1),r.integers(4,8,m)))
    PT=np.vstack([o[0] for o in out]); lock=np.r_[out[0][1],out[1][1]]; m=len(PT); K=3; Nr=np.stack([surf(PT[:,j])[1] for j in range(K+1)],1); TG=nrm(np.gradient(PT,axis=1)); SD=nrm(np.cross(Nr,TG)); w=.0026*np.array([1,1,1,1]); A=PT-SD*w[None,:,None]/2; B=PT+SD*w[None,:,None]/2; t=np.linspace(0,1,K+1); u=np.stack([np.broadcast_to((lock[:,None]+.12)/NL,(m,K+1)),np.broadcast_to((lock[:,None]+.88)/NL,(m,K+1))],2); UV=np.stack([u,np.broadcast_to((.04+.9*t)[None,:,None],(m,K+1,2))],-1).reshape(-1,2); b=(np.arange(K)[:,None]*2+np.array([[0,1,3,0,3,2]])).reshape(-1,3); r2=np.random.default_rng(9); lock=r2.integers(0,8,m); u=np.stack([np.broadcast_to((lock[:,None]+.02)/NL,(m,K+1)),np.broadcast_to((lock[:,None]+.98)/NL,(m,K+1))],2); UV=np.stack([u,np.broadcast_to((.01+.97*t)[None,:,None],(m,K+1,2))],-1).reshape(-1,2); C=np.stack([np.full((m,K+1,2),.85),np.broadcast_to(r2.random(m)[:,None,None],(m,K+1,2)),np.broadcast_to((.2+.7*t)[None,:,None],(m,K+1,2)),np.ones((m,K+1,2))],-1).reshape(-1,4); T_=(b[None]+(np.arange(m)*2*(K+1))[:,None,None]).reshape(-1,3)
    return dict(per=2*(K+1),v=np.stack([A,B],2).reshape(-1,3),n=np.repeat(Nr[:,:,None],2,2).reshape(-1,3),uv=UV,t=T_,lod=T_[np.repeat(np.arange(m)%2==0,2*K)],c=C,tan=np.c_[np.repeat(TG[:,:,None],2,2).reshape(-1,3),np.ones(m*2*(K+1))])
BROWS={'brow_1':dict(),'brow_2':dict(thick=1.5,n=560,L=.0098,seed=2),'brow_3':dict(thick=.62,n=250,L=.0066,seed=3),'brow_4':dict(arch=1.0,thick=.85,n=320,seed=4),'brow_5':dict(low=1.2,arch=-.7,thick=1.1,n=380,seed=5),'brow_6':dict(split=.62,seed=6)}
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor as PE
    def one(k): d=grow(STY[k],3); d['fine']=k[:5]=='beard'; d['look']=STY[k].get('look',False); d['beard']=bool(STY[k].get('beard')); return k,d
    ks=[k for k in STY if len(sys.argv)<2 or k in sys.argv[1:]]; out=pickle.load(open(H+'hair2.pkl','rb')) if len(sys.argv)>1 else {}
    for k,d in map(one,ks): out[k]=d; print(k,len(d['v']),len(d['t']))
    for k,a in BROWS.items(): out[k]=dict(brow(**a),look=k=='brow_1',beard=False,fine=True)
    pickle.dump(out,open(H+'hair2.pkl','wb')); print('brow',len(out['brow_1']['t']))
