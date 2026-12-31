"""game mesh of a garment: bone weights, weave coordinates, dirt and wear, hems and a twisted rope, in the resting pose -> <name>.json/.bin"""
import sys,os,json; os.chdir('F:/Kingdom-Martial-source/work'); sys.path.insert(0,'.')
import numpy as np; from scipy.spatial import cKDTree; import scipy.sparse as sp; from rigdef import *; from geo import nrm
O='../classes/'; name=sys.argv[1]; BM=np.load('BM.npy'); d=np.load('body1.npz'); V=d['vs'].astype(float); BW=d['W'].astype(float); KB=cKDTree(V); I=lambda n:IX[n]
_T=tris(d['li'],d['ls'],d['lt']); NV=np.zeros_like(V); _f=np.cross(V[_T[:,1]]-V[_T[:,0]],V[_T[:,2]]-V[_T[:,0]]); [np.add.at(NV,_T[:,k],_f) for k in range(3)]; NV/=np.linalg.norm(NV,axis=1,keepdims=True)
sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
L=np.load(O+name+'_lo.npz'); v,n,t,ao=[L[k] for k in('v','n','t','ao')]; v=v.astype(float); n=n.astype(float)
if name=='robe': w_=sst(.80,.34,v[:,1])*(np.abs(v[:,0])<.36); v[:,0]*=1+.12*w_; v[:,2]=-.02+(v[:,2]+.02)*(1+np.where(v[:,2]<-.02,.34,.10)*w_)      # room for the wrapped calves
if name=='robe': b_=sst(.06,-.06,v[:,2])*sst(.12,.24,v[:,1])*sst(.62,.44,v[:,1]); v[:,2]-=.044*b_; v[:,0]*=1+.05*b_
hood=name.startswith('hood')
if hood: ao=.30+.70*ao
if name=='hood_up': h_=np.load(O+name+'_hi.npz')['v0']; v[:,0]+=np.sign(v[:,0])*.021*np.clip(1-h_[:,0]/.11,0,1)*np.exp(-((h_[:,1]-.665)/.13)**2); v[:,1]-=.003*np.clip(1-h_[:,0]/.05,0,1)      # its seam meets the habit's neckline at the sides too
if name=='robe':      # the simulated sleeve ends are torn at the back: cut straight above the tear
    def bounds(t):
        e_=np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u_,c_=np.unique(e_,axis=0,return_counts=True); return np.unique(u_[c_==1])
    for sx in(1,-1):
        b_=bounds(t); b_=b_[(v[b_,0]*sx>.24)&(v[b_,1]>.86)&(v[b_,1]<1.03)]; P_=v[b_]; c0_=np.median(P_,0); keep_=np.ones(len(P_),bool)
        for _ in range(8): c0_=P_[keep_].mean(0); nn_=np.linalg.svd(P_[keep_]-c0_,full_matrices=False)[2][2]; nn_*=np.sign(nn_[1]); r_=(P_-c0_)@nn_; keep_=np.abs(r_-np.median(r_))<max(.010,1.2*np.abs(r_-np.median(r_)).mean())
        cut_=min(np.percentile(r_,99)+.003,.045); print('sleeve',sx,'plane',nn_.round(2),'edge',r_.min().round(3),r_.max().round(3),'cut',cut_.round(3)); f_=(v-c0_)@nn_-cut_
        from scipy.sparse.csgraph import connected_components as CC_
        lo_=t[(v[t][:,:,1]<1.08).all(1)]; e_=np.vstack([lo_[:,[0,1]],lo_[:,[1,2]]]); lb_=CC_(sp.coo_matrix((np.ones(len(e_)),(e_[:,0],e_[:,1])),(len(v),)*2))[1]; own_=lb_==np.bincount(lb_[b_]).argmax(); print('  sleeve points',own_.sum(),'lowest',v[own_,1].min().round(2)); f_[~own_]=1      # only the sleeve itself, never the skirt beside it
        f_[np.abs(f_)<.0008]=0
        new_={}; Va=[]; Na=[]; Aa=[]; Ta=[]
        def mid_(a,b):
            k=(min(a,b),max(a,b))
            if k not in new_: a,b=k; s_=f_[a]/(f_[a]-f_[b]); new_[k]=len(v)+len(Va); Va.append(v[a]+(v[b]-v[a])*s_); Na.append(n[a]+(n[b]-n[a])*s_); Aa.append(ao[a]+(ao[b]-ao[a])*s_)
            return new_[k]
        for tr in t:
            if (f_[tr]>0).all(): Ta.append(tuple(tr)); continue
            if not (f_[tr]>0).any(): continue
            q=[]
            for a,b in zip(tr,np.roll(tr,-1)):
                if f_[a]>=0: q.append(a)
                if f_[a]*f_[b]<0: q.append(mid_(a,b))
            Ta+=[(q[0],q[j],q[j+1]) for j in range(1,len(q)-1)]
        v=np.vstack([v,Va]); n=nrm(np.vstack([n,Na])); ao=np.r_[ao,Aa]; t=np.array(Ta); us_=np.unique(t); mp_=np.full(len(v),-1); mp_[us_]=np.arange(len(us_)); v,n,ao,t=v[us_],n[us_],ao[us_],mp_[t]
if not hood:      # the cut edges run even: the cloth is smoothed along each hem, and less and less for three rows behind it
    e_=np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u_,c_=np.unique(e_,axis=0,return_counts=True); b_=u_[c_==1]; M=lambda E_:(lambda A_:sp.diags(1/np.maximum(np.asarray(A_.sum(1)).ravel(),1))@A_)(sp.coo_matrix((np.ones(len(E_)*2),(np.r_[E_[:,0],E_[:,1]],np.r_[E_[:,1],E_[:,0]])),(len(v),)*2).tocsr()); AB,AA=M(b_),M(u_); ring_=np.zeros(len(v)); ring_[np.unique(b_)]=1; v0_=v.copy()
    for _ in range(24): v=np.where(ring_[:,None]>0,.5*v+.5*(AB@v),v)
    dv_=v-v0_
    for _ in range(12): dv_=np.where(ring_[:,None]>0,dv_,.94*(AA@dv_))
    print(name,'hems moved at most',np.linalg.norm(dv_,axis=1).max().round(3)); v=v0_+dv_
if not hood:       # a clean cut under the rope: the skirt below it comes off when leg armor goes on
    YC=.955 if name=='robe' else 1.016; near_=np.abs(v[:,1]-YC)<.0012; v[near_,1]=YC; up_=v[:,1]>YC; on=v[:,1]==YC; new={}; Vn=[]; Nn=[]; An=[]; Tn=[]
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in new: s_=(YC-v[a,1])/(v[b,1]-v[a,1]); new[k]=len(v)+len(Vn); Vn.append(v[a]+(v[b]-v[a])*s_); Nn.append(n[a]+(n[b]-n[a])*s_); An.append(ao[a]+(ao[b]-ao[a])*s_)
        return new[k]
    for tr in t:
        P_=[]
        for a,b in zip(tr,np.roll(tr,-1)):
            P_.append((a,0 if on[a] else (1 if up_[a] else -1)))
            if not on[a] and not on[b] and up_[a]!=up_[b]: P_.append((mid(a,b),0))
        for s_ in(1,-1):
            q=[a for a,k in P_ if k in(0,s_)]
            if any(k==s_ for _,k in P_): Tn+=[(q[0],q[j],q[j+1]) for j in range(1,len(q)-1)]
    v=np.vstack([v,Vn]); n=nrm(np.vstack([n,Nn])); ao=np.r_[ao,An]; t=np.array(Tn)
f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
_d,_i=KB.query(v); bn=v-V[_i]; print(name,'normals out',((n*bn).sum(1)>0).mean().round(2))
if not hood and ((n*bn).sum(1)>0).mean()<.5: n=-n      # a hood's outside is known from how it is cut
bad=(f*n[t].mean(1)).sum(1)<0; t[bad]=t[bad][:,::-1]
e=np.unique(np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1),axis=0); A=sp.coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(len(v),)*2).tocsr(); A=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
def near(p,k=10,drop=('Head',)):
    q,i=KB.query(p,k=k); w=1/(q+.006)**2; w/=w.sum(1,keepdims=True); W=(BW[i]*w[...,None]).sum(1)
    for b,x in enumerate(BN):
        if x in drop or any(s in x for s in('index','middle','ring','pinky','thumb')): W[:,b]=0
    for s in 'lr': W[:,I('lowerarm_'+s)]+=W[:,I('hand_'+s)]; W[:,I('hand_'+s)]=0
    return W/np.maximum(W.sum(1,keepdims=True),1e-9)
W=near(v); far=np.abs(v[:,0])<.27
low=v[:,1]<1.02
# nothing below the rope may follow an arm, and no sleeve the leg
for k,b in enumerate(BN):
    if 'arm' in b or 'clav' in b: W[(v[:,1]<1.10)&(np.abs(v[:,0])<.30),k]=0
W_all=near(v)
sleeve=(np.abs(v[:,0])>.24+.13*np.clip(1.25-v[:,1],0,.4))&(v[:,1]>.82) if name=='robe' else np.zeros(len(v),bool)
if name=='robe':
    J=json.load(open(O+'joints.json')); S,E,H_=[np.array(J[k]) for k in('S','E','H')]; q=np.c_[np.abs(v[:,0]),v[:,1:]]; ax=(H_-E)/np.linalg.norm(H_-E); h=(q-E)@ax; r=np.linalg.norm(q-E-h[:,None]*ax,axis=1); old_=(h>-.05)&(r<.235)&(q[:,0]>.262)&(v[:,1]>.74)
    # low down the sleeves hang free of the body, so there they are told apart by what they are joined to
    from scipy.sparse.csgraph import connected_components as CC
    YT=None
    for y_ in np.arange(1.30,1.0,-.01):
        k=np.where(v[:,1]<y_)[0]; _,lb=CC((A[k][:,k]!=0)); mid_=lb[np.argmin(np.abs(v[k,0])+np.abs(v[k,1]-.9))]; free=lb!=mid_
        if (free&(v[k,0]>.2)).sum()>200 and (free&(v[k,0]<-.2)).sum()>200: YT=y_; break
    print('sleeves free below',YT); sleeve=old_&(v[:,1]>=YT)|np.isin(np.arange(len(v)),k[free])
for k,b in enumerate(BN):
    if any(s in b for s in('pelvis','thigh','calf','spine')): W_all[sleeve,k]=0
if name=='robe':
    KA=cKDTree(V[BW[:,[k for k,b in enumerate(BN) if 'arm' in b or 'hand' in b]].sum(1)>.8]); VA=np.where(BW[:,[k for k,b in enumerate(BN) if 'arm' in b or 'hand' in b]].sum(1)>.8)[0]; q_,i_=KA.query(v[sleeve],k=10); i_=VA[i_]; w_=1/(q_+.006)**2; w_/=w_.sum(1,keepdims=True); X=(BW[i_]*w_[...,None]).sum(1)
    for s in 'lr':
        for k,b in enumerate(BN):
            if b.endswith('_'+s) and any(x in b for x in('hand','index','middle','ring','pinky','thumb')): X[:,I('lowerarm_'+s)]+=X[:,k]; X[:,k]=0
    m_=(sst(-.05,.06,h)[sleeve]*(v[sleeve][:,1]>=YT)+(v[sleeve][:,1]<YT))[:,None]; m_=np.clip(m_,0,1); Y=W_all[sleeve]; Y=np.where(Y.sum(1,keepdims=True)>1e-6,Y/np.maximum(Y.sum(1,keepdims=True),1e-9),X); W[sleeve]=Y*(1-m_)+X*m_

if name=='coat':
    for s in 'lr': W[:,I('upperarm_'+s)]*=.35; W[:,I('lowerarm_'+s)]=0
if hood:      # the hood turns with the head, its collar lies on the shoulders
    PT=np.load(O+name+'_hi.npz'); hd_=PT['v0']; fr_=sst(.55,.15,hd_[:,1]); k=np.clip((hd_[:,0]-(.10-.07*fr_))/(.42-.18*fr_),0,1); k=(k*k*(3-2*k))[:,None] if name=='hood_up' else 0*v[:,:1]; X=np.zeros_like(W); X[:,I('Head')]=1; none_=W.sum(1)<1e-3; W[none_]=0; W[none_,I('neck_01')]=1; W=W/np.maximum(W.sum(1,keepdims=True),1e-9); nk_=.65*sst(0,.18,hd_[:,0])*W[:,I('neck_01')]; W[:,I('neck_01')]-=nk_; W[:,I('spine_03')]+=nk_; W=W*(1-k)+X*k
z=W.sum(1)<1e-6; W[z]=near(v[z]); W/=W.sum(1,keepdims=True)
for _ in range(14): W=.5*W+.5*(A@W)
y=v[:,1]; HI=np.load(O+name+'_hi.npz'); x0=HI['v0'][cKDTree(HI['v']).query(v)[1],0]   # which side of the slit a point was cut on, however the flaps lie now
amt=.86 if name=='robe' else .95; k=amt*(sst(1.0,.66,y) if name=='robe' else sst(1.0,.70,y)); s=sst(-.10,.10,v[:,0]) if name=='robe' else np.where(y<.80,sst(-.004-.05*sst(.74,.80,y),.004+.05*sst(.74,.80,y),x0),sst(-.06-.03*sst(.80,.95,y),.06+.03*sst(.80,.95,y),v[:,0])); c=(.62*sst(.58,.26,y) if name=='robe' else .16*sst(.50,.36,y)); side_=sst(.06,.19,np.abs(v[:,0]))*(name=='robe'); k=k*(1+.14*side_); c=np.minimum(c*(1+.40*side_),.86)      # the sides go with the leg
if name=='robe':      # and the back with the calf, which would come through it when the knee bends hard
    bk=sst(.02,-.08,v[:,2]); c=np.maximum(c,bk*.94*sst(.60,.36,y)); k=np.maximum(k,bk*.97*sst(.80,.45,y)*(y<.80))
X=np.zeros_like(W); X[:,I('pelvis')]=1-k
for w_,sd in((s,'l'),(1-s,'r')): X[:,I('thigh_'+sd)]=k*w_*(1-c); X[:,I('calf_'+sd)]=k*w_*c
b_=sst(1.05,.99,y)*(~sleeve); W=W*(1-b_)[:,None]+X*b_[:,None]
for _ in range(3): W=.6*W+.4*(A@W)
W=top4(W); vr=unskin(v,W,BM)
def rot(n,W): X=np.einsum('vb,bij->vij',W,BM[:,:3,:3]); return nrm(np.linalg.solve(X,n[...,None])[...,0])
nr=rot(n,W)
parts=[]
rng=np.random.default_rng(5)
def noise(p,fr=9.): return np.sin(p@[fr,fr*.7,fr*1.3]+1)*np.sin(p@[-fr*.8,fr*1.2,fr*.6]+2)+.6*np.sin(p@[fr*2.1,-fr*1.7,fr*1.9])*np.sin(p@[fr*1.6,fr*2.3,-fr*1.1]+4)
e2,cn=np.unique(np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1),axis=0,return_counts=True); bd=e2[cn==1]; ed=cKDTree(v[np.unique(bd)]).query(v)[0]
hem=.14 if name=='robe' else .34; dirt=np.clip(.95*sst(hem+.42,hem+.02,y)+.30*noise(v)*sst(hem+.7,hem,y)+.10*noise(v,4),0,1)*(~sleeve)+sleeve*np.clip(.55*np.exp(-ed/.03)+.1*noise(v),0,1)
# weave coordinates in metres: round the trunk, along the sleeves; cut into pieces where the angle jumps
sl=(sleeve[t].sum(1)>=2) if not hood else y[t].mean(1)>(1.50 if name=='hood_up' else 9); ang=np.where(sleeve,0,0.); th=np.arctan2(v[:,0],v[:,2]+.004); R=np.hypot(v[:,0],v[:,2]+.004); by=np.clip((y/.03).astype(int),0,60); Rm=np.array([R[(by==b)&~sleeve].mean() if ((by==b)&~sleeve).any() else .2 for b in range(61)]); Rm=np.interp(y,np.arange(61)*.03+.015,np.convolve(np.pad(Rm,3,'edge'),np.ones(7)/7,'valid'))
tv=[];tu=[];tt=[];o=0
def chart(sel,u_of):
    global o
    T=t[sel]
    if not len(T): return
    a,per,vv=u_of; ta=a[T]; ta=np.where(ta-ta.max(1,keepdims=True)<-np.pi,ta+2*np.pi,ta); key=np.round(ta-a[T]).astype(int); ids=np.stack([T.ravel(),(key.ravel()>0).astype(int)],1); uq,inv=np.unique(ids,axis=0,return_inverse=True); inv=inv.reshape(-1,3); tv.append(uq[:,0]); tu.append(np.c_[(a[uq[:,0]]+2*np.pi*uq[:,1])*per[uq[:,0]],vv[uq[:,0]]]); tt.append(inv+o); o+=len(uq)
if hood:      # as it was cut: one length of cloth over the crown, sewn up the back and under the chin
    C_=PT['v'][PT['q']].mean(1); sd_=PT['qs'][cKDTree(np.c_[C_]).query(v[t].mean(1))[1]]; vs_=hd_[t][:,:,2]; m_=np.abs(vs_).max(1)>0; sd_=np.where(m_,np.sign(vs_.sum(1)),sd_); one=np.ones(len(v))
    for s_ in(1,-1): chart(sd_==s_,(hd_[:,1]*.43,one,hd_[:,0]*.56 if s_>0 else 1.12-hd_[:,0]*.56))
else: chart(~sl,(th,Rm,y))
if sl.any() and not hood:
    al=np.arctan2(vr[:,2]+.067,vr[:,1]-1.441); chart(sl,(al,np.full(len(v),.085),np.abs(vr[:,0])))
ix=np.concatenate(tv); parts.append(('cloth',vr[ix],nr[ix],np.vstack(tu),np.vstack(tt),W[ix],np.c_[ao[ix],dirt[ix],np.exp(-ed[ix]/.007)]))
# ---- hems: the edge is turned over and sewn, so it is a thin roll
from collections import defaultdict
nb=defaultdict(list); [ (nb[a].append(b),nb[b].append(a)) for a,b in bd ]
seen=set(); KV=cKDTree(v)
def cw(p,k=6): q,i=KV.query(p,k=k); w=1/(q+.004)**2; w/=w.sum(1,keepdims=True); return top4((W[i]*w[...,None]).sum(1)),(ao[i]*w).sum(1),(dirt[i]*w).sum(1),nrm((n[i]*w[...,None]).sum(1))
def sweep_(P,prof_out,prof_side,outd,closed,mat,uvs,W_,col):
    """P n x 3; profiles n x m in metres"""
    tg=nrm(np.roll(P,-1,0)-np.roll(P,1,0)) if closed else nrm(np.gradient(P,axis=0)); od=nrm(outd-(outd*tg).sum(1,keepdims=True)*tg); sd=np.cross(tg,od); m=prof_out.shape[1]; Q=P[:,None]+od[:,None]*prof_out[...,None]+sd[:,None]*prof_side[...,None]
    Q=np.concatenate([Q,Q[:,:1]],1); 
    if closed: Q=np.concatenate([Q,Q[:1]],0); W_=np.vstack([W_,W_[:1]]); col=np.vstack([col,col[:1]])
    N=len(Q); du=np.gradient(Q,axis=1); du[:,0]=du[:,-1]=(Q[:,1]-Q[:,-2])/2; dv=np.gradient(Q,axis=0); nn=nrm(np.cross(du,dv)); c_=Q[:,:-1].mean(1,keepdims=True)
    if ((Q-c_)*nn).sum()<0: nn=-nn
    ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(Q[:,0],axis=0),axis=1))]; g=np.arange(N*(m+1)).reshape(N,m+1); q=np.stack([g[:-1,:-1],g[:-1,1:],g[1:,1:],g[1:,:-1]],-1).reshape(-1,4); T=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]); Q=Q.reshape(-1,3); nn=nn.reshape(-1,3); ff=np.cross(Q[T[:,1]]-Q[T[:,0]],Q[T[:,2]]-Q[T[:,0]]); b=(ff*nn[T].mean(1)).sum(1)<0; T[b]=T[b][:,::-1]
    Wt=np.repeat(W_,m+1,0); uv=np.stack(np.broadcast_arrays(np.linspace(0,uvs,m+1)[None],ln[:,None]),-1).reshape(-1,2); parts.append((mat,unskin(Q,Wt,BM),rot(nn,Wt),uv,T,Wt,np.repeat(col,m+1,0)))
for a0 in list(nb):
    if a0 in seen: continue
    lp=[a0]; seen.add(a0)
    while True:
        nx=[b for b in nb[lp[-1]] if b not in seen]
        if not nx: break
        lp.append(nx[0]); seen.add(nx[0])
    if len(lp)<24: continue
    P=v[lp]; WL=W[lp]
    for _ in range(1 if name=='hood_up' else 3): P=(np.roll(P,1,0)+2*P+np.roll(P,-1,0))/4
    ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.vstack([P,P[:1]]),axis=0),axis=1))]; k=int(max(24,ln[-1]/.016)); s_=np.linspace(0,ln[-1],k,endpoint=False); P=np.stack([np.interp(s_,ln,np.r_[P[:,j],P[0,j]]) for j in range(3)],1)
    w_,a_,dd,od=cw(P); wl=np.stack([np.interp(s_,ln,np.r_[WL[:,j],WL[0,j]]) for j in range(WL.shape[1])],1); w_=top4(wl); th_=np.arange(6)/6*2*np.pi; r=1+.10*np.sin(s_*70)[:,None]; seam_=hood and P[:,1].min()<1.45 and P[:,2].min()<-.10 and P[:,1].max()<1.60; r=r*(.55 if seam_ else 1)
    if hood:      # the roll does not twist where the two sides meet at the throat
        if not seam_: od=nrm(P-P.mean(0))
        for _ in range(12): od=nrm(np.roll(od,1,0)+2*od+np.roll(od,-1,0))
        for _ in range(1 if name=='hood_up' else 3): P=(np.roll(P,1,0)+2*P+np.roll(P,-1,0))/4
    sweep_(P,np.cos(th_)[None]*((.0044 if seam_ else .0058) if hood else .0030)*r,np.sin(th_)[None]*((.0085 if seam_ or name=='hood_up' else .0062) if hood else .0072)*r,od,True,'cloth',.035,w_,np.c_[np.maximum(a_,.75),np.clip(dd+.12,0,1),np.full(k,.55)]); print('  hem',k,round(ln[-1],2),'at',P.mean(0).round(2))
# ---- the rope: three strands twisted, twice round, knotted at the left hip, two ends hanging
from geo import Hull
rr=.0062
def rope(P,out,closed,W_,a_=None,seg=.0055):
    ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.vstack([P,P[:1]]) if closed else P,axis=0),axis=1))]; k=int(ln[-1]/seg); s_=np.linspace(0,ln[-1],k,endpoint=not closed); src=np.vstack([P,P[:1]]) if closed else P; ip=lambda M:np.stack([np.interp(s_,ln,np.r_[M[:,j],M[0,j]] if closed else M[:,j]) for j in range(M.shape[1])],1); P2=ip(P); o2=nrm(ip(out)); W2=ip(W_)
    turns=round(ln[-1]/.034); ph=np.arange(9)/9*2*np.pi; tw=(s_/ln[-1]*2*np.pi*turns)[:,None]; r=rr*(.80+.24*np.abs(np.cos(1.5*(ph[None]+tw)))**.8); sweep_(P2,np.cos(ph)[None]*r,np.sin(ph)[None]*r,o2,closed,'rope',.04,W2/W2.sum(1,keepdims=True),np.c_[np.full(k,.9),np.full(k,.15),np.full(k,0.)])
if not hood:
    band=v[(np.abs(y-1.046)<.014)&(np.abs(v[:,0])<.195)&~sleeve]; hb=Hull(band,.0045); a=np.linspace(0,2*np.pi,90,endpoint=False)
    wa=cw(hb.P(a,1.046))[0].mean(0,keepdims=True); wa=top4(wa); 
    for q in range(2): rope(hb.P(a,1.046+(q-.5)*.0125+.004*np.sin(a+q)),hb.N(a),True,np.repeat(wa,90,0))
    ka=.62; K0=hb.P(ka,1.046,.010); N0=hb.N(ka); s0=np.cross([0,1,0],N0)
    tt_=np.linspace(0,2*np.pi,28,endpoint=False); kn=K0+np.outer(np.sin(tt_)*.013,s0)+np.outer(np.sin(2*tt_)*.012,[0,1,0])+np.outer(.005+.005*np.cos(3*tt_),N0); rope(kn,np.repeat(N0[None],28,0)+np.outer(np.cos(tt_),[0,.3,0]),True,np.repeat(wa,28,0),seg=.004)
    KV2=cKDTree(v[:,[0,1]][(v[:,2]>-.03)]); vf=v[v[:,2]>-.03]
    for dx,ln_ in((-.010,.36),(.016,.44)):
        m=26; yy=np.linspace(1.040,1.040-ln_,m); xx=K0[0]+dx+.018*np.linspace(0,1,m)**1.3+.004*np.sin(np.arange(m)*.5+dx*300); zz=[]
        for x_,y_ in zip(xx,yy): i=KV2.query_ball_point([x_,y_],.022); zz.append(vf[i,2].max()+.0085 if i else np.nan)
        zz=np.array(zz); g=np.isfinite(zz); zz=np.interp(np.arange(m),np.where(g)[0],zz[g]); zz[0]=K0[2]+.004
        for _ in range(6): zz[1:-1]=np.maximum(zz[1:-1],(zz[:-2]+zz[2:])/2)
        P=np.c_[xx,yy,zz]; w_=cw(P,12)[0]; bl=np.linspace(0,1,m)[:,None]; w_=w_*np.minimum(bl*4,1)+wa*(1-np.minimum(bl*4,1)); rope(P,np.repeat(np.array([[.25,0,1.]]),m,0),False,w_)
        kn=P[-3]+np.outer(np.cos(tt_)*.0085,[1,0,0])+np.outer(np.sin(tt_)*.0085,[0,0,1])+np.outer(np.sin(tt_*2)*.006,[0,1,0]); rope(kn,nrm(kn-P[-3]),True,np.repeat(w_[-3:-2],28,0),seg=.005)
# ---- the knight's collar: two bands of steel round the neck, riveted, over the mail
if name=='coat':
    nk=V[(V[:,1]>1.46)&(V[:,1]<1.60)&(np.abs(V[:,0])<.12)&(BW[:,I('Head')]<.8)]; ph=np.linspace(0,2*np.pi,72,endpoint=False); dr=np.stack([np.sin(ph),0*ph,np.cos(ph)],1); c0=np.array([0,1.52,-.028]); r0=np.array([np.percentile(((nk-c0)@d_)[np.abs((nk-c0)@np.cross([0,1,0],d_))<.03],96) for d_ in dr]); r0=np.convolve(np.pad(r0,6,'wrap'),np.ones(13)/13,'valid'); wn=np.zeros((1,len(BN))); wn[0,I('neck_01')]=.35; wn[0,I('spine_03')]=.65
    up=np.array([0,1,0.])
    def band(y0,h,gap,flare):
        P=c0*[1,0,1]+dr*(r0+gap)[:,None]+up*y0+up*(-.020*np.cos(ph))[:,None]; s_=np.linspace(-1,1,7); th=.0016
        ou=np.r_[th+flare*np.clip(-s_,0,1)**2+.0015*(np.abs(s_)>.8),(-th+flare*np.clip(s_,0,1)**2)]; sd=np.r_[s_,-s_]*h/2; sweep_(P,np.repeat(ou[None],72,0),np.repeat(sd[None],72,0),dr,True,'steel',.10,np.repeat(wn,72,0),np.repeat([[.95,.1,0]],72,0)); return P
    P=band(1.512,.034,.016,.006); 
    C=np.array([0,1.36,-.030]); pts=np.vstack([v,(V+np.einsum('ij,i->ij',(lambda m:m)(NV),np.full(len(V),.016)))[(np.abs(V[:,0])<.21)&(V[:,1]>1.28)&(V[:,1]<1.50)]]); pts=pts[(pts[:,1]>1.30)]; q_=pts-C; rq=np.linalg.norm(q_,axis=1); KQ=cKDTree(q_/rq[:,None]); m=13
    P0=P-np.array([0,.012,0]); e0=np.arcsin(np.clip((P0-C)[:,1]/np.linalg.norm(P0-C,axis=1),-1,1)); e1=np.interp(np.abs(np.angle(np.exp(1j*ph))),[0,.5,1.1,1.57,2.1,2.7,np.pi],[.27,.33,.60,.78,.66,.46,.42]); el=e0[:,None]+(e1-e0)[:,None]*np.linspace(0,1,m)[None]; D_=np.stack([np.cos(el)*np.sin(ph)[:,None],np.sin(el),np.cos(el)*np.cos(ph)[:,None]],-1); Rm_=np.array([[rq[i].max() if len(i:=KQ.query_ball_point(d_,.075)) else np.nan for d_ in row] for row in D_])
    Rm_=np.where(np.isfinite(Rm_),Rm_,np.nanmedian(Rm_)); Rm_[:,0]=np.minimum(Rm_[:,0],np.linalg.norm(P0-C,axis=1)*1.0); from scipy.ndimage import gaussian_filter
    Rs=np.maximum(gaussian_filter(Rm_,(5.,1.5),mode=('wrap','nearest')),0)+.006; Rs[:,-1]+=.0015; G_=C+D_*Rs[...,None]; Gi=C+D_*(Rs-.0035)[...,None]; ring=np.concatenate([G_,Gi[:,::-1]],1)      # outside, round the rim, inside
    ring=np.concatenate([ring,ring[:1]],0); a_,b_2=ring.shape[:2]; g=np.arange(a_*b_2).reshape(a_,b_2); qd=np.stack([g[:-1,:-1],g[:-1,1:],g[1:,1:],g[1:,:-1]],-1).reshape(-1,4); T_=np.vstack([qd[:,[0,1,2]],qd[:,[0,2,3]]]); du=np.gradient(ring,axis=1); dv=np.roll(ring[:-1],-1,0)-np.roll(ring[:-1],1,0); dv=np.concatenate([dv,dv[:1]],0); nn=nrm(np.cross(du,dv)); sg=np.where(np.arange(b_2)<m,1,-1); out_=((ring-C)*nn).sum(-1)*sg; nn=nn*np.where(np.median(out_)<0,-1,1); Q=ring.reshape(-1,3); nn=nn.reshape(-1,3); ff=np.cross(Q[T_[:,1]]-Q[T_[:,0]],Q[T_[:,2]]-Q[T_[:,0]]); bb=(ff*nn[T_].mean(1)).sum(1)<0; T_[bb]=T_[bb][:,::-1]; wp=np.zeros((len(Q),len(BN))); wp[:,I('spine_03')]=1; uv=np.stack(np.broadcast_arrays(np.arange(a_)[:,None]*.012,np.arange(b_2)[None]*.009),-1).reshape(-1,2); parts.append(('steel',unskin(Q,wp,BM),rot(nn,wp),uv,T_,wp,np.tile([.95,.1,0],(len(Q),1)))); P=G_[:,-2]; print('plate',G_.min((0,1)).round(3),G_.max((0,1)).round(3))
    for q in range(12):
        j=q*6+3; ou_=nrm(np.cross(G_[(j+1)%72,-2]-G_[j-1,-2],G_[j,-1]-G_[j,-3])); ou_*=np.sign(ou_@(G_[j,-2]-C)); p0=P[j]-ou_*.0004; g_=np.linspace(0,1,5)[:,None]; m_=np.cos(g_*np.pi/2)*.0034; a_=np.arange(8)/8*2*np.pi; sweep_(p0+ou_*g_*.0030,np.cos(a_)[None]*m_,np.sin(a_)[None]*m_,np.repeat(up[None],5,0),False,'steel',.02,np.repeat(wn,5,0),np.repeat([[.9,.15,1.]],5,0))
if name=='robe':
    # ---- the linen shirt's sleeves, seen inside the wide ones
    ax=(H_-E)/np.linalg.norm(H_-E); lh=np.linalg.norm(H_-E); e1=np.cross(ax,[0,0,1.]); e1/=np.linalg.norm(e1); e2=np.cross(ax,e1); vl=V*np.array([1,1,1]); hb_=[k for k,b in enumerate(BN) if any(s in b for s in('hand','lowerarm','upperarm'))]
    for sx in(1,-1):
        q=V*[sx,1,1]-E; hh=q@ax; k=(np.abs(hh-lh/2)<lh)&(BW[:,hb_].sum(1)>.8)&(V[:,0]*sx>.2); q,hh=q[k],hh[k]; a_=np.arctan2(q@e2,q@e1); rd=np.hypot(q@e1,q@e2); m=20; ph=np.arange(m)/m*2*np.pi; s_=np.r_[np.linspace(.13,lh+.004,20),lh+.008]; R_=np.array([[(lambda c:rd[c].max() if c.any() else np.nan)((np.abs(hh-s)<.012)&(np.abs(np.angle(np.exp(1j*(a_-p))))<.30)) for p in ph] for s in s_]); R_=np.where(np.isfinite(R_),R_,np.nanmedian(R_)); from scipy.ndimage import gaussian_filter as Gf
        R_=Gf(R_,(1.2,1.2),mode=('nearest','wrap'))+.0065+.0022*np.sin(s_[:,None]*190+1.6*np.sin(ph[None]*2+s_[:,None]*30))*sst(-.02,.06,s_)[:,None]*(s_<lh-.01)[:,None]; P=(E+s_[:,None]*ax)*[sx,1,1]; O1=e1*[sx,1,1]; O2=e2*[sx,1,1]; Q=P[:,None]+R_[...,None]*(np.cos(ph)[None,:,None]*O1+np.sin(ph)[None,:,None]*O2); Q=np.concatenate([Q,Q[:,:1]],1); N_=len(s_); g=np.arange(N_*(m+1)).reshape(N_,m+1); qd=np.stack([g[:-1,:-1],g[:-1,1:],g[1:,1:],g[1:,:-1]],-1).reshape(-1,4); T_=np.vstack([qd[:,[0,1,2]],qd[:,[0,2,3]]]); du=np.gradient(Q,axis=1); du[:,0]=du[:,-1]=(Q[:,1]-Q[:,-2])/2; nn=nrm(np.cross(du,np.gradient(Q,axis=0))); nn*=np.sign((nn*(Q-P[:,None])).sum()); Q=Q.reshape(-1,3); nn=nn.reshape(-1,3); ff=np.cross(Q[T_[:,1]]-Q[T_[:,0]],Q[T_[:,2]]-Q[T_[:,0]]); bb=(ff*nn[T_].mean(1)).sum(1)<0; T_[bb]=T_[bb][:,::-1]
        d_,i_=KA.query(Q,k=8); i_=VA[i_]; w_=1/(d_+.004)**2; w_/=w_.sum(1,keepdims=True); w_=(BW[i_]*w_[...,None]).sum(1); s1='l' if sx>0 else 'r'
        for k_,b in enumerate(BN):
            if any(s in b for s in('hand','index','middle','ring','pinky','thumb')): w_[:,I('lowerarm_'+s1)]+=w_[:,k_]; w_[:,k_]=0
        w_=top4(w_/w_.sum(1,keepdims=True)); uv=np.stack(np.broadcast_arrays(np.linspace(0,.27,m+1)[None],s_[:,None]),-1).reshape(-1,2); hs=np.repeat(s_,m+1); parts.append(('under',unskin(Q,w_,BM),rot(nn,w_),uv,T_,w_,np.c_[sst(-.02,lh,hs)*.45+.5,.35*sst(lh-.03,lh+.01,hs),(hs>lh+.002)*.8]))
# ---- out
out=open(O+name+'.bin','wb'); off=0; J=dict(bones=BN,surfaces={})
def put(a,ty):
    global off
    b=np.ascontiguousarray(a,dtype={'f':'<f4','i':'<i4'}[ty]).tobytes(); out.write(b); r=[off,len(b)//4]; off+=len(b); return r
for m in('cloth','rope','steel','under'):
    q=[p for p in parts if p[0]==m]; o=0; T=[]
    if not q: continue
    for p in q: T.append(p[4]+o); o+=len(p[1])
    Wm=np.vstack([p[5] for p in q]); i4=np.argsort(-Wm,1)[:,:4]; w4=np.take_along_axis(Wm,i4,1); w4/=w4.sum(1,keepdims=True); cc=np.vstack([p[6] for p in q]); T=np.vstack(T); J['surfaces'][m]=dict(v=put(np.vstack([p[1] for p in q]),'f'),n=put(np.vstack([p[2] for p in q]),'f'),uv=put(np.vstack([p[3] for p in q]),'f'),t=put(T[:,::-1],'i'),b=put(i4,'i'),w=put(w4,'f'),c=put(np.c_[np.clip(cc,0,1),(lambda p:sst(1.16,1.28,p[:,1])*sst(.36,.24,np.abs(p[:,0])) if name=='robe' else 1-sst(1.40,1.45,p[:,1]))(np.vstack([p[1] for p in q]))],'f')); print(m,len(T),'nan',np.isnan(np.vstack([p[1] for p in q])).sum())
json.dump(J,open(O+name+'.json','w'))
