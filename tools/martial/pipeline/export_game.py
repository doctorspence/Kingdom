"""Writes everything the game needs as one binary bundle (bundle.json + bundle.bin) for tools/build_martial.gd."""
import sys; sys.path.insert(0,'.')
import numpy as np,json,pickle,glob,re
from final import *            # F, HVs, T, vr1, Wb, UVT, sec, wnormals, split, rotn ...
import hairgen as H
from hairgen import KD,SK,HV,HN,surf,nrm,follow,cap,roots
out=open('bundle.bin','wb'); J={'pieces':[],'face':[],'cape':{},'bones':BN}; off=0
def put(a,ty):
    global off
    a=np.ascontiguousarray(a,dtype={'f':'<f4','i':'<i4'}[ty]); b=a.tobytes(); out.write(b); r=[off,a.size,ty]; off+=len(b); return r
def top4iw(W): i=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,i,1); return i,w/w.sum(1,keepdims=True)
def surface(v,n,uv,t,W,c=None,shapes=None):
    i,w=top4iw(W); d=dict(v=put(v,'f'),n=put(n,'f'),uv=put(uv,'f'),t=put(np.asarray(t)[:,::-1],'i'),b=put(i,'i'),w=put(w,'f'))
    if c is not None: d['c']=put(c,'f')
    if shapes: d['shapes']={k:[put(a,'f'),put(b,'f')] for k,(a,b) in shapes.items()}
    return d
# ---- clothes, gear and bare sections: one surface per texture set
UVF=lambda u:np.c_[u[:,0],1-u[:,1]]
def palms(f):
    # a fist round a handle presses the pads of the palm together: 5 mm more flesh under the knuckles and at the thumb's root
    from rigdef import REST,IX
    v=f['vr'].copy()
    for s_ in 'lr':
        M=REST[IX['hand_'+s_]]; q=(v-M[:,3])@np.linalg.inv(M[:,:3]).T; m_=1 if s_=='l' else -1; w=f['W'][:,IX['hand_'+s_]]
        ss=lambda a,b,x: np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
        k=ss(.035,.075,q[:,1])*(1-ss(.118,.140,q[:,1]))*(1-ss(.030,.050,np.abs(q[:,2])))*ss(.2,.8,w)*ss(.004,.016,q[:,0]*m_)
        v+=(k*.0055*m_)[:,None]*M[:,0]
        print('palm',s_,(k>.5).sum(),'points')
    return v
by={}
from chunky import chunk; chunk(F)      # the style pass on the shapes
for f in F:
    if f['piece']=='bare_hands': f['vr']=palms(f)
    if f['piece']=='head': continue
    k=('cape' if f['mat']=='cloak' else 'leg_wraps' if f['piece']=='boots' and f['vr'][:,1].min()>.12 else f['piece'],'braies' if f['mat']=='braies' else f['set']); by.setdefault(k,[]).append(f)
for (pc,st),fl_ in sorted(by.items()):
    o=0;A={k:[] for k in('vr','nr','uv','W','t')}
    for f in fl_:
        for k in('vr','nr','uv','W'): A[k].append(f[k])
        A['t'].append(f['t']+o); o+=len(f['vr'])
    A={k:np.concatenate(v) for k,v in A.items()}; J['pieces'].append(dict(piece=pc,set=st,**surface(A['vr'],A['nr'],UVF(A['uv']),A['t'],A['W'])))
# ---- the cape's cloth points: a grid of small bones hanging from the shoulders
i=[k for k,p in enumerate(P) if p['mat']=='cloak'][0]; p=P[i]; g=p['uv']; nu=int((np.abs(g[:,1]-g[0,1])<1e-9).sum()); nv=len(g)//nu; V=p['vr'].reshape(nv,nu,3).copy()
for r_ in range(nv):   # the drape left a bump sticking out at both edges by the elbows: draw it in
    lim=np.interp(r_,[0,6,12,nv-1],[.24,.252,.262,.270])
    for sg_ in(1,-1):
        m_=V[r_,:,0]*sg_>.17; mx=(V[r_,:,0]*sg_).max()
        if mx>lim: V[r_,m_,0]=sg_*(.17+(V[r_,m_,0]*sg_-.17)*(lim-.17)/(mx-.17))
Wc=p['W'].reshape(nv,nu,-1); us=g[:nu,0]; vsn=g[::nu,1]; NC,NR=7,8
cu=np.linspace(0,1,NC); cv=np.linspace(0,1,NR)**.95
def at(X,u,v): fi=np.interp(v,vsn,np.arange(nv)); fj=np.interp(u,us,np.arange(nu)); a=int(min(fi,nv-2)); b=int(min(fj,nu-2)); x,y=fi-a,fj-b; return (X[a,b]*(1-y)+X[a,b+1]*y)*(1-x)+(X[a+1,b]*(1-y)+X[a+1,b+1]*y)*x
# fold-free resting points: smooth the folds out along the width
from scipy.ndimage import gaussian_filter1d
VS=gaussian_filter1d(V,5,axis=1,mode='nearest'); CP=np.array([[at(VS,u,v) for u in cu] for v in cv]); CW=np.array([[at(Wc,u,v) for u in cu] for v in cv]); AIM=CP.copy(); sm_=gaussian_filter1d(CP,1.6,axis=0,mode='nearest'); AIM[2:,:,0]=np.sign(CP[2:,:,0])*np.minimum(np.abs(sm_[2:,:,0]),np.linspace(.245,.26,NR-2)[:,None]); AIM[2:,:,2]=np.minimum(sm_[2:,:,2],-.175); f=[f for f in F if f['mat']=='cloak'][0]; near_=np.array([np.argmin(np.abs(p['vr']-x).sum(1)) for x in f['vr']]); uvg=g[near_]; f['vr']=V.reshape(-1,3)[near_]
jx=np.clip(np.interp(uvg[:,0],cu,np.arange(NC)),0,NC-1.0001); iy=np.clip(np.interp(uvg[:,1],cv,np.arange(NR)),0,NR-1.0001); j0=jx.astype(int); i0=iy.astype(int); a=jx-j0; b=iy-i0; sm=lambda x:x*x*(3-2*x)*.5+x*.5; a,b=sm(a),sm(b); B=np.stack([i0*NC+j0,i0*NC+j0+1,(i0+1)*NC+j0,(i0+1)*NC+j0+1],1); Wv=np.stack([(1-a)*(1-b),a*(1-b),(1-a)*b,a*b],1); Wfull=np.zeros((len(B),NC*NR)); np.put_along_axis(Wfull,B,Wv,1)
wi,ww=top4iw(CW.reshape(-1,CW.shape[-1])); J['cape']=dict(cols=NC,rows=NR,points=CP.reshape(-1,3).round(5).tolist(),aim=AIM.reshape(-1,3).round(5).tolist(),bones=wi.tolist(),weights=ww.round(4).tolist(),**surface(f['vr'],f['nr'],UVF(f['uv']),f['t'],Wfull))
# ---- the head with every slider of the character creator
ear=EAR; D=shapes(V0,N0,LOW,ear); from scan import people,EYE0,ER0; D.update(people()); D={k:v*sst(1.522,1.562,V0[:,1]+.25*np.clip(-V0[:,2],0,.08))[:,None] for k,v in D.items()}
hm=sec=='head'; f=[x for x in F if x['piece']=='head'][0]; src=f['src']; base=HVs; HEADI={int(s):i for i,s in enumerate(src)}
def sparse(dv):
    m=np.abs(dv).max(1)>1e-4; return [put(np.where(m)[0],'i'),put(dv[m],'f')]
def surf2(v,n,uv,t,W,c=None):
    return surface(v,n,uv,t,W,c)
first={}; [first.setdefault(int(s),i) for i,s in enumerate(src)]
def facepart(name,mat,v,n,uv,t,W,c=None,sh=None,fol=None):
    d=dict(name=name,mat=mat,**surface(v,n,uv,t,W,c)); d['shapes']={k:sparse(a) for k,a in (sh or {}).items()}
    if fol is not None: d['follow']=[put(fol[0],'i'),put(fol[1],'f')]
    J['face'].append(d)
weld=np.unique(src,return_inverse=True)[1]; facepart('head','skin',vr1[src],f['nr'],UVF(f['uv']),f['t'],Wb[src],None,{k:d_[src] for k,d_ in D.items() if np.abs(d_).max()>1e-4}); J['face'][-1]['weld']=put(weld,'i'); sh=J['face'][-1]['shapes']
hb=BN.index('Head'); nb=BN.index('neck_01'); sb=BN.index('spine_03')
def hw(v,long=False):
    W=np.zeros((len(v),len(BN))); W[:,hb]=1
    if long: k=.45*sst(1.61,1.52,v[:,1]); s=.85*sst(1.52,1.46,v[:,1])*(v[:,2]>.02); k=k*(1-s); W[:,nb]=k; W[:,sb]=s; W[:,hb]=1-k-s
    return W
def quadt(q): t=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); return t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
def hairpart(name,mat,h,extra=None,long=False):
    d,i=KD.query(h['v'],k=4); w=1/(d+.004); w/=w.sum(1,keepdims=True); i=SK[i]; idx=np.array([[first.get(int(x),-1) for x in r] for r in i]); w=np.where(idx<0,0,w); idx=np.maximum(idx,0); v,n=h['v'],h['n']
    facepart(name,mat,v,n,h['uv'],(h['t'] if 't' in h else quadt(h['q'])),hw(v,long),np.c_[np.repeat(np.clip(h['c'],0,1.2)[:,None]/1.2,3,1),h['a']],extra,(idx,w))
for fn in sorted(glob.glob('hair_[hb]*.npz')):
    k=fn[5:-4]
    if k=='brow': continue
    hairpart(('hair_' if k[0]=='h' else 'beard_')+k[1:],'hair' if k[0]=='h' else 'beard',dict(np.load(fn)),None,k in('h6','h10'))
b=dict(np.load('m_brow.npz')); hairpart('brow','brow',{k:v for k,v in b.items() if k[:2]!='x_'},{k[2:]:v for k,v in b.items() if k[:2]=='x_'})
for fn in sorted(glob.glob('m_hair*.npz')):   # real strand hair, mhair.py
    h=dict(np.load(fn)); hairpart(fn[2:-4],'strands%d'%int(h.pop('tex')),h,None,'hair_17' in fn)
for k in(11,12): hairpart(f'hair_{k}','cloth',dict(np.load(f'cloth_h{k}.npz')))
m,e=roots(None); e=np.minimum(e,np.where(np.abs(HV[:,0])>.055,HV[:,1]-1.732,1)); m=e>0; hairpart('cap','hair',cap(m,e,.0009))
# eyes: the front of each ball; the pupil is drawn by the shader
def ball():
    vs=[];ns=[];ts=[];uv=[];o=0
    for s in(1,-1):
        th=np.linspace(0,1.55,11); ph=np.linspace(0,2*np.pi,21); d=np.stack([np.outer(np.sin(th),np.cos(ph)),np.outer(np.sin(th),np.sin(ph)),np.outer(np.cos(th),np.ones(21))],-1); I=np.arange(11*21).reshape(11,21); q=np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,4); vs.append((EYE0*[s,1,1]+d*(ER0-.0004)).reshape(-1,3)); ns.append(d.reshape(-1,3)); uv.append(d[...,:2].reshape(-1,2)*.5+.5); ts.append(quadt(q)+o); o+=231
    return np.vstack(vs),np.vstack(ns),np.vstack(uv),np.vstack(ts)
v,n,uv,t=ball(); side=np.where(v[:,0]>0,1.,0.); q=np.array([.0339,1.69,.0804]); near=np.where((np.linalg.norm(V0*[1,1,1]-q,axis=1)<.0150)&(V0[:,2]>.080))[0]; es={}
for k in('w','d','eX','fat','long','crown','ridge','slope','temple','cheek'):
    if k in D:
        a=D[k][near].mean(0); 
        if np.abs(a).max()>1e-4: es[k]=np.where(v[:,:1]>0,1,-1)*np.array([[1,0,0]])*a[0]+np.array([[0,a[1],a[2]]])
fn=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); 
if (fn*n[t[:,0]]).sum()<0: t=t[:,::-1]
facepart('eyes','eye',v,n,uv,t,hw(v),np.c_[side,side*0,side*0,side*0+1],es)
# eyelashes: thin curved spikes along the edge of each lid
def lashes():
    r=np.random.default_rng(3); vs=[];ns=[];ts=[];o=0; oth=[k for k in np.unique(fs)]; fv=lambda k:np.unique(li[np.isin(fs[qv],k)])
    for k,s in((2,1),(3,-1)):
        e=np.intersect1d(fv([k]),fv([j for j in oth if j!=k])); P=HV[e]; c=np.array([(P[:,0].min()+P[:,0].max())/2,(P[:,1].min()+P[:,1].max())/2]); a=np.arctan2((P[:,1]-c[1])*2.0,(P[:,0]-c[0])*s); q=np.argsort(a); at=lambda x:np.stack([np.interp(x,a[q],P[q,i],period=2*np.pi) for i in range(3)],-1); C=EYE0*[s,1,1]
        for up,N_,L_ in((1,54,.0074),(0,30,.0040)):
            for i in range(N_):
                x=(i+.5+r.uniform(-.35,.35))/N_; t=(.06+.90*x)*np.pi if up else -(.10+.72*x)*np.pi; b=at(t); out=nrm(b-C); side=np.cos(t)*s; out=nrm(out+[side*.55,.18 if up else -.45,.25]); ln=L_*(.72+.28*np.sin(np.pi*min(1,.25+.75*(1-x))))*r.uniform(.8,1.1); w=.00026 if up else .00018; ac=nrm(np.cross(out,[0,1.,0])); curl=np.array([0,.62 if up else -.20,0])
                p=[b-out*.0006]+[b+out*ln*u+curl*ln*u*u for u in(.35,.7,1.)]; W_=[w,w*.85,w*.5,0]; v=np.vstack([np.stack([x_-ac*y_,x_+ac*y_]) for x_,y_ in zip(p,W_)]); I=np.arange(8).reshape(4,2); vs.append(v); ns.append(np.repeat(nrm(out+[0,.6,.4])[None],8,0)); ts.append(np.stack([I[:-1,0],I[1:,0],I[1:,1],I[:-1,1]],1)+o); o+=8
    v=np.vstack(vs); return dict(v=v,n=np.vstack(ns),uv=np.zeros((len(v),2)),q=np.vstack(ts),c=np.full(len(v),.42),a=np.ones(len(v)),root=v)
hairpart('lashes','patch',lashes())
# teeth: two rows following the jaw
MI=np.unique(li[np.isin(fs[qv],[7,8])]); KM=cKDTree(V0[MI])
def teeth(up,gap):
    vs=[];ts=[];cs=[];o=0; N=14
    for i in range(N):
        a0,a1=[(-1+2*x/N)*1.12 for x in(i+.04,i+.96)]
        if gap and i in(8,): continue
        h=(.0085 if 4<=i<=9 else .0072) if up else .0070; y0=1.6225 if up else 1.6085; y1=y0-h if up else y0+h-.0008; r0=.0205; c=np.array([0,0,.0745]); pts=[]
        for y,rr in((y0,r0-.0022),(y0,r0+.0002),((y0+y1)/2,r0+.0008),(y1,r0+.0001),(y1,r0-.0022)):
            for a in(a0,(a0+a1)/2,a1): R_=rr+(.0007 if a not in(a0,a1) else 0); pts.append([np.sin(a)*R_*1.02,y,c[2]+np.cos(a)*R_*1.18])
        pts=np.array(pts); I=np.arange(15).reshape(5,3); q=np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,4); q=q if up else q[:,::-1]; vs.append(pts); ts.append(quadt(q)+o); o+=15; k=np.array([.55,.78,1,.95,.7]).repeat(3)*(.93+.07*((i*7)%3)); cs.append(np.outer(k,[.50,.43,.31]))
    return np.vstack(vs),np.vstack(ts),np.vstack(cs)
for gap in(0,1):
    U_,tu,cu_=teeth(True,gap); L_,tl,cl_=teeth(False,0); v=np.vstack([U_,L_]); t=np.vstack([tu,tl+len(U_)]); n=wnormals(v,t); c=np.c_[np.vstack([cu_,cl_]),np.ones(len(v))]; fo={}
    for k in('w','d','long','mO','chin','jaw'):
        i_=KM.query(v,k=6)[1]; a=D[k][MI][i_].mean(1)
        if k=='mO': a=np.where((np.arange(len(v))>=len(U_))[:,None],np.c_[0*v[:,0],-(v[:,2]+.004)*.115,-(1.652-v[:,1])*.115*.9],0)
        if k in('w','jaw'): a=a*.4
        if np.abs(a).max()>1e-4: fo[k]=a
    facepart('teeth_gap' if gap else 'teeth','teeth',v,n,np.zeros((len(v),2)),t,hw(v),c,fo)
# eyepatch and wart
from geo import *; from scipy.spatial import ConvexHull
hp=HV[(HV[:,1]>1.63)&(np.abs(HV[:,0])<.078)]; ch=ConvexHull(hp); c0=np.array([0,1.70,0]); eq=ch.equations; k_=-(eq[:,:3]@c0+eq[:,3])
def onhull(d): den=d@eq[:,:3].T; return c0+d*np.where(den>1e-6,k_/np.maximum(den,1e-6),9).min(1)[:,None]
r_=np.linspace(0,1,7); a_=np.linspace(0,2*np.pi,25); q=[]
for r in r_:
    rx=.0205+.002*np.cos(a_); ry=np.where(np.sin(a_)>0,.0135,.0180); q.append(np.c_[.0345+r*rx*np.cos(a_),1.6925+r*ry*np.sin(a_),np.full(25,.105)])
q=np.array(q).reshape(-1,3); v=onhull(nrm(q-c0)); rr=np.repeat(r_,25); v[:,2]+=.0028+.0030*(1-rr**2)-.0022*(rr>.99); q_=gridq(25,7,False,False); n=wnormals(v,quadt(q_)); 
if n[:,2].mean()<0: q_=q_[:,::-1]; n=-n
aa=np.linspace(-np.pi,np.pi,64,endpoint=False); ky=np.array([[-np.pi,1.724],[-2.2,1.730],[-np.pi/2,1.742],[-.9,1.742],[-.36,1.727],[0,1.7125],[.36,1.6975],[.75,1.7005],[1.15,1.712],[np.pi/2,1.7205],[2.2,1.7225],[np.pi,1.724]]); yy=gaussian_filter1d(np.interp(aa,ky[:,0],ky[:,1]),1.2,mode='wrap'); dr=np.c_[np.sin(aa),0*aa,np.cos(aa)]; cc=np.c_[0*aa,yy,0*aa]; den=dr@eq[:,:3].T; kk=-(cc@eq[:,:3].T+eq[:,3]); rad=np.where(den>1e-6,kk/np.maximum(den,1e-6),9).min(1); rad=gaussian_filter1d(rad,1.0,mode='wrap')+.0016; pth=cc+dr*rad[:,None]; tg=nrm(np.roll(pth,-1,0)-np.roll(pth,1,0)); bi=nrm(np.cross(tg,dr)); st=sweep(pth,nrm(np.cross(bi,tg)),bi,rrect(.0080,.0020,.0006),True); v2=np.vstack([v,st['v']]); t2=np.vstack([quadt(q_),quadt(st['q'])+len(v)]); n2=np.vstack([n,wnormals(st['v'],quadt(st['q']))]); hairpart('patch','patch',dict(v=v2,n=n2,uv=v2[:,:2]*4,q=np.c_[t2,t2[:,2]],c=np.ones(len(v2)),a=np.ones(len(v2)),root=v2))
w=dome(.0034,.0030,8,3); s_,n_=surf(np.array([[-.0300,1.6530,.085]])); p0=np.array([-.0300,1.6530,.085]); 
for _ in range(6): s_,n_=surf(p0[None]); p0=p0-n_[0]*s_[0]
w=place(w,p0-n_[0]*.0004,np.cross([0,1.,0],n_[0]),[0,1.,0]); hairpart('wart','wart',dict(v=w['v'],n=nrm(w['v']-p0),uv=w['g'],q=w['q'],c=np.ones(len(w['v'])),a=np.ones(len(w['v'])),root=w['v']))
json.dump(J,open('bundle.json','w')); out.close(); print('bundle',off//1024,'KB',len(J['pieces']),'pieces',len(J['face']),'face parts',len(sh),'sliders'); print({f"{p['piece']}/{p['set']}":p['t'][1]//3 for p in J['pieces']})
