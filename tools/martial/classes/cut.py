"""Cuts the cloth: robe (Mystic) and surcoat (Vanguard) as distance fields in the sculpt's shaping pose (arms lowered). -> <name>_sdf.npz"""
import sys,os; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np; from scipy.spatial import cKDTree; from rigdef import *
OUT='../classes/'; BM=np.load('BM.npy'); d=np.load('body1.npz'); V=d['vs'].astype(float); W=d['W']; T=tris(d['li'],d['ls'],d['lt'])
J=lambda b:(BM[IX[b]]@np.append(UJ[b],1))[:3]
sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
n=np.zeros_like(V); fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])
for k in range(3): np.add.at(n,T[:,k],fn)
n/=np.linalg.norm(n,axis=1,keepdims=True)
arm=np.array([any(s in b for s in('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')) for b in BN]); aw=W[:,arm].sum(1); hd=W[:,IX['Head']]
sel=(aw<.55)&(hd<.5)&(V[:,1]>.80); K=cKDTree(V[sel]); Vs,Ns=V[sel],n[sel]
def body(p): q,i=K.query(p,k=6,workers=8); w=1/(q+2e-3)**2; w/=w.sum(1,keepdims=True); return (((p[:,None]-Vs[i])*Ns[i]).sum(2)*w).sum(1)
hn=W[:,[k for k,b in enumerate(BN) if 'hand' in b or any(f in b for f in('index','middle','ring','pinky','thumb'))]].sum(1); fs=(hn<.6)&(hd<.5)&(V[:,1]>.80); 
import scipy.sparse as sp
E_=np.unique(np.sort(np.vstack([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1),axis=0); A_=sp.coo_matrix((np.ones(len(E_)*2),(np.r_[E_[:,0],E_[:,1]],np.r_[E_[:,1],E_[:,0]])),(len(V),)*2).tocsr(); A_=sp.diags(1/np.maximum(np.asarray(A_.sum(1)).ravel(),1))@A_
VS=V.copy(); trunk=(np.clip(1-aw*1.4,0,1)*np.clip((V[:,1]-.8)/.1,0,1)*np.clip((1.47-V[:,1])/.05,0,1))[:,None]       # thick wool bridges the muscles: measured from a softened trunk
for _ in range(260): VS=VS+trunk*.6*(A_@VS-VS)
VS=VS+n*np.maximum(((V-VS)*n).sum(1),0)[:,None]*.5
nS=np.zeros_like(VS); fS=np.cross(VS[T[:,1]]-VS[T[:,0]],VS[T[:,2]]-VS[T[:,0]])
for k in range(3): np.add.at(nS,T[:,k],fS)
nS/=np.maximum(np.linalg.norm(nS,axis=1,keepdims=True),1e-12); KF=cKDTree(VS[fs]); Vf,Nf=VS[fs],nS[fs]
def full(p): q,i=KF.query(p,k=6,workers=8); w=1/(q+2e-3)**2; w/=w.sum(1,keepdims=True); return (((p[:,None]-Vf[i])*Nf[i]).sum(2)*w).sum(1)
def cone(p,pts,rad):
    out=np.full(len(p),9.)
    for a,b,ra,rb in zip(pts[:-1],pts[1:],rad[:-1],rad[1:]):
        ab=b-a; t=np.clip(((p-a)@ab)/(ab@ab),0,1); out=np.minimum(out,np.linalg.norm(p-a-t[:,None]*ab,axis=1)-(ra+(rb-ra)*t))
    return out
def skirt(p,ys,hw,hf,cz):
    y=p[:,1]; a=np.interp(y,ys,hw); b=np.interp(y,ys,hf); z=p[:,2]-np.interp(y,ys,cz); q=np.hypot(p[:,0]/a,z/b); return (q-1)*np.minimum(a,b)
def field(name,f,lo,hi,h):
    ax=[np.arange(l,u+h,h) for l,u in zip(lo,hi)]; g=np.stack(np.meshgrid(*ax,indexing='ij'),-1); s=g.shape[:3]; v=f(g.reshape(-1,3)).reshape(s); np.savez(OUT+name+'_sdf.npz',f=v.astype(np.float32),lo=np.array(lo),h=h); print(name,s,v.min())
S,E,H_=J('upperarm_l'),J('lowerarm_l'),J('hand_l'); print('shoulder',S.round(3),'elbow',E.round(3),'wrist',H_.round(3))
def robe(p):
    q=np.abs(p[:,0])[:,None]*[1,0,0]+p*[0,1,1]; drop=np.array([0,-.012,0]); ax=(H_-E)/np.linalg.norm(H_-E); far=H_+ax*.02; past=(q-far)@ax
    t=full(p)-.030; near=np.linalg.norm(q-H_,axis=1)<.22; t=np.where(near,np.maximum(t,past),t)
    sl=cone(q,[S+[.0,-.01,0],E+[.006,-.004,0],(E+H_)/2+[.012,-.006,-.004],far+[.022,-.030,-.006]],[.084,.080,.108,.134]); up=smin(t,sl,.03)
    th=np.arctan2(p[:,0],p[:,2]); wv=(np.sin(8*th+.6)+.7*np.sin(13*th+2.1+.5*np.sin(2*th)))*.0150*np.clip((.93-p[:,1])/.5,0,1)
    sk=wv+skirt(p,[.0,.10,.50,.86,1.02,1.10,1.20],[.315,.302,.266,.234,.210,.200,.150],[.290,.277,.240,.202,.176,.162,.120],[-.020,-.018,-.012,-.006,-.004,-.004,-.004]); sk=np.maximum(sk,p[:,1]-1.13)
    bl=skirt(p,[1.0,1.075,1.13,1.24,1.34,1.42],[.10,.200,.226,.226,.212,.13],[.08,.156,.186,.190,.172,.09],[-.002,0,.002,.002,-.004,-.01]); bl=np.maximum(bl,np.maximum(p[:,1]-1.40,1.05-p[:,1])); up=smin(up,bl,.03)   # it blouses over the rope
    return smin(up,sk,.03)
def coat(p):
    t=body(p)-.036; ab=np.abs(p[:,0]); q=np.abs(p[:,0])[:,None]*[1,0,0]+p*[0,1,1]
    sh=cone(q,[S+[-.05,.012,0],S+(E-S)*.16+[0,.004,0]],[.088,.086]); t=smin(t,sh,.02)
    sk=skirt(p,[.30,.50,.86,1.02,1.10,1.20],[.315,.285,.232,.208,.200,.150],[.275,.246,.198,.174,.164,.120],[-.014,-.012,-.006,-.004,-.004,-.004]); sk=np.maximum(sk,p[:,1]-1.13)
    return smin(t,sk,.03)
KR=None
def ell(p,c,r): q=(p-np.array(c))/np.array(r); k=np.linalg.norm(q,axis=1); return (k-1)*min(r)
def cape(p):      # the hood's own collar, lying on the habit's shoulders
    global KR
    if KR is None:
        R=np.load(OUT+'robe_hi.npz'); rv,rq=R['v'],R['q']; fn=np.cross(rv[rq[:,2]]-rv[rq[:,0]],rv[rq[:,3]]-rv[rq[:,1]]); rn=np.zeros_like(rv); [np.add.at(rn,rq[:,k],fn) for k in range(4)]; rn/=np.linalg.norm(rn,axis=1,keepdims=True)+1e-9; rn*=np.sign((rn*(rv-[0,1.2,0])).sum()); k=rv[:,1]>1.15; KR=(cKDTree(rv[k]),rv[k],rn[k])
    q,i=KR[0].query(p,k=24,workers=8); w=1/(q+.012)**2; w/=w.sum(1,keepdims=True); return (((p[:,None]-KR[1][i])*KR[2][i]).sum(2)*w).sum(1)-.016
def hood_up(p):
    skull=ell(p,(0,1.690,-.020),(.122,.158,.152)); brow=ell(p,(0,1.692,.080),(.100,.140,.124)); peak=ell(p,(0,1.775,-.120),(.055,.060,.075)); h=smin(smin(skull,brow,.04),peak,.06)
    neck=cone(p,[np.array([0,1.63,.010]),np.array([0,1.54,.000]),np.array([0,1.47,-.012])],[.128,.134,.168]); h=smin(h,neck,.04); th=np.arctan2(p[:,0],p[:,2]); return smin(h,cape(p),.045)+.004*np.sin(7*th+1)*np.clip((1.66-p[:,1])/.1,0,1)
def hood_down(p):
    a=np.linspace(0,2*np.pi,33); P=[np.array([.112*np.sin(t),1.497-.022*np.cos(t),-.022+.098*np.cos(t)-.012*(1-np.cos(t))]) for t in a]; r=[.021+.011*(1-np.cos(t)) for t in a]; ring=cone(p,P,r)
    q=p.copy(); q[:,1:]=(p[:,1:]-[1.425,-.178])@np.array([[np.cos(.20),-np.sin(.20)],[np.sin(.20),np.cos(.20)]]); pouch=ell(q,(0,0,0),(.135,.112,.052)); tip=ell(q,(0,-.110,-.004),(.062,.060,.036)); w=.0045*np.sin(34*p[:,0]+22*p[:,1]+2*np.sin(9*p[:,1]))+.003*np.sin(60*p[:,1]-18*np.abs(p[:,0]))
    neck=np.hypot(p[:,0]/.082,(p[:,2]+.012)/.090)-1; h=smin(ring,smin(pouch,tip,.05),.035)+w; return smin(np.maximum(h,-neck*.08),cape(p),.030)
if __name__=='__main__':
    which=sys.argv[1:] or ['robe','coat','hood_up','hood_down']
    B={'robe':(robe,(-.60,.02,-.44),(.60,1.62,.42),.010),'coat':(coat,(-.42,.24,-.36),(.42,1.60,.34),.0095),'hood_up':(hood_up,(-.32,1.22,-.34),(.32,1.92,.30),.0075),'hood_down':(hood_down,(-.32,1.20,-.34),(.32,1.66,.30),.0075)}
    for k in which: field(k,*B[k])
if 0:
    field('robe',robe,(-.56,.02,-.42),(.56,1.62,.40),.010); field('coat',coat,(-.42,.24,-.36),(.42,1.60,.34),.0095)
