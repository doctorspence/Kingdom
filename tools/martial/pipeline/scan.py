"""Our head wearing any of the scanned model's faces. face(w) gives the scan mesh in game space; Wear(p,n) carries it to our points."""
from reg import *
Rg=np.load('reg.npz'); F0,S_,R_,T_=Rg['F'],float(Rg['s']),Rg['R'],Rg['t']
BALL=[slice(21451,22221),slice(23021,23791)]
def raw(w): w=np.asarray(w,float); return (N0_+np.tensordot(w,D_[:len(w)],1))@R_.T*S_+T_
def ballfit(v,i): b=v[BALL[i]]; A=np.c_[2*b,np.ones(len(b))]; q=np.linalg.lstsq(A,(b*b).sum(1),rcond=None)[0]; return q[:3],np.sqrt(q[3]+q[:3]@q[:3])
EYE0,ER0=ballfit(raw(np.zeros(1)),0)
def face(w,eyes=True):
    """every face looks out of the same two eyes: moved as a whole to their height, then softly to their width"""
    v=raw(w); c=[ballfit(v,i)[0] for i in(0,1)]; v=v+np.array([0,EYE0[1]-(c[0][1]+c[1][1])/2,EYE0[2]-(c[0][2]+c[1][2])/2]); 
    if eyes:
        for i,sx in((0,1),(1,-1)):
            c=ballfit(v,i)[0]; g=np.exp(-((v-c)*[1/.022,1/.017,1/.05])**2 @ np.ones(3)); v=v+g[:,None]*(EYE0*[sx,1,1]-c)
    return v
def cavity(p,n):
    """points inside the nostrils: looking straight out from them, there is more nose in the way"""
    out=np.zeros(len(p),bool); i=np.where((np.abs(p[:,0])<.021)&(p[:,1]>1.630)&(p[:,1]<1.662)&(p[:,2]>.080)&(p[:,2]<.118))[0]; c=V0[T0].mean(1); t=T0[(np.abs(c[:,0])<.024)&(c[:,1]>1.625)&(c[:,1]<1.668)&(c[:,2]>.075)]
    A=V0[t[:,0]]; e1=V0[t[:,1]]-A; e2=V0[t[:,2]]-A
    for a in range(0,len(i),400):
        j=i[a:a+400]; o=p[j]+n[j]*.0006; d=n[j]; h=np.cross(d[:,None],e2[None]); de=(e1*h).sum(-1); de=np.where(np.abs(de)<1e-14,1e-14,de); s_=o[:,None]-A; u=(s_*h).sum(-1)/de; q=np.cross(s_,e1[None]); v=(d[:,None]*q).sum(-1)/de; tt=(e2*q).sum(-1)/de; out[j]=((u>0)&(v>0)&(u+v<1)&(tt>0)&(tt<.013)).any(1)
    return out
class Wear:
    def __init__(s,p,n,inner=None):
        KDt=cKDTree(F0[TE].mean(1)); f,b,d=closest(p,F0,TE,KDt,16); fn=vn(F0,TE); nn=nrm((fn[TE[f]]*b[...,None]).sum(1)); ok=(d<.004)&((nn*n).sum(1)>.2)
        if inner is not None: ok&=~inner
        ok&=~cavity(p,n)
        s.f,s.b,s.ok,s.p=TE[f],b,ok,p; k=cKDTree(p[ok]); dd,i=k.query(p[~ok],k=8); g=1/(dd+3e-4)**2; s.i,s.g=i,g/g.sum(1,keepdims=True)
        s.fade=sst(1.520,1.590,p[:,1]+.35*np.clip(.02-p[:,2],0,.10)); r=np.linalg.norm((p*[1,1,1]-np.c_[np.sign(p[:,0])*.0135,np.full(len(p),1.6455),np.full(len(p),.1030)])/[.011,.013,.013],axis=1); s.nose=np.where(r<1)[0]; dd,s.nk=cKDTree(p).query(p[s.nose],k=min(40,len(p))); g=np.exp(-(dd/.0026)**2)*ok[s.nk]+1e-6; s.ng=g/g.sum(1,keepdims=True); s.nw=np.clip((1-r[s.nose])*2.5,0,1)
    def __call__(s,v,raw=False):
        d=np.zeros_like(s.p); q=(v[s.f]*s.b[...,None]).sum(1); d[s.ok]=(q-s.p)[s.ok]; d[~s.ok]=(d[s.ok][s.i]*s.g[...,None]).sum(1)
        if raw: return d
        r,w=noser(s.p); i=np.where(w>0)[0]; d[i]=d[i]*(1-w[i,None])+w[i,None]*nosefield(v)(s.p[i])
        return d*s.fade[:,None]
def noser(p): q=p-[0,1.6475,.104]; r=np.linalg.norm(q/np.c_[np.full(len(p),.034),np.where(q[:,1]<0,.0165,.024),np.full(len(p),.032)],axis=1); return r,np.clip((1.45-r)/.4,0,1)
_NF={}
def nosefield(v):
    """the lower nose moves as one smooth whole, never torn at the folds of its wings: a soft spline through the points that were matched well"""
    from scipy.interpolate import RBFInterpolator as RB
    k=v[LM[30]].tobytes()+v[LM[8]].tobytes()
    if k not in _NF:
        W=wearer(V0,N0); d=W(v,True); c=np.where(W.ok&(noser(V0)[0]<2.0))[0]; med=np.median(d[cKDTree(V0).query(V0[c],k=20)[1]],1); f=np.linalg.norm((np.abs(V0[c])-[.0165,1.6495,.100])/[.0075,.0085,.0095],axis=1); c=c[(np.linalg.norm(d[c]-med,axis=1)<.0015)&(f>1)]
        F=lambda c:RB(V0[c]*1000,d[c]*1000,kernel='thin_plate_spline',smoothing=60.)
        for cut in(2.,1.2): e=np.linalg.norm(F(c)(V0[c]*1000)-d[c]*1000,axis=1); c=c[e<cut]
        g=F(c); _NF[k]=lambda p:g(p*1000)/1000
    return _NF[k]
def inner0(): return ~SEEN
# how manly: jaw, brow, nose, chin against the eyes (each in standard deviations of the model)
def gauge():
    f=lambda v:np.array([v[LM[12]][0]-v[LM[4]][0],v[LM[10]][0]-v[LM[6]][0],(v[LM[19]]+v[LM[24]])[2]/2-(v[LM[38]]+v[LM[43]])[2]/2,v[LM[27]][1]-v[LM[33]][1],v[LM[35]][0]-v[LM[31]][0],v[LM[8]][2]-v[LM[57]][2],v[LM[57]][1]-v[LM[8]][1],v[LM[51]][1]-v[LM[57]][1],(v[LM[37]]-v[LM[41]])[1],(v[LM[19]]-v[LM[37]])[1],v[LM[30]][2]-v[LM[33]][2],v[LM[14]][0]-v[LM[2]][0],v[LM[54]][0]-v[LM[48]][0],v[LM[27]][2]-v[LM[39]][2]])
    m=f(N0_); J=np.stack([f(N0_+D_[k])-m for k in range(100)],1); return m,J
GN=['jaw','chinw','brow out','nose long','nose wide','chin out','chin tall','lips','eye open','brow high','nose tip','cheek w','mouth w','bridge']
def ask(want,seed=None,temp=.6,K=60):
    """the likeliest face that has these measures (in standard deviations); a seed adds one person's own character"""
    m,J=gauge(); J=J[:,:K]/np.linalg.norm(J[:,:K],axis=1,keepdims=True); i=[GN.index(k) for k in want]; A=J[i]; y=np.array([want[k] for k in want]); r=np.zeros(K) if seed is None else np.random.default_rng(seed).standard_normal(K)*temp
    return r+A.T@np.linalg.solve(A@A.T+.12*np.eye(len(i)),y-A@r)
MAN={'jaw':1.0,'chinw':.8,'brow out':1.3,'nose long':.7,'chin out':.6,'chin tall':.7,'lips':-.7,'eye open':-.5,'brow high':-1.2,'nose wide':-.2,'nose tip':.6,'bridge':.9}
HERO=ask({**MAN,'nose wide':-.2,'bridge':.5,'cheek w':-1.5,'jaw':.4,'chin out':.7,'chinw':.9,'lips':-.3,'nose long':.1,'nose tip':-.6,'eye open':-1.0,'brow out':1.6},seed=12,temp=.8)
# the head shapes of the character creator, each a person of their own
WHO=[({'chin tall':1.6,'nose long':1.6,'cheek w':-1.3,'jaw':-.3},28),({'cheek w':1.6,'jaw':1.4,'chin tall':-.6,'nose long':-.5},3),({'jaw':1.9,'chinw':1.7,'brow out':1.5,'cheek w':.3},25),({'jaw':-1.1,'cheek w':.6,'chinw':-1.0},41),
    ({'jaw':1.9,'chin tall':.6,'lips':-.8},11),({'cheek w':-1.4,'jaw':-.7,'bridge':1.3},22),({'brow out':2.3,'brow high':-1.9,'jaw':1.2},30),({'jaw':-.6,'chin tall':1.0,'brow high':1.0},7),({'cheek w':-2.0,'nose long':1.2,'nose tip':1.2,'bridge':1.5},8),({'cheek w':1.6,'jaw':-.2,'nose wide':.8},5),
    ({'brow out':1.3,'bridge':.8,'eye open':.45,'brow high':-.9,'nose long':.2,'chin tall':.5,'jaw':1.25,'cheek w':-.3,'lips':-.5,'chin out':1.0,'nose wide':-.1,'chinw':1.1},61,.85)]      # 11: the Mystic, firm jaw and a level look
_W={}
def wearer(p,n):
    k=(len(p),float(p[0,1]),float(p[-1,1]))
    if k not in _W: inn=inner0() if len(p)==len(V0) else inner0()[cKDTree(V0).query(p)[1]]; _W[k]=Wear(p,n,inn)
    return _W[k]
def lipline(v): a=[LM[k] for k in(60,61,62,63,64)]; b=[LM[k] for k in(60,67,66,65,64)]; return (v[a]+v[b])/2
def worn(p,n):
    v=face(HERO); d=wearer(p,n)(v)
    M=lipline(v); q=p+d; X=np.r_[M[0,0]-.01,M[:,0],M[-1,0]+.01]; Y=np.r_[M[0,1],M[:,1],M[-1,1]]; o=np.argsort(X); y=np.interp(q[:,0],X[o],Y[o]); k=np.exp(-((p[:,1]-yline(p[:,0]))/.0022)**2)*sst(.030,.026,np.abs(p[:,0]))*(p[:,2]>.090); d[:,1]+=k*(y-q[:,1])*.85   # the lips meet
    return d
def people():
    """for each head shape: how the default head moves to become that person"""
    W=wearer(V0,N0); h=W(face(HERO)); base={'brow out':.8,'bridge':.7,'eye open':-.3,'brow high':-.6}; return {'who%d'%(i+1):W(face(ask({**base,**w},seed=k,temp=(tt or [.95])[0])))-h for i,(w,k,*tt) in enumerate(WHO)}
def photo(p):
    """the skin of a real man (MakeHuman community, CC0) for points of the bare head: colour, a shaven man's colour, fine relief"""
    from PIL import Image; from scipy.ndimage import gaussian_filter as Gf
    KDt=cKDTree(F0[TE].mean(1)); f=[];b=[]
    for i in range(0,len(p),60000): a_,b_,_=closest(p[i:i+60000],F0,TE,KDt,8); f.append(TE[a_]); b.append(b_)
    uv=mhuv(np.vstack(f),np.vstack(b)); rd=lambda n:np.asarray(Image.open(SK_+n).convert('RGB'))/255.
    A=rd('jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png'); S=rd('toigo_light_skin_male_with_eyeliner/young_lightskinned_male_diffuse_Eyeliner.png'); O=rd('jartur69_old_slavic_male_with_genitals_and_beard/Jartur_old_Slavic_Male_with_Genitals_and_beard_lsdif.png')
    g=A.mean(2); hp=np.repeat((g-Gf(g,3.5))[...,None],3,2); go=O.mean(2); ho=np.repeat((go-Gf(go,7))[...,None],3,2); return look(A,uv),look(S,uv),look(hp,uv)[:,0],look(ho,uv)[:,0]
_U=[]
def mhuv(f,b):
    """places on the scan mesh -> places on MakeHuman's skin pictures (worked out for its points, evened out, then spread)"""
    if not _U:
        z=np.load('mhuvmap.npz'); V,Ti,Tu,vt=z['V'],z['Ti'],z['Tu'],z['vt']; t,w,d=closest(z['F'],V,Ti,cKDTree(V[Ti].mean(1)),12); U=(vt[Tu[t]]*w[...,None]).sum(1)
        ed=np.unique(np.sort(np.vstack([TE[:,[0,1]],TE[:,[1,2]],TE[:,[2,0]]]),1),axis=0); ed=ed[np.linalg.norm(U[ed[:,0]]-U[ed[:,1]],axis=1)<.03]; F=F0; free=sst(.016,.026,np.linalg.norm((np.abs(F)*[1,1,1]-[.031,1.690,.088])*[1,1.2,.6],axis=1))*sst(.012,.022,np.linalg.norm((F-[0,1.6163,.105])*[.42,1,.5],axis=1))*sst(.014,.024,np.linalg.norm((F-[0,1.646,.108])*[.9,1,.6],axis=1))*(F[:,2]>-.02)*(.25+.75*sst(.045,.062,np.abs(F[:,0])))
        for _ in range(60):
            m=np.stack([np.bincount(ed.ravel(),U[ed[:,::-1].ravel(),a],len(U)) for a in(0,1)],1); c=np.bincount(ed.ravel(),minlength=len(U)); U=U+(m/np.maximum(c,1)[:,None]-U)*(.6*free*(c>2))[:,None]
        _U.append(U)
    U=_U[0][f]; cut=(U.max(1)-U.min(1)).max(1)>.02; b=np.where(cut[:,None],np.eye(3)[b.argmax(1)],b)   # over a seam of the picture: one side or the other, never the stretch between
    return (U*b[...,None]).sum(1)
SK_='F:/Kingdom-Martial-source/downloads/makehuman_skins02/pack/skins/'
def look(a,uv):   # smooth reading of a picture
    from scipy.ndimage import map_coordinates as mc; H,W=a.shape[:2]; return np.stack([mc(a[...,c],[(1-uv[:,1])*H-.5,uv[:,0]*W-.5],order=1,mode='nearest') for c in range(3)],1)
if __name__=='__main__':
    import sys; from PIL import Image; from quick import clay
    W=Wear(V0,N0,inner0()); Tf=T0[(V0[T0][:,:,1].min(1)>1.5)&(np.abs(V0[T0][:,:,0]).max(1)<.2)]; Tf=Tf[~IN23[Tf].any(1)]; c=np.array([0,1.676,0]); im=[]
    a=np.asarray(Image.open(SK_+'jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png').convert('RGB'))/255.; col=look(a,mhuv(W.f,W.b))**2.2; e=np.vstack([ [0,0,0]]) 
    th=np.linspace(0,1.5,12); ph=np.linspace(0,2*np.pi,25); d=np.stack([np.outer(np.sin(th),np.cos(ph)),np.outer(np.sin(th),np.sin(ph)),np.outer(np.cos(th),np.ones(25))],-1).reshape(-1,3); I=np.arange(300).reshape(12,25); from quick import tri as tq; qb=np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,4); qb=tq(qb); cb=np.where((np.repeat(th,25)<.40)[:,None],np.where((np.repeat(th,25)<.17)[:,None],.004,np.array([[.10,.16,.20]])),np.array([[.55,.50,.45]]))
    M2=dict(MAN,**{'nose wide':-.7,'bridge':1.2}); L=eval(sys.argv[1]) if len(sys.argv)>1 else [ask(M2,seed=k,temp=.75) for k in range(20,32)]
    for w in L:
        fa=face(w); v=V0+W(fa); vv=np.vstack([v]+[EYE0*[s,1,1]+d*(ER0-.0003) for s in(1,-1)]); tt=np.vstack([Tf,qb+len(v),qb+len(v)+300]); cc=np.vstack([col,cb,cb]); im.append(np.hstack([clay(vv,tt,y,c,1650,W=300,H=400,col=cc*1.25) for y in(-12,38)]))
    k=int(sys.argv[2]) if len(sys.argv)>2 else 3; Image.fromarray(np.vstack([np.hstack(im[i:i+k]) for i in range(0,len(im),k)])).save('r/men.png')
