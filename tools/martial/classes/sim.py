import sys,os; os.chdir('F:/Kingdom-Martial-source/work'); sys.path.insert(0,'.')
from cloth import *
import openvdb,json
name=argv()[0]; O='../classes/'; frames=int(argv()[1]) if len(argv())>1 else 46
J=json.load(open(O+'joints.json')); S,E,H_=[np.array(J[k]) for k in('S','E','H')]
clear(); D=np.load(O+name+'_sdf.npz'); g=openvdb.FloatGrid(9.); g.copyFromArray(D['f'].astype(np.float64)); _,q=g.convertToQuads(isovalue=0.); v=_*D['h']+D['lo']
def ends(v):
    """what is thrown away: the closed ends of the sleeves, the hem and the neck"""
    if name.startswith('hood'):
        far=np.sqrt((v[:,0]/1.12)**2+(v[:,1]-1.50)**2+((v[:,2]+.03)/1.0)**2)>.185; bad=far&(v[:,1]<1.53)&~((name=='hood_down')&(v[:,2]<-.105)&((v[:,0]/.150)**2+((v[:,1]-1.43)/.185)**2<1))|(v[:,1]<1.235)
        if name=='hood_up': bad|=(v[:,1]>1.485+.06*np.clip(np.abs(v[:,0])/.07,0,1)**2)&(v[:,2]>np.interp(v[:,1],[1.48,1.53,1.58,1.66,1.74,1.84],[.085,.090,.106,.140,.163,.163]))
        else: bad|=(np.hypot(v[:,0]/.086,(v[:,2]+.012)/.094)<1)
        return bad
    x=np.abs(v[:,0]); a=np.c_[x,v[:,1:]]; ax=(H_-E)/np.linalg.norm(H_-E); nw=1. if name=='robe' else 1.16; neck=(np.hypot(v[:,0]/(.072 if name=='robe' else .082),(v[:,2]+.012-(.02 if name=='robe' else .10)*(1.53-v[:,1]))/(.077 if name=='robe' else .086))<nw)&(v[:,1]>(1.472 if name=='robe' else 1.44))
    if name=='robe': neck|=(np.abs(v[:,0])<.115)&(v[:,1]>1.519-.36*v[:,2])
    if name=='robe': return ((a-H_)@ax>-.012)&(np.linalg.norm(a-H_-((a-H_)@ax)[:,None]*ax,axis=1)<.215)&(x>.262)&(v[:,1]>.76)|(v[:,1]<.130)|neck|(v[:,1]>1.565)
    neck|=(np.abs(v[:,0])<.13)&(v[:,1]>1.478-.30*v[:,2]); arm=(x>.226+.10*np.clip(1.40-v[:,1],0,.2))&(v[:,1]>1.17); return arm|(v[:,1]<.355)|neck|(v[:,1]>1.565)
bad=ends(v); q=q[~bad[q].any(1)]
if name=='coat': m=v[q].mean(1); q=q[~((np.abs(m[:,0])<.0062)&(m[:,1]<.80))]       # split in front and behind, for riding
# biggest connected piece, tidy edges
par=np.arange(len(v)); 
def lab(q,n):
    l=np.arange(n)
    while True:
        k=l[q].min(1); l2=l.copy(); np.minimum.at(l2,q.ravel(),np.repeat(k,4)); l2=l2[l2]
        if (l2==l).all(): return l
        l=l2
l=lab(q,len(v)); b=np.bincount(l[q[:,0]]).argmax(); q=q[l[q[:,0]]==b]; u,i=np.unique(q,return_inverse=True); v=v[u]; q=i.reshape(-1,4)
def bedges(q): e=np.sort(np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]),1); u,c=np.unique(e,axis=0,return_counts=True); return u,u[c==1]
al,bd=bedges(q); isb=np.zeros(len(v),bool); isb[bd]=True
for it in range(30 if name.startswith('hood') else 14):
    for e,m in((al,~isb),(bd,isb)):
        s=np.zeros_like(v); d=np.zeros(len(v)); np.add.at(s,e[:,0],v[e[:,1]]); np.add.at(s,e[:,1],v[e[:,0]]); np.add.at(d,e.ravel(),1); v[m]+=.5*(s[m]/np.maximum(d[m],1)[:,None]-v[m])
v=v+.0016*np.sin(v[:,[2,0,1]]*31+[1,2,3]); print('cloth',len(v),len(q),'edge',len(bd))
o=from_faces(name,G2B(v),q)
fn=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]]); 
if (fn*(v[q].mean(1)-[0,1.1,0])*[1,0,1]).sum()<0: q=q[:,::-1]; bpy.data.objects.remove(o); o=from_faces(name,G2B(v),q)
body_collider(.005 if name!='coat' else .020)
if name.startswith('hood'):
    R=np.load(O+'robe_hi.npz'); top=R['v'][:,1]>1.20; qq=R['q'][top[R['q']].all(1)]; collider('robe',R['v'],qq,.004); HC=np.load(O+'head_col.npz'); collider('head',HC['v'],HC['t'],.010)
# the rope pulls the waist in; the collar is held
c=v.copy(); y=v[:,1]; WY=1.046; arm=np.abs(v[:,0])>.262; k=np.exp(-((y-WY)/.015)**2)*~arm; r=np.hypot(v[:,0]/.158,(v[:,2]+.002)/.122) if name=='robe' else np.hypot(v[:,0]/.178,(v[:,2]+.002)/.142); s=1+(np.minimum(1/r,1)-1)*k; c[:,0]*=s; c[:,2]=(c[:,2]+.002)*s-.002
nk=np.isin(np.arange(len(v)),bd)&(y>1.42)&(np.abs(v[:,0])<.12); pin=np.where(k>.45,.95,0)*1.; ea=np.c_[np.abs(v[:,0]),v[:,1:]]; ed_=(E-S)/np.linalg.norm(E-S); up=(ea-S)@ed_; hold=np.where(np.abs(v[:,0])<.24,np.clip((y-(1.27 if name=='robe' else 1.12))/.12,0,1),np.clip((.30-up)/.10,0,1))*(y>1.10)*(.14 if name=='robe' else .07)
pin=np.maximum(pin,hold if name=='robe' else hold*.5); pin[nk]=1.
if name.startswith('hood'):
    c=v.copy(); pin=np.where(np.isin(np.arange(len(v)),bd),.10,.05); pin=np.maximum(pin,.12*np.clip((v[:,1]-1.60)/.1,0,1)) if name=='hood_up' else np.full(len(v),.10)
res=sim(o,pin,frames=frames,cinch=G2B(c),cinch_frames=(1,14),mass=float(os.environ.get('M','.06')),tension=30,bend=float(os.environ.get('B','14' if name=='robe' else '4')),quality=6,damp=8,dist=.004,selfc=False)
w=B2G(res)
for it in range(0 if name.startswith('hood') else 30):       # the gathers under the rope are pressed flat
    m=np.exp(-((w[:,1]-WY)/.050)**2)*(np.abs(w[:,0])<.26); q_=np.zeros_like(w); d=np.zeros(len(w)); np.add.at(q_,al[:,0],w[al[:,1]]); np.add.at(q_,al[:,1],w[al[:,0]]); np.add.at(d,al.ravel(),1); w=w+(m*.55)[:,None]*(q_/d[:,None]-w)
if name=='robe':         # no fold may pass through another: going round the body the cloth keeps its order, and valleys stay shallow
    cz=-.012; t0=np.arctan2(v[:,0],v[:,2]-cz); th=np.arctan2(w[:,0],w[:,2]-cz); r=np.hypot(w[:,0],w[:,2]-cz); dt=np.angle(np.exp(1j*(th-t0))); sk=(v[:,1]<1.0)&(np.abs(w[:,0])<.36)&(np.linalg.norm(np.c_[np.abs(v[:,0]),v[:,1:]]-H_,axis=1)>.13); NA,NY=180,44; ya=np.linspace(.12,1.0,NY)
    def table(val):
        num=np.zeros((NY,NA)); den=np.zeros((NY,NA)); fy=(v[sk,1]-.12)/(.88)*(NY-1); fa=(t0[sk]+np.pi)/(2*np.pi)*NA
        for a in(0,1):
            for b in(0,1): i=np.clip(np.floor(fy).astype(int)+a,0,NY-1); j=(np.floor(fa).astype(int)+b)%NA; k_=np.abs(1-a-fy%1)*np.abs(1-b-fa%1)+1e-4; np.add.at(num,(i,j),val[sk]*k_); np.add.at(den,(i,j),k_)
        return num/np.maximum(den,1e-9)
    from numpy.fft import fft,ifft
    def blur(T,sa,sy):
        g=np.exp(-.5*(np.minimum(np.arange(NA),NA-np.arange(NA))/sa)**2); g/=g.sum(); T=np.real(ifft(fft(T,axis=1)*fft(g)[None],axis=1)); y_=np.arange(NY); K=np.exp(-.5*((y_[:,None]-y_[None])/sy)**2); return K@T/K.sum(1,keepdims=True)
    base=np.arange(NA)/NA*2*np.pi; Tt=base+table(dt); lo_=.45*2*np.pi/NA; E3=np.concatenate([Tt-2*np.pi,Tt,Tt+2*np.pi],1); up_=np.maximum.accumulate(E3-lo_*np.arange(3*NA),1); dn_=np.minimum.accumulate((E3-lo_*np.arange(3*NA))[:,::-1],1)[:,::-1]; Tt=((up_+dn_)/2+lo_*np.arange(3*NA))[:,NA:2*NA]; Dt=blur(Tt-base,2.,1.6)
    Rt=table(r); env=blur(np.max([np.roll(Rt,k_,1) for k_ in range(-9,10)],0),6,2); Rt=blur(np.maximum(Rt,env*.84),1.3,1.2)
    def look(T): fy=np.clip((v[:,1]-.12)/.88*(NY-1),0,NY-1.001); fa=(t0+np.pi)/(2*np.pi)*NA; i=fy.astype(int); j=np.floor(fa).astype(int); a=fy-i; b=fa-j; g=lambda p,q_:T[p,q_%NA]; return (g(i,j)*(1-b)+g(i,j+1)*b)*(1-a)+(g(i+1,j)*(1-b)+g(i+1,j+1)*b)*a
    n_t=t0+look(Dt); n_r=look(Rt); n_y=look(blur(table(w[:,1]),7,1.)); k_=np.clip((.96-v[:,1])/.10,0,1)*sk; k_=k_[:,None]; w=w*(1-k_)+np.c_[np.sin(n_t)*n_r,n_y,np.cos(n_t)*n_r+cz]*k_
for it in range(0 if name.startswith('hood') else 4):      # hanging folds: rounder, no knife edges
    m=np.maximum(np.clip((.80-w[:,1])/.25,0,1),(.5 if name=='robe' and it<14 else 0)*((w[:,1]>1.05)&(w[:,1]<1.42)&(np.abs(w[:,0])<.21)))*(np.abs(w[:,0])<.40); q_=np.zeros_like(w); d=np.zeros(len(w)); np.add.at(q_,al[:,0],w[al[:,1]]); np.add.at(q_,al[:,1],w[al[:,0]]); np.add.at(d,al.ravel(),1); y0=w[:,1].copy(); w=w+(m*.6)[:,None]*(q_/d[:,None]-w); w[:,1]=np.where(np.isin(np.arange(len(w)),bd),y0,w[:,1])
if name=='robe':        # an even hem
    hm=np.isin(np.arange(len(w)),bd)&(v[:,1]<.3); t_=np.arctan2(w[:,0],w[:,2]); g_=np.linspace(-np.pi,np.pi,73); hy=np.array([np.median(w[hm][np.abs(np.angle(np.exp(1j*(t_[hm]-a))))<.12,1]) if (np.abs(np.angle(np.exp(1j*(t_[hm]-a))))<.12).any() else .14 for a in g_]); w[:,1]+=(.143+.004*np.sin(5*t_)-np.interp(t_,g_,hy))*np.clip((.60-v[:,1])/.45,0,1)**1.5*(np.abs(w[:,0])<.40)
print('nan',np.isnan(w).sum(),w.min(0).round(3),w.max(0).round(3)); np.savez(O+name+'_hi.npz',v=w,q=q,v0=v,bd=bd)
