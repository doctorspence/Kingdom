"""a foot soldier's mail (owner's picture, 2026-12-28): a mail shirt with wide half sleeves under a riveted leather coat with a cut hem,
steel forearms, a mail hood drawn up over the mouth under a kettle hat, and loose mail hose. Uses the helpers of knight.py
(whose own plates are thrown away here)."""
import sys,os; sys.path[:0]=['.','plate']; os.environ['NOKNIGHT']='1'
from knight import *; from knight import KB,HIPW,_tor,neckline
import shape; PL=shape.PL; PL.clear()
from quick import vn
import scipy.sparse as sp
rg=np.random.default_rng(3)
def lump(p,f,s): return np.sin(p[:,0]*f*1.0+s)*np.sin(p[:,1]*f*.83+s*2.1)+np.sin(p[:,2]*f*1.21+s*.7)*np.sin(p[:,1]*f*.57+s)
# one welded body to drape over
k_=np.round(V/1e-4).astype(np.int64); _,first_,inv_=np.unique(k_,axis=0,return_index=True,return_inverse=True); inv_=inv_.ravel(); BV=V[first_]; BW=Wb[first_]; BT=inv_[T]; BT=BT[(BT[:,0]!=BT[:,1])&(BT[:,1]!=BT[:,2])&(BT[:,0]!=BT[:,2])]
def drape(sel,off,slim,smooth=30,folds=None):
    """a skin-tight copy of part of the body, its muscles smoothed away, then loosened"""
    f=BT[sel(BV)[BT].all(1)]; ix=np.unique(f); m=np.full(len(BV),-1); m[ix]=np.arange(len(ix)); f=m[f]; v=BV[ix].copy(); w=BW[ix].copy(); n=len(ix)
    e=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]); A=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)).tocsr(); rim=np.unique(np.r_[tuple((A-A.T).nonzero())]); A=((A+A.T)>0).astype(float); L=sp.diags(1/np.asarray(A.sum(1)).ravel())@A
    for i in range(smooth):
        q=L@v; q[rim]=v[rim]; v=v+.6*(q-v)
        if i%2: q=v+(-.3)*(np.where(np.isin(np.arange(n),rim)[:,None],v,L@v)-v); v=q
    for i in range(6): w=L@w*.5+w*.5
    w/=w.sum(1,keepdims=True); nn=vn(v,f)
    for i in range(4): nn=nrm(L@nn+nn)
    v=slim(v); v=v+nn*off(v)[:,None]
    if folds: v=v+nn*folds(v)[:,None]
    return v,f,w
def put(v,f,w,chart,item,mat='mail',tag='mail'):
    """chart(face centres, face normals)-> list of (mask, uv of the points)"""
    n=vn(v,f); c=v[f].mean(1)
    for mask,uv in chart(c):
        g=f[mask]
        if not len(g): continue
        ix=np.unique(g); m=np.full(len(v),-1); m[ix]=np.arange(len(ix)); PL.append(dict(v=v[ix],n=n[ix],uv=uv(v[ix])+5,t=m[g],W=w[ix],mat=mat,item=item,size=(.5,.5),trim=0,edges='',tm='brass',tag=tag,surf=None))
ax_=np.array([1.441,-.067])
def slim_up(v):
    v=v.copy(); arm_=ss(.17,.27,np.abs(v[:,0])); k=np.interp(v[:,1],[.84,.95,1.03,1.10,1.18,1.28,1.36,1.44],[1.,.99,.965,.965,.985,1.01,1.01,1.]); k=1+(k-1)*(1-arm_); z0=cz(v[:,1]); v[:,0]*=k; v[:,2]=z0+(v[:,2]-z0)*k
    s=1+(np.interp(np.abs(v[:,0]),[.2,.34,.46,.56,.66],[1.,.98,1.02,1.0,1.])-1)*arm_; v[:,1]=ax_[0]+(v[:,1]-ax_[0])*s; v[:,2]=ax_[1]+(v[:,2]-ax_[1])*s; return v
def off_up(v):
    x=np.abs(v[:,0]); a=ss(.20,.30,x); body=.012+.012*np.exp(-((v[:,1]-1.035)/.030)**2)-.007*np.exp(-((v[:,1]-.975)/.016)**2); return body*(1-a)+(.0150+.027*ss(.30,.52,x))*a+.009*ss(1.42,1.47,v[:,1])*ss(.19,.12,x)
def folds_up(v):
    x=np.abs(v[:,0]); a=ss(.22,.32,x); th=np.arctan2(v[:,2]-ax_[1],v[:,1]-ax_[0]); sl=.0055*np.sin(x*150+1.6*np.sin(th+x*9)+1.0*np.sin(2*th))*(.45+.5*ss(.36,.50,x))
    t=np.arctan2(v[:,0],v[:,2]); wa=np.exp(-((v[:,1]-1.02)/.075)**2); bd=.0075*np.sin(t*13+3*np.sin(v[:,1]*24)+1)*wa+.0055*np.sin(v[:,1]*46+2.2*np.abs(np.sin(t))+t*2.)*ss(1.30,1.08,v[:,1])+.0040*np.sin(np.abs(v[:,0])*60-v[:,1]*38)*ss(1.10,1.25,v[:,1]); return sl*a+bd*(1-a)
rn=lambda v:np.hypot(v[:,0]/.074,(v[:,2]+.010)/.080)
hau=drape(lambda v:(v[:,1]>.905)&(np.abs(v[:,0])<.518)&((rn(v)>1)|(v[:,1]<1.47))&((v[:,1]<1.56)),off_up,slim_up,30,folds_up)
e_=np.sort(np.vstack([hau[1][:,[0,1]],hau[1][:,[1,2]],hau[1][:,[2,0]]]),1); eu_,ec_=np.unique(e_,axis=0,return_counts=True); ru_=np.unique(eu_[ec_==1]); ru_=ru_[np.abs(hau[0][ru_,0])>.44]; hau[0][ru_,0]=np.sign(hau[0][ru_,0])*.522      # an even hem
hv=hau[0][(np.abs(hau[0][:,0])<np.interp(hau[0][:,1],[1.26,1.34],[.24,.172]))]; hy=np.linspace(.915,1.47,38); _o=shape.V; shape.V=hv; hth,HR=reach(lambda y:np.array([0,y,cz(y)]),Y,Z,np.ones(len(hv),bool),hy,73,.012); shape.V=_o
def girth(y,a,off=0.):       # round the shirt itself, for the belt and the top of the skirt
    y,a=np.broadcast_arrays(np.asarray(y,float),np.asarray(a,float)); r=mc(HR,[np.interp(y,hy,np.arange(38)),(wrap(a)+np.pi)/(2*np.pi)*72],order=1)+off; return np.stack([np.sin(a)*r,y,cz(y)+np.cos(a)*r],-1)
def ch_up(c):
    a=np.abs(c[:,0])>.235; top=~a&(c[:,1]>1.385); s=c[:,0]>0; th=np.arctan2(c[:,0],c[:,2]-cz(c[:,1])); bk=np.abs(th)>np.pi/2; out=[]
    for q in(0,1):
        sd=s==bool(q); 
        for h in(0,1):
            lo=(c[:,1]<ax_[0])==bool(h); out.append((a&sd&lo,(lambda h:lambda v:np.c_[v[:,0],(np.arctan2(v[:,2]-ax_[1],(v[:,1]-ax_[0])*(1-2*h)))*.066])(h)))
    out.append((top,lambda v:np.c_[v[:,0],np.arctan2(v[:,2]+.04,v[:,1]-1.30)*.15]))
    for h in(0,1): out.append((~a&~top&(bk==bool(h)),(lambda h:lambda v:np.c_[np.arctan2(v[:,0]*(1-2*h),(v[:,2]-cz(v[:,1]))*(1-2*h))*.165,v[:,1]])(h)))
    return out
neckline(*hau); hc=hau[0][hau[1]].mean(1)          # what the coat always covers is left out, so it cannot come through
put(hau[0],hau[1][~((hc[:,1]<1.17)&(np.abs(hc[:,0])<.24))],hau[2],ch_up,'chest')
# the skirt of the shirt and, longer and inside it, of the quilted coat: two halves, split in front and behind
lcx=lambda y:np.interp(y,[.1,.53,.75,.93],[.095,.089,.092,.092])
def skirt(y0,off0,flare,mat,tag,dz=0.,nv=26,nu=57,gap=.030,fold=.011):
    v,u=UV(nv,nu); y=.955+(y0-.955)*(1-v); d=(.955-y)/.40; a=np.pi*u; ry=np.maximum(y,.885); tp=ss(.90,.945,y)[...,None]; q=girth(np.maximum(y,.915),a,-.003-off0-(0 if mat=='mail' else .006))*tp+torso(ry,a,0.)*(1-tp); w_=np.interp(y,[.50,.60,.70,.80,.90],[.178,.182,.188,.190,.180]); c0=np.where(y<.885,0,0)
    r=off0+flare*np.clip(d,0,1.2)**.8; ph=a*6.0+.7*np.sin(a*3)+1.1*np.sin(y*7); fo=fold*np.clip(d*1.4,0,1)*(np.sin(ph)+.35*np.sin(ph*2+.6)); dr=np.stack([np.sin(a),0*a,np.cos(a)],-1); q=q+dr*(r+fo)[...,None]; q[...,1]=y+.004*np.sin(a*7+1)*(1-v); g=gap*np.clip((.80-y)/.25,0,1)**.8; sp_=np.exp(-(np.minimum(u,1-u)/.10)**2); q[...,0]+=g*sp_; q[...,0]=np.maximum(q[...,0],0)
    q[...,2]+=dz
    return face(q,[1,0,0]) if False else q
def skw(p,k=.88):
    v=p['v']; q=k*ss(.93,.76,v[:,1]); l=ss(-.06,.06,v[:,0])*(1-ss(.82,.72,v[:,1]))+ss(.82,.72,v[:,1]); W=np.zeros((len(v),len(BN))); W[:,IX['pelvis']]=1-q; W[:,IX['thigh_l']]=q*l; W[:,IX['thigh_r']]=q*(1-l); p['W']=W
def turn(P):
    m,n=P.shape[0]//2,P.shape[1]//2; return P[:,::-1] if np.cross(P[m,n+1]-P[m,n],P[m+1,n]-P[m,n])@np.array([1.,0,0])<0 else P
first=len(PL)
grid(turn(skirt(.600,.029,.044,'mail','mail',nv=32)),mat='mail',W=PEL,edges='',tag='mail'); skw(PL[-1]); p=PL[-1]; p['t']=p['t'][p['v'][p['t']][...,1].mean(1)<.845]
# steel forearms over a quilted sleeve, with a flared cuff at the wrist
xs=np.linspace(.36,.74,20); LA=wt(lowerarm_l=1); arf=tube(lambda x:np.array([x,1.441,-.067]),X,Y,ax,xs,slim=lambda x:np.interp(x,[.36,.45,.56,.66,.74],[.92,.92,.88,.92,1.]))
out(arf,.468,.580,8,-np.pi,np.pi,33,lambda v,u,a:.0075+.0012*np.sin(a*8),True,mat='cloth',W=LA,edges='',trim=0,tag='quilt'); soft()
s=out(arf,.515,.700,16,-np.pi,np.pi,37,lambda v,u,a:.0105+.004*(1-v)**3+.0025*np.exp(-(a/.16)**2),True,W=LA,edges='vV',tag='vam',**E_); studs(s,[(.93,y) for y in(.2,.5,.8)],.0040,LA,'chest','steel')
out(arf,.622,.716,12,-np.pi,np.pi,37,lambda v,u,a:.0135+.0135*(1-v)**1.7+.003*np.exp(-(a/.16)**2),True,W=LA,edges='vV',tag='vam',**E_)
mirror(first)
# the coat: soft leather, plates riveted inside it, a front and a back laced at the sides, the hem cut into tongues
def coat_at(y,a):
    y,a=np.broadcast_arrays(np.asarray(y,float),np.asarray(a,float)); w=wrap(a); b=np.abs(w); sg=np.where(w<0,-1.,1.); dr=np.stack([np.sin(w),0*w,np.cos(w)],-1); q=girth(np.clip(y,.955,1.465),w,0.); r=np.hypot(q[...,0],q[...,2]-cz(y)); r=r+np.interp(y,[.95,1.00,1.09,1.18,1.28],[0,.006,.013,.007,0.])+.0095+.0115*np.exp(-((y-.945)/.045)**2); up=np.stack([np.sin(w)*r,y,cz(y)+np.cos(w)*r],-1)
    d=np.clip((.955-y)/.40,0,1.2); ry=np.maximum(y,.885); tp=ss(.90,.945,y)[...,None]; lo_=girth(np.maximum(y,.915),b,-.023)*tp+torso(ry,b,0.)*(1-tp); ph=b*6+.7*np.sin(b*3)+1.1*np.sin(y*7); fo=.011*np.clip(d*1.4,0,1)*(np.sin(ph)+.35*np.sin(ph*2+.6)); lo_=lo_+np.stack([np.sin(b),0*b,np.cos(b)],-1)*(.029+.044*d**.8+fo+.0135+.0115*np.exp(-((y-.935)/.045)**2))[...,None]; lo_[...,0]*=sg; lo_[...,1]=y
    k=ss(.935,1.01,y)[...,None]; return lo_*(1-k)+up*k
def coatw(p):
    v=p['v']; q=.88*ss(.93,.76,v[:,1]); hw_=.085-.077*ss(.925,.85,v[:,1]); l=np.clip(v[:,0]/hw_*.5+.5,0,1); l=l*l*(3-2*l); lw=np.zeros((len(v),len(BN))); lw[:,IX['pelvis']]=1-q; lw[:,IX['thigh_l']]=q*l; lw[:,IX['thigh_r']]=q*(1-l); d_,i_=KH_.query(v,k=8); w_=1/(d_+.008)**2; w_/=w_.sum(1,keepdims=True); S_=(hau[2][i_]*w_[...,None]).sum(1); S_[:,[k for k,n in enumerate(BN) if 'arm' in n]]*=.35; S_/=S_.sum(1,keepdims=True); k=ss(.92,1.02,v[:,1])[:,None]; p['W']=lw*(1-k)+S_*k
BOT=.765; KH_=cKDTree(hau[0]); NT=8; coats=[]; ROWS=[.862,.935,1.008,1.081,1.154,1.227,1.300]
tong=np.array([1.,.42,.10,.0,.0,.0,.10,.42])       # one tongue of the hem: a narrow slot on each side, round corners
for back in(0,1):
    nu=NT*8+1; v,u=UV(50,nu); s_=(u-.5)*2; m=np.pi*back; top=(1.440 if back else 1.418)+.016*np.abs(s_)**2; bot=BOT+.050*tong[np.arange(nu)%8][None,:]+.150*np.exp(-((np.arange(nu)-nu//2)/.8)**2)[None,:]+.005*np.sin(np.arange(nu)*.8+back)[None,:]; y=bot+(top-bot)*v
    ym=BOT+(top-BOT)*v; k=np.clip((ym-BOT)/(.922-BOT),0,1); y=np.where(ym<.922,bot+(.922-bot)*k,ym); half=np.interp(y,[1.22,1.28,1.34,1.40,1.45],[1.585,1.45,1.12,.88,.78] if not back else [1.585,1.48,1.20,1.00,.92]); a=m+s_*half
    P=coat_at(y,a); q=face(P,[0,0,-1. if back else 1.]); O,no,_=grid(q,mat='suede',W=C3,edges='',trim=0,th=.0035,tag='coat'); p=PL[-1]; coatw(p); M_,N_=O.shape[:2]; p['riv']=[]; coats.append((O,no)); W_=p['W'][:M_*N_].reshape(M_,N_,-1); uv_=p['uv'][:M_*N_].reshape(M_,N_,2); rw=[]
    for yr in ROWS:
        for x_ in np.linspace(-.93,.93,14):
            j=int(round((x_*.5+.5)*(N_-1))); i=int(np.argmin(np.abs(O[:,j,1]-yr))); rw.append((i,j))
    p['riv']=[tuple(uv_[i,j]) for i,j in rw]; p['rows']=[float(np.median([uv_[i,j,1] for i,j in rw[14*k:14*k+14]])) for k in range(len(ROWS))]
    for i,j in rw: stud(O[i,j]-no[i,j]*.0004,no[i,j],.0047,W_[i,j],'chest','steel',.45)
# a plain belt with an iron buckle, its end hanging down
BY=1.000; v,u=UV(5,97); a=-np.pi+2*np.pi*u; P=coat_at(BY+(v-.5)*.034+.003*np.sin(a*2),a); d_=nrm(np.stack([np.sin(a),0*a,np.cos(a)],-1)); P=P+d_*.0075; grid(P if np.cross(P[2,49]-P[2,48],P[3,48]-P[2,48])@Z>0 else P[:,::-1],mat='leather',W=C3,edges='',trim=0,close=True,tag='belt',th=.003); coatw(PL[-1])
def onbelt(x0,x1,y0,y1,off,nv,nu):
    v,u=UV(nv,nu); y=y0+(y1-y0)*v; a=(x0+(x1-x0)*u)/.150; return face(coat_at(y,a)+np.stack([np.sin(a),0*a,np.cos(a)],-1)*off,[0,0,1.])
grid(onbelt(.030,.060,.800,BY+.010,.0125,14,5),mat='leather',W=C3,edges='',trim=0,tag='belt',th=.003); coatw(PL[-1])
for b in((-.026,-.019,-.023,.023),(.019,.026,-.023,.023),(-.026,.026,.017,.024),(-.026,.026,-.024,-.017),(-.003,.024,-.002,.002)):
    grid(onbelt(b[0],b[1],BY+b[2],BY+b[3],.0135,4,4),W=C3,edges='',trim=0,tag='buckle',th=.004); coatw(PL[-1])
for sg in(-1,1):                                    # the coat's shoulder pieces
    (O,_),(Ob,_)=coats; j=int(round((.5+sg*.38)*(O.shape[1]-1))); e0=O[-3,j]+coats[0][1][-3,j]*.0025; jb=int(np.argmin(np.abs(Ob[-2,:,0]-e0[0]))); e1=Ob[-3,jb]+coats[1][1][-3,jb]*.0025; t=np.linspace(0,1,17); x=e0[0]+(e1[0]-e0[0])*t; z=e0[2]+(e1[2]-e0[2])*t; KT0=hau[0][hau[0][:,1]>1.36]; kt=cKDTree(KT0[:,[0,2]]); P=[]
    from scipy.ndimage import gaussian_filter1d as g1
    for w_ in sg*np.linspace(.005,.024,5):
        yb=np.array([KT0[i,1].max() if len(i) else 1.40 for i in kt.query_ball_point(np.c_[x+w_,z],.018)]); yy=np.maximum(g1(yb+.0040,1.2),e0[1]+(e1[1]-e0[1])*t+.002); P.append(np.c_[x+w_,yy,z])
    grid(face(np.stack(P,1),[0,1,0]),mat='suede',W=C3,trim=0,edges='',tag='yoke',th=.003); coatw(PL[-1]); PL[-1]['Wc']=PL[-1]['W'].copy(); PL[-1]['ends']=(e0[2],e1[2])
# ================= the hood of mail: close round the face, its cape over the shoulders
HD=wt(Head=1); lo,hi_=1.654,1.735                    # only the eyes and the bridge of the nose show
NV,NU=46,81; v,u=UV(NV,NU); s=1-v; y=1.792-(1.792-1.545)*np.clip(s/.62,0,1); body=np.clip((s-.62)/.38,0,1)
op=lambda y:.90*np.sqrt(np.clip(1-((y-.5*(lo+hi_+.02))/(.5*(hi_+.02-lo)))**2,0,1))
ao_=op(y); a=ao_+(2*np.pi-2*ao_)*u
hw=np.interp(y,[1.52,1.56,1.60,1.65,1.70,1.74,1.77,1.788],[.094,.088,.089,.0965,.0985,.090,.074,.050]); fr=np.interp(y,[1.52,1.555,1.58,1.60,1.65,1.70,1.74,1.77,1.788],[.104,.114,.123,.128,.133,.119,.106,.088,.060]); bk=np.interp(y,[1.52,1.56,1.60,1.65,1.70,1.74,1.77,1.788],[.110,.098,.090,.096,.106,.102,.086,.055])
f=np.cos(a); T_=np.stack([np.sin(a)*hw,y,f*np.where(f>0,fr,bk)],-1)
rx,rf,rb=.176,.160,.186; B_=np.stack([np.sin(a)*rx,0*a,-.022+f*np.where(f>0,rf,rb)],-1); q=T_+(B_-T_)*(ss(0,1,body)*.35+.65*body)[...,None]
top_=slim_up(BV); n_=BV; KA=np.vstack([hau[0][(hau[0][:,1]>1.30)&(np.abs(hau[0][:,0])<.30)]]+[p['v']+[0,.004,0] for p in PL if p['tag']=='yoke']); KH=cKDTree(hau[0]); ka=cKDTree(KA[:,[0,2]])
ht=np.array([KA[i,1].max() if len(i) else np.nan for i in ka.query_ball_point(q[...,[0,2]].reshape(-1,2),.020)]).reshape(v.shape); hang=1.545-.175*body-.012*np.clip(f,0,1)*body; yq=np.maximum(hang,np.where(np.isfinite(ht)&(body>.12),ht+.0145,-9)); yq=np.minimum(yq,1.560); yq=GF(np.c_[yq[:,:-1],yq[:,:-1],yq[:,:-1]],(1.2,1.8))[:,NU-1:2*NU-1]; k=ss(0,.12,body); q[...,1]=np.where(body>0,y*(1-k)+yq*k,y)
tr_=torso(np.clip(q[...,1],1.30,1.50),a,0.); tr_=np.hypot(tr_[...,0],tr_[...,2]-cz(q[...,1])); r_now=np.hypot(q[...,0],q[...,2]-cz(q[...,1])); up_=np.maximum(tr_+.026-r_now,0)*np.abs(f)**.7*ss(1.50,1.45,q[...,1])*(body>0); up_=GF(np.c_[up_[:,:-1],up_[:,:-1],up_[:,:-1]],(1.,1.4))[:,NU-1:2*NU-1]; q[...,0]+=np.sin(a)*up_; q[...,2]+=f*up_
fo=.0035*np.sin(a*9+2*np.sin(body*5))*ss(.05,.5,body)+.0028*np.sin(q[...,1]*170+2*np.cos(a))*np.exp(-((q[...,1]-1.55)/.030)**2); q[...,0]+=np.sin(a)*fo; q[...,2]+=f*fo; q[...,1]+=.003*np.sin(a*11)*body**2
KU=cKDTree(np.vstack([hau[0]]+[p['v'] for p in PL if p['tag'] in('yoke','coat')])); KV=KU.data
for _ in range(3):
    d_,i_=KU.query(q); f_=np.where(d_>.016,.016/np.maximum(d_,1e-6),1.); mv=(KV[i_]-q)*(1-f_)[...,None]*(ss(.30,.60,body)*ss(1.56,1.52,q[...,1]))[...,None]; mv=np.stack([GF(np.c_[mv[:,:-1,k],mv[:,:-1,k],mv[:,:-1,k]],(1.2,1.6))[:,NU-1:2*NU-1] for k in range(3)],-1); q=q+mv
def hoodw(p):
    v=p['v']; yy=v[:,1]; hdw=ss(1.470,1.590,yy); nk=(1-hdw)*ss(1.42,1.53,yy)*.6; sd=ss(.10,.22,np.abs(v[:,0]))*.45*(1-hdw); W_=np.zeros((len(yy),len(BN))); W_[:,IX['Head']]=hdw; W_[:,IX['neck_01']]=nk; W_[:,IX['clavicle_l']]=sd*(v[:,0]>0); W_[:,IX['clavicle_r']]=sd*(v[:,0]<0); W_[:,IX['spine_03']]=np.clip(1-hdw-nk-sd,0,1); W_/=W_.sum(1,keepdims=True)
    d_,i_=KH.query(v,k=10); w_=1/(d_+.01)**2; w_/=w_.sum(1,keepdims=True); S_=(hau[2][i_]*w_[...,None]).sum(1); m_=(np.maximum(ss(.050,.140,np.abs(v[:,0])),ss(1.53,1.42,yy))*(1-hdw))[:,None]; p['W']=W_*(1-m_)+S_*m_
q=q[:,::-1] if np.cross(q[30,1+NU//2]-q[30,NU//2],q[31,NU//2]-q[30,NU//2])@np.array([0,0,-1.])<0 else q; grid(q,mat='mail',W=HD,edges='',item='helm',tag='mail'); hoodw(PL[-1])
kh=cKDTree(PL[-1]['v']); HW=PL[-1]['W']          # the coat's shoulder pieces move with the hood that covers them
for p in PL:
    if p['tag']=='yoke':
        d_,i_=kh.query(p['v'],k=6); w_=1/(d_+.004)**2; w_/=w_.sum(1,keepdims=True); d2,i2=KH_.query(p['v'],k=8); w2=1/(d2+.008)**2; w2/=w2.sum(1,keepdims=True); z_=(p['v'][:,2]-p['ends'][0])/(p['ends'][1]-p['ends'][0]); e_=(1-ss(.10,.38,z_)*(1-ss(.62,.90,z_)))[:,None]; p['W']=(hau[2][i2]*w2[...,None]).sum(1)*(1-e_)+p['Wc']*e_; p['v']=p['v']-np.c_[0*z_,.003*(1-e_[:,0]),0*z_]
# a soft leather binding round the face
b_=np.linspace(0,2*np.pi,65); ym=.5*(lo+hi_+.02); yh=.5*(hi_+.02-lo); yb=ym+yh*np.sin(b_)*.985; ab=op(yb)*np.sign(np.cos(b_)+1e-9); hb=np.interp(yb,[1.56,1.60,1.65,1.70,1.74],[.088,.089,.0965,.0985,.090]); fb=np.interp(yb,[1.555,1.58,1.60,1.65,1.70,1.74],[.114,.123,.128,.133,.119,.106]); cb=np.stack([np.sin(ab)*hb,yb,np.cos(ab)*fb],-1); cb[-1]=cb[0]
for i in range(2): cb[:-1]=.5*cb[:-1]+.25*np.roll(cb[:-1],1,0)+.25*np.roll(cb[:-1],-1,0); cb[-1]=cb[0]
oc=nrm(cb-np.array([0,1.690,0.])); tg=nrm(np.gradient(cb,axis=0)); si=nrm(np.cross(tg,oc)); ph=np.linspace(0,2*np.pi,9); P=cb[None]+.0042*(np.cos(ph)[:,None,None]*oc[None]+np.sin(ph)[:,None,None]*si[None]); 
if np.cross(P[0,1]-P[0,0],P[1,0]-P[0,0])@(P[0,0]-cb[0])<0: P=P[:,::-1]
grid(P,mat='leather',W=HD,edges='',trim=0,item='helm',tag='bind')
# the kettle hat: a round skull and a broad brim beaten out of one plate, a riveted band
RIM,APX=1.741,1.872
def sk(y,a,off=0.):
    t=np.clip((y-RIM)/(APX-RIM),0,1); k=np.sqrt(np.clip(1-t**2.15,0,1)); f=np.cos(a); return np.stack([np.sin(a)*(.1085*k+off),y+0*a,.004-.006*t+f*(np.where(f>0,.1245,.1175)*k+off)],-1)
v,u=UV(26,73); a=-np.pi+2*np.pi*u; tt=1-(1-v)**2.; P_=sk(RIM+(APX-.0003-RIM)*tt,a); grid(P_ if np.cross(P_[8,37]-P_[8,36],P_[9,36]-P_[8,36])@Z>0 else P_[:,::-1],W=HD,edges='',trim=0,close=True,item='helm',tag='skullc',th=.003)
v,u=UV(12,73); a=-np.pi+2*np.pi*u; w_=.058*(1-v); P_=sk(np.full_like(v,RIM),a,w_); P_[...,1]=RIM+.004-.025*(1-v)**1.35+.004*np.cos(a)*(1-v)+.0012*np.sin(a*5+1)*(1-v); P_=P_ if np.cross(P_[5,37]-P_[5,36],P_[6,36]-P_[5,36])@np.array([0,1.,0])>0 else P_[:,::-1]; grid(P_,W=HD,edges='v',close=True,item='helm',tag='brim',th=.003,**(E_|dict(trim=.0045,lift=.0018)))
v,u=UV(5,73); a=-np.pi+2*np.pi*u; P_=sk(RIM+.003+.020*v,a,.0028); grid(P_ if np.cross(P_[2,37]-P_[2,36],P_[3,36]-P_[2,36])@Z>0 else P_[:,::-1],W=HD,edges='vV',close=True,item='helm',tag='brow',**(E_|dict(trim=.003,lift=.0010)))
for i in range(16):
    aa=2*np.pi*(i+.5)/16; stud(sk(np.array(RIM+.013),np.array(aa),.0040),[np.sin(aa),0,np.cos(aa)],.0044,HD,'helm','steel')
# ================= hose of mail, tied under the knee
GY=.455       # where the leather tie sits, under the knee
def slim_lg(v):
    v=v.copy(); s=np.sign(v[:,0]); y=v[:,1]; k=np.interp(y,[.12,.20,.32,.45,.55,.70,.88],[1.10,1.18,1.17,1.15,1.14,1.15,1.03]); cx,c2=s*np.interp(y,[.1,.53,.75,.93],[.095,.089,.092,.092]),np.interp(y,[.104,.35,.53,.93],[-.036,-.018,.0,.006]); hip=ss(.80,.90,y); k=k*(1-hip)+hip*.95; cx=cx*(1-hip); v[:,0]=cx+(v[:,0]-cx)*k; v[:,2]=c2+(v[:,2]-c2)*k; return v
def fold_lg(v):
    y=v[:,1]; th=np.arctan2(np.abs(v[:,0])-.092,v[:,2]); return .0034*np.sin(y*88+1.8*np.sin(th)+1.3*np.sin(2*th+1)+np.sign(v[:,0])*.6)*(.8*np.exp(-((y-.50)/.075)**2)+1.1*np.exp(-((y-.205)/.07)**2)+.30)*ss(.86,.74,y)
arm3=np.zeros(len(BV),bool); arm3=np.array([any(q in BN[k] for q in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')) for k in BW.argmax(1)])
hose=drape(lambda v:(v[:,1]<.985)&(v[:,1]>.128)&~arm3,lambda v:.0215-.0165*ss(.76,.89,v[:,1])-.004*ss(.90,.95,v[:,1])+.007*ss(.235,.165,v[:,1])-.013*np.exp(-((v[:,1]-GY)/.013)**2)+.010*np.exp(-((v[:,1]-GY-.040)/.026)**2)+.004*np.exp(-((v[:,1]-GY+.035)/.030)**2),slim_lg,24,fold_lg)
def ch_lg(c):
    s=c[:,0]>0; o=[]
    for q in(0,1):
        for h in(0,1):
            m=(s==bool(q))&((c[:,2]<np.interp(c[:,1],[.104,.35,.53,.93],[-.036,-.018,.0,.006]))==bool(h)); o.append((m,(lambda q,h:lambda v:np.c_[np.arctan2((v[:,0]-(2*q-1)*lcx(v[:,1]))*(1-2*h),(v[:,2]-np.interp(v[:,1],[.104,.35,.53,.93],[-.036,-.018,.0,.006]))*(1-2*h))*.075,v[:,1]])(q,h)))
    return o
put(*hose,ch_lg,'legs')
first=len(PL); isl=np.array([any(s in BN[k] for s in('thigh_l','calf_l','foot_l')) for k in w3]); LV=hose[0][hose[0][:,0]>.004]; lc=lambda y:np.array([lcx(y),y,np.interp(y,[.104,.35,.53,.93],[-.036,-.018,.0,.006])]); gf=tube(lc,Y,Z,LV,np.linspace(.40,.52,14))
af=tube(lc,Y,Z,np.vstack([LV[LV[:,1]<.24],LV[LV[:,1]<.150]-[0,.018,0]]),np.linspace(.118,.20,10)); out(af,.112,.165,7,-np.pi,np.pi,41,lambda v,u,a:.0010+.0040-.0115*ss(.72,1.,v)+.0015*(1-v)**2+.0010*np.sin(a*7)*(1-v),True,mat='mail',W=wt(calf_l=.75,foot_l=.25),trim=0,edges='',tag='mail',item='legs')
mirror(first)
# the leather tie under the knee, its ends hanging on the outside
first=len(PL); KL=cKDTree(LV); LW=hose[2][hose[0][:,0]>.004]
def legw(p):
    d_,i_=KL.query(p['v'],k=8); w_=1/(d_+.006)**2; w_/=w_.sum(1,keepdims=True); p['W']=(LW[i_]*w_[...,None]).sum(1)
out(gf,GY-.0085,GY+.0085,4,-np.pi,np.pi,49,lambda v,u,a:.0035+.0012*np.sin(np.pi*v),True,mat='leather',W=wt(calf_l=1),trim=0,edges='',tag='belt',item='legs'); legw(PL[-1])
for a0,l0,tw in((1.18,.085,.010),(1.34,.066,-.008)):
    v,u=UV(9,4); y=GY+.004-l0*v; a=a0+tw*np.sin(v*3)*4+(u-.5)*.13; P=gf(np.clip(y,.402,.518),a,.0075+.004*np.sin(v*np.pi)); P[...,1]=y; grid(face(P,[1,0,0]),mat='leather',W=wt(calf_l=1),trim=0,edges='',tag='belt',item='legs',th=.002); legw(PL[-1])
v,u=UV(6,6); P=gf(GY-.012+.024*v,1.26+(u-.5)*.30,.0075+.004*np.sin(np.pi*v)*np.sin(np.pi*u)); grid(face(P,[1,0,0]),mat='leather',W=wt(calf_l=1),trim=0,edges='',tag='belt',item='legs',th=.002); legw(PL[-1])
mirror(first)
if __name__=='__main__':
    import pickle; pickle.dump([{k:x for k,x in p.items() if k not in('surf','of')}|{'of':next((i for i,z in enumerate(PL) if z is p.get('of')),-1)} for p in PL],open('mailset/pl.pkl','wb'))
    from collections import Counter; c=Counter()
    for p in PL: c[p['item']]+=len(p['t'])
    print(len(PL),dict(c),'bad',sum(~np.isfinite(p['v']).all() or not np.isfinite(p['W']).all() for p in PL)); show(PL,'mail',int(sys.argv[1]) if len(sys.argv)>1 else 0)
