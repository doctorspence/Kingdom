"""a 12th century set: a long mail shirt split for riding over a quilted coat, a mail hood under a pointed nose-guard helmet,
mail hose tied below the knee. Uses the helpers of knight.py (whose own plates are thrown away here)."""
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
    s=1+(np.interp(np.abs(v[:,0]),[.2,.34,.46,.56,.66],[1.,.94,.97,.94,1.])-1)*arm_; v[:,1]=ax_[0]+(v[:,1]-ax_[0])*s; v[:,2]=ax_[1]+(v[:,2]-ax_[1])*s; return v
def off_up(v):
    x=np.abs(v[:,0]); a=ss(.20,.30,x); body=.012+.012*np.exp(-((v[:,1]-1.035)/.030)**2)-.007*np.exp(-((v[:,1]-.975)/.016)**2); return body*(1-a)+(.0135+.008*ss(.52,.66,x))*a+.009*ss(1.42,1.47,v[:,1])*ss(.19,.12,x)
def folds_up(v):
    x=np.abs(v[:,0]); a=ss(.22,.32,x); th=np.arctan2(v[:,2]-ax_[1],v[:,1]-ax_[0]); sl=.0055*np.sin(x*150+1.6*np.sin(th+x*9)+1.0*np.sin(2*th))*(np.exp(-((x-.475)/.050)**2)+1.1*ss(.60,.67,x)+.35)
    t=np.arctan2(v[:,0],v[:,2]); wa=np.exp(-((v[:,1]-1.02)/.075)**2); bd=.0075*np.sin(t*13+3*np.sin(v[:,1]*24)+1)*wa+.0055*np.sin(v[:,1]*46+2.2*np.abs(np.sin(t))+t*2.)*ss(1.30,1.08,v[:,1])+.0040*np.sin(np.abs(v[:,0])*60-v[:,1]*38)*ss(1.10,1.25,v[:,1]); return sl*a+bd*(1-a)
rn=lambda v:np.hypot(v[:,0]/.074,(v[:,2]+.010)/.080)
hau=drape(lambda v:(v[:,1]>.905)&(np.abs(v[:,0])<.692)&((rn(v)>1)|(v[:,1]<1.47))&((v[:,1]<1.56)),off_up,slim_up,30,folds_up)
hv=hau[0][(np.abs(hau[0][:,0])<.24)&(hau[0][:,1]<1.30)]; hy=np.linspace(.915,1.08,12); _o=shape.V; shape.V=hv; hth,HR=reach(lambda y:np.array([0,y,cz(y)]),Y,Z,np.ones(len(hv),bool),hy,73,.012); shape.V=_o
def girth(y,a,off=0.):       # round the shirt itself, for the belt and the top of the skirt
    y,a=np.broadcast_arrays(np.asarray(y,float),np.asarray(a,float)); r=mc(HR,[np.interp(y,hy,np.arange(12)),(wrap(a)+np.pi)/(2*np.pi)*72],order=1)+off; return np.stack([np.sin(a)*r,y,cz(y)+np.cos(a)*r],-1)
def ch_up(c):
    a=np.abs(c[:,0])>.235; top=~a&(c[:,1]>1.385); s=c[:,0]>0; th=np.arctan2(c[:,0],c[:,2]-cz(c[:,1])); bk=np.abs(th)>np.pi/2; out=[]
    for q in(0,1):
        sd=s==bool(q); 
        for h in(0,1):
            lo=(c[:,1]<ax_[0])==bool(h); out.append((a&sd&lo,(lambda h:lambda v:np.c_[v[:,0],(np.arctan2(v[:,2]-ax_[1],(v[:,1]-ax_[0])*(1-2*h)))*.066])(h)))
    out.append((top,lambda v:np.c_[v[:,0],np.arctan2(v[:,2]+.04,v[:,1]-1.30)*.15]))
    for h in(0,1): out.append((~a&~top&(bk==bool(h)),(lambda h:lambda v:np.c_[np.arctan2(v[:,0]*(1-2*h),(v[:,2]-cz(v[:,1]))*(1-2*h))*.165,v[:,1]])(h)))
    return out
neckline(*hau); put(*hau,ch_up,'chest')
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
grid(turn(skirt(.615,.020,.036,'mail','mail')),mat='mail',W=PEL,edges='',tag='mail'); skw(PL[-1])
grid(turn(skirt(.575,.010,.034,'cloth','quilt',gap=.018)),mat='cloth',W=PEL,edges='v',trim=0,tag='quilt'); skw(PL[-1])
# cuffs of the coat at the wrists, and the thong that ties the sleeve
ax=np.vstack([hau[0][hau[0][:,0]>.55]]+[hau[0][hau[0][:,0]>.675]+[d,0,0] for d in(.02,.04,.06)]); xs=np.linspace(.60,.72,14); wrf=tube(lambda x:np.array([x,1.441,-.067]),X,Y,ax,xs); LA=wt(lowerarm_l=1)
out(wrf,.655,.716,6,-np.pi,np.pi,33,lambda v,u,a:-.011+.0085*ss(.45,.8,v)+.0012*np.sin(a*8),True,mat='cloth',W=LA,edges='',tag='quilt'); PL[-1]['trim']=0
out(wrf,.664,.674,3,-np.pi,np.pi,33,.0025,True,mat='leather',W=LA,trim=0,edges='',tag='strap')
mirror(first)
# belt: a plain strap with an iron buckle and a hanging end
bt=lambda a,yy,o:girth(.972+yy-.012*np.cos(a),a,o-.0055); BWt=wt(pelvis=.75,spine_01=.25)
v,u=UV(5,81); a=-np.pi+2*np.pi*u; grid(bt(a,.040*v-.020,.0205+.0015*np.sin(v*np.pi)),mat='leather',W=BWt,trim=0,edges='',close=True,tag='belt')
v,u=UV(5,9); a=.16+(u-.5)*.30; 
for a0,a1,y0,y1 in((.02,.30,.017,.024),(.02,.30,-.024,-.017),(.02,.052,-.024,.024),(.268,.30,-.024,.024),(.06,.27,-.0025,.0025)):
    v,u=UV(4,9); a=a0+(a1-a0)*u; grid(face(bt(a,y0+(y1-y0)*v,.0265),Z),mat='steel',W=BWt,trim=0,edges='',tag='buckle',th=.004)
v,u=UV(14,5); a=-.10+(u-.5)*.17; P=bt(a,0*a,.026); P[...,1]-=v*.185; P[...,2]+=.010+.030*v**.8; P[...,0]+=-.012*v; P[-1,:,1]+=.012*np.abs(np.linspace(-1,1,5))-.008; grid(face(P,Z),mat='leather',W=wt(pelvis=.55,thigh_r=.45),trim=0,edges='uUV',tag='strap')
# ================= the hood of mail: close round the face, its cape over the shoulders
HD=wt(Head=1); lo,hi_=1.596,1.722                    # the face shows from under the lip to the brow
NV,NU=46,81; v,u=UV(NV,NU); s=1-v; y=1.788-(1.788-1.545)*np.clip(s/.62,0,1); body=np.clip((s-.62)/.38,0,1)
op=lambda y:1.02*np.sqrt(np.clip(1-((y-.5*(lo+hi_+.02))/(.5*(hi_+.02-lo)))**2,0,1))
ao_=op(y); a=ao_+(2*np.pi-2*ao_)*u
hw=np.interp(y,[1.52,1.56,1.60,1.65,1.70,1.74,1.77,1.788],[.094,.088,.089,.0965,.0985,.090,.074,.050]); fr=np.interp(y,[1.52,1.555,1.58,1.60,1.65,1.70,1.74,1.77,1.788],[.098,.104,.112,.114,.110,.113,.104,.088,.060]); bk=np.interp(y,[1.52,1.56,1.60,1.65,1.70,1.74,1.77,1.788],[.110,.098,.090,.096,.106,.102,.086,.055])
f=np.cos(a); T_=np.stack([np.sin(a)*hw,y,f*np.where(f>0,fr,bk)],-1)
rx,rf,rb=.160,.146,.172; B_=np.stack([np.sin(a)*rx,0*a,-.022+f*np.where(f>0,rf,rb)],-1); q=T_+(B_-T_)*(ss(0,1,body)*.35+.65*body)[...,None]
top_=slim_up(BV); n_=BV; KA=hau[0][(hau[0][:,1]>1.30)&(np.abs(hau[0][:,0])<.30)]; KH=cKDTree(hau[0]); ka=cKDTree(KA[:,[0,2]])
ht=np.array([KA[i,1].max() if len(i) else np.nan for i in ka.query_ball_point(q[...,[0,2]].reshape(-1,2),.028)]).reshape(v.shape); hang=1.545-.150*body-.012*np.clip(f,0,1)*body; yq=np.maximum(hang,np.where(np.isfinite(ht)&(body>.12),ht+.0075,-9)); yq=np.minimum(yq,1.560); yq=GF(np.c_[yq[:,:-1],yq[:,:-1],yq[:,:-1]],(1.2,1.8))[:,NU-1:2*NU-1]; k=ss(0,.12,body); q[...,1]=np.where(body>0,y*(1-k)+yq*k,y)
tr_=torso(np.clip(q[...,1],1.30,1.50),a,0.); tr_=np.hypot(tr_[...,0],tr_[...,2]-cz(q[...,1])); r_now=np.hypot(q[...,0],q[...,2]-cz(q[...,1])); up_=np.maximum(tr_+.026-r_now,0)*np.abs(f)**.7*ss(1.50,1.45,q[...,1])*(body>0); up_=GF(np.c_[up_[:,:-1],up_[:,:-1],up_[:,:-1]],(1.,1.4))[:,NU-1:2*NU-1]; q[...,0]+=np.sin(a)*up_; q[...,2]+=f*up_
fo=.0035*np.sin(a*9+2*np.sin(body*5))*ss(.05,.5,body)+.0028*np.sin(q[...,1]*170+2*np.cos(a))*np.exp(-((q[...,1]-1.55)/.030)**2); q[...,0]+=np.sin(a)*fo; q[...,2]+=f*fo; q[...,1]+=.003*np.sin(a*11)*body**2
def hoodw(p):
    v=p['v']; yy=v[:,1]; hdw=ss(1.490,1.560,yy); nk=(1-hdw)*ss(1.42,1.53,yy)*.6; sd=ss(.10,.22,np.abs(v[:,0]))*.45*(1-hdw); W_=np.zeros((len(yy),len(BN))); W_[:,IX['Head']]=hdw; W_[:,IX['neck_01']]=nk; W_[:,IX['clavicle_l']]=sd*(v[:,0]>0); W_[:,IX['clavicle_r']]=sd*(v[:,0]<0); W_[:,IX['spine_03']]=np.clip(1-hdw-nk-sd,0,1); W_/=W_.sum(1,keepdims=True)
    d_,i_=KH.query(v,k=10); w_=1/(d_+.01)**2; w_/=w_.sum(1,keepdims=True); S_=(hau[2][i_]*w_[...,None]).sum(1); m_=(ss(.09,.155,np.abs(v[:,0]))*(1-hdw))[:,None]; p['W']=W_*(1-m_)+S_*m_
q=q[:,::-1] if np.cross(q[30,1+NU//2]-q[30,NU//2],q[31,NU//2]-q[30,NU//2])@np.array([0,0,-1.])<0 else q; grid(q,mat='mail',W=HD,edges='',item='helm',tag='mail'); hoodw(PL[-1])
# a soft leather binding round the face
b_=np.linspace(0,2*np.pi,65); ym=.5*(lo+hi_+.02); yh=.5*(hi_+.02-lo); yb=ym+yh*np.sin(b_)*.985; ab=op(yb)*np.sign(np.cos(b_)+1e-9); hb=np.interp(yb,[1.56,1.60,1.65,1.70,1.74],[.088,.089,.0965,.0985,.090]); fb=np.interp(yb,[1.555,1.58,1.60,1.65,1.70,1.74],[.104,.112,.114,.110,.113,.104]); cb=np.stack([np.sin(ab)*hb,yb,np.cos(ab)*fb],-1); cb[-1]=cb[0]
for i in range(2): cb[:-1]=.5*cb[:-1]+.25*np.roll(cb[:-1],1,0)+.25*np.roll(cb[:-1],-1,0); cb[-1]=cb[0]
oc=nrm(cb-np.array([0,1.655,0.])); tg=nrm(np.gradient(cb,axis=0)); si=nrm(np.cross(tg,oc)); ph=np.linspace(0,2*np.pi,9); P=cb[None]+.0042*(np.cos(ph)[:,None,None]*oc[None]+np.sin(ph)[:,None,None]*si[None]); 
if np.cross(P[0,1]-P[0,0],P[1,0]-P[0,0])@(P[0,0]-cb[0])<0: P=P[:,::-1]
grid(P,mat='leather',W=HD,edges='',trim=0,item='helm',tag='bind')
# the helmet: one pointed skull, a riveted brow band, a nose guard
RIM,APX=1.708,1.905
def sk(y,a,off=0.):
    t=np.clip((y-RIM)/(APX-RIM),0,1); k=(1-t**1.55)**.80; f=np.cos(a); w=wrap(a); return np.stack([np.sin(a)*(.1075*k+off),y+.010*np.where(f<0,f,0)*(1-t)*1.2,.004*(1-t)-.006*t+f*(np.where(f>0,.1235,.1165)*k+off)+.0045*np.exp(-(w/.16)**2)*(1-t)**.4*np.sqrt(np.clip(t*8,0,1))],-1)
v,u=UV(26,73); a=-np.pi+2*np.pi*u; tt=1-(1-v)**1.7; P_=sk(RIM+(APX-.0004-RIM)*tt,a); grid(P_ if np.cross(P_[8,37]-P_[8,36],P_[9,36]-P_[8,36])@Z>0 else P_[:,::-1],W=HD,edges='',trim=0,close=True,item='helm',tag='skullc',th=.003)
v,u=UV(5,73); a=-np.pi+2*np.pi*u; grid(sk(RIM-.003+.026*v,a,.0032),W=HD,edges='vV',close=True,item='helm',tag='brow',**(E_|dict(trim=.0035,lift=.0012)))
v,u=UV(18,9); yn=1.648+(1.752-1.648)*v; wn=.0125+.0045*np.exp(-((yn-1.648)/.020)**2)+.017*np.exp(-((yn-1.722)/.012)**2); x=(u-.5)*2*wn; zn=np.interp(yn,[1.648,1.675,1.700,1.715,1.752],[.1435,.1405,.1375,.1345,.1330]); zz=np.where(yn>1.712,sk(np.maximum(yn,1.712),0*yn,.0068)[...,2],zn); zn=GF(np.where(yn>1.712,zz,zn),(1.2,0)); P=np.stack([x,yn,zn-.35*x*x/.02-.0035*np.abs(u-.5)*2],-1); P[0,:,1]+=.004*(np.linspace(-1,1,9)**2); grid(face(P,Z),W=HD,edges='uvUV',item='helm',tag='nasal',**(E_|dict(trim=.0032,lift=.0014)))
for i in range(14):
    aa=2*np.pi*(i+.5)/14; stud(sk(np.array(RIM+.010),np.array(aa),.0045),[np.sin(aa),0,np.cos(aa)],.0046,HD,'helm','steel')
for yy,xx in((1.722,.014),(1.722,-.014),(1.741,0.)): stud(sk(np.array(yy),np.array(xx/.12),.0085),Z,.0040,HD,'helm','steel')
# ================= hose of mail, tied under the knee
def slim_lg(v):
    v=v.copy(); s=np.sign(v[:,0]); y=v[:,1]; k=np.interp(y,[.12,.20,.32,.45,.55,.70,.88],[1.02,1.02,.95,.94,.94,.92,.95]); cx,c2=s*np.interp(y,[.1,.53,.75,.93],[.095,.089,.092,.092]),np.interp(y,[.104,.35,.53,.93],[-.036,-.018,.0,.006]); hip=ss(.80,.90,y); k=k*(1-hip)+hip*.95; cx=cx*(1-hip); v[:,0]=cx+(v[:,0]-cx)*k; v[:,2]=c2+(v[:,2]-c2)*k; return v
def fold_lg(v):
    y=v[:,1]; th=np.arctan2(np.abs(v[:,0])-.092,v[:,2]); return .0036*np.sin(y*140+1.5*np.sin(th)+1.1*np.sin(2*th+1))*(np.exp(-((y-.555)/.045)**2)+1.2*np.exp(-((y-.185)/.05)**2)+.30)-.004*np.exp(-((y-.462)/.012)**2)
arm3=np.zeros(len(BV),bool); arm3=np.array([any(q in BN[k] for q in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')) for k in BW.argmax(1)])
hose=drape(lambda v:(v[:,1]<.985)&(v[:,1]>.128)&~arm3,lambda v:.0125-.0085*ss(.80,.90,v[:,1])-.004*ss(.90,.95,v[:,1])+.019*ss(.235,.165,v[:,1]),slim_lg,24,fold_lg)
def ch_lg(c):
    s=c[:,0]>0; o=[]
    for q in(0,1):
        for h in(0,1):
            m=(s==bool(q))&((c[:,2]<np.interp(c[:,1],[.104,.35,.53,.93],[-.036,-.018,.0,.006]))==bool(h)); o.append((m,(lambda q,h:lambda v:np.c_[np.arctan2((v[:,0]-(2*q-1)*lcx(v[:,1]))*(1-2*h),(v[:,2]-np.interp(v[:,1],[.104,.35,.53,.93],[-.036,-.018,.0,.006]))*(1-2*h))*.075,v[:,1]])(q,h)))
    return o
put(*hose,ch_lg,'legs')
first=len(PL); isl=np.array([any(s in BN[k] for s in('thigh_l','calf_l','foot_l')) for k in w3]); LV=hose[0][hose[0][:,0]>.004]; lc=lambda y:np.array([lcx(y),y,np.interp(y,[.104,.35,.53,.93],[-.036,-.018,.0,.006])]); gf=tube(lc,Y,Z,LV,np.linspace(.40,.52,14))
out(gf,.452,.472,4,-np.pi,np.pi,41,.0020,True,mat='leather',W=wt(calf_l=1),trim=0,edges='',tag='strap',item='legs')
af=tube(lc,Y,Z,np.vstack([LV[LV[:,1]<.24],LV[LV[:,1]<.150]-[0,.018,0]]),np.linspace(.118,.20,10)); out(af,.121,.150,5,-np.pi,np.pi,41,lambda v,u,a:.0030+.0012*np.sin(v*np.pi),True,mat='leather',W=wt(calf_l=.75,foot_l=.25),trim=0,edges='',tag='strap',item='legs')
v,u=UV(9,4); aa=1.05; P=np.stack([gf(np.full((9,4),.462),aa+(u-.5)*.17,.0050)[...,i] for i in range(3)],-1); P[...,1]-=v*.075; P[...,0]+=.006*np.sin(v*3); P[...,2]+=.004*v; grid(face(P,[.8,0,.5]),mat='leather',W=wt(calf_l=1),trim=0,edges='',item='legs',tag='strap')
mirror(first)
if __name__=='__main__':
    import pickle; pickle.dump([{k:x for k,x in p.items() if k not in('surf','of')}|{'of':next((i for i,z in enumerate(PL) if z is p.get('of')),-1)} for p in PL],open('mailset/pl.pkl','wb'))
    from collections import Counter; c=Counter()
    for p in PL: c[p['item']]+=len(p['t'])
    print(len(PL),dict(c),'bad',sum(~np.isfinite(p['v']).all() or not np.isfinite(p['W']).all() for p in PL)); show(PL,'mail',int(sys.argv[1]) if len(sys.argv)>1 else 0)
