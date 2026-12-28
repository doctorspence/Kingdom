"""Fits the sculpt to the game's skeleton in an arms-lowered shaping pose, and unwinds it to the T-pose."""
import numpy as np
from scipy.interpolate import PchipInterpolator as PC
import scipy.sparse as sp
from rigdef import *
def norm(v): return v/np.linalg.norm(v)
def frame(p,q,sec):
    x=norm(q-p); z=norm(sec-x*np.dot(sec,x)); y=np.cross(z,x); M=np.eye(4); M[:3,0],M[:3,1],M[:3,2],M[:3,3]=x,y,z,p; return M
def lerpk(xs,ys): f=PC(xs,ys,extrapolate=True); return f
# ---- torso and head maps (sculpt -> game)
Ymap=lerpk([-.02,0,.46,.862,1.0,1.212,1.338,1.40,1.46,1.70],[-.0208,0,.508,.932,1.083,1.310,1.441,1.506,1.572,1.83])
Xs=lerpk([.7,.95,1.05,1.20,1.30,1.36,1.42,1.6],[1.10,1.09,1.10,1.15,1.178,1.17,1.10,1.06])
Zs=lerpk([.7,.862,1.08,1.212,1.338,1.42,1.6],[-.008,-.008,-.016,-.034,-.046,-.046,-.05])
def Torso(v):
    y=v[:,1]; return np.stack([v[:,0]*Xs(y),Ymap(y),v[:,2]*1.085+Zs(y)],1)
HEAD_S=1.03
def Head(v): return (v-A(0,1.5737,.1218))*A(HEAD_S,HEAD_S,HEAD_S)+A(0,1.690,.080)
SEC_U={}; SEC_H={}
for s,m in (('l',1),('r',-1)):
    M=A(m,1,1)
    ua=norm(H[f'lowerarm_{s}']-H[f'upperarm_{s}']); fa=norm(H[f'hand_{s}']-H[f'lowerarm_{s}'])
    SEC_H[f'upperarm_{s}']=fa-ua*np.dot(fa,ua); SEC_H[f'lowerarm_{s}']=-(ua-fa*np.dot(ua,fa))*1.0
    # the crease faces forward: near-straight arm, so steady it with the front axis
    for b in (f'upperarm_{s}',f'lowerarm_{s}'): SEC_H[b]=norm(norm(SEC_H[b])*.4+A(0,0,1)*.6)
    k=H[f'index_01_{s}']-H[f'pinky_01_{s}']; SEC_H[f'hand_{s}']=k
    for f_ in ('index','middle','ring','pinky'):
        for j in ('_01_','_02_','_03_'): SEC_H[f_+j+s]=k
    for j in ('_01_','_02_','_03_'): SEC_H['thumb'+j+s]=A(m*1,.0,-.25)
    SEC_H[f'thigh_{s}']=A(.12*m,0,1); SEC_H[f'calf_{s}']=A(.16*m,0,1); SEC_H[f'foot_{s}']=A(0,1,0); SEC_H[f'ball_{s}']=A(0,1,0)
    for b in (f'upperarm_{s}',f'lowerarm_{s}',f'hand_{s}',f'thigh_{s}',f'calf_{s}'): SEC_U[b]=A(0,0,1)
    for f_ in ('index','middle','ring','pinky'):
        for j in ('_01_','_02_','_03_'): SEC_U[f_+j+s]=A(0,0,1)
    for j in ('_01_','_02_','_03_'): SEC_U['thumb'+j+s]=A(m*.3,.95,0)
    SEC_U[f'foot_{s}']=A(0,1,0); SEC_U[f'ball_{s}']=A(0,1,0)
G={'upperarm':1.27,'lowerarm':1.32,'hand':1.24,'thigh':1.17,'calf':1.20,'foot':1.12,'ball':1.12,'index':1.26,'middle':1.26,'ring':1.26,'pinky':1.28,'thumb':1.26}
def maps():
    """C[bone]: sculpt -> shaping pose, B[bone]: T-pose rest -> shaping pose (what the game's skinning does)."""
    C={};B={};pos={}
    for b in ['pelvis','spine_01','spine_02','spine_03','neck_01','Head','clavicle_l','clavicle_r']: B[b]=np.eye(4)
    for s in 'lr':
        chains=[[f'upperarm_{s}',f'lowerarm_{s}',f'hand_{s}'],[f'thigh_{s}',f'calf_{s}',f'foot_{s}',f'ball_{s}']]
        chains+=[[f'{f_}_01_{s}',f'{f_}_02_{s}',f'{f_}_03_{s}'] for f_ in ('index','middle','ring','pinky','thumb')]
        for ch in chains:
            for b in ch:
                p=BN[PAR[IX[b]]]; org=(B.get(p,np.eye(4))@np.append(UJ[b],1))[:3]; c=CHILD[b]
                Fh=frame(H[b],H[c],SEC_H[b]); Fu=frame(UJ[b],UJ[c],SEC_U[b])
                Fs=Fh.copy(); Fs[:3,3]=org
                B[b]=Fs@np.linalg.inv(Fu)
                l=np.linalg.norm(UJ[c]-UJ[b])/np.linalg.norm(H[c]-H[b]); g=G[b.split('_')[0]]
                if b.startswith('hand'): l=min(l,1.32)
                C[b]=Fs@np.diag([l,g,g,1])@np.linalg.inv(Fh)
    return C,B
C,B=maps()
BM=np.stack([B.get(n,np.eye(4)) for n in BN])
def adj(li,ls,lt,n):
    a=[];b=[]
    for i in range(len(ls)):
        p=li[ls[i]:ls[i]+lt[i]]
        for j in range(len(p)): a+= [p[j],p[(j+1)%len(p)]]; b+=[p[(j+1)%len(p)],p[j]]
    m=sp.csr_matrix((np.ones(len(a)),(a,b)),shape=(n,n)); m.data[:]=1; return sp.diags(1/np.maximum(m.sum(1).A1 if hasattr(m.sum(1),'A1') else np.asarray(m.sum(1)).ravel(),1))@m
def warp(v,W):
    out=np.zeros_like(v); t=Torso(v); h=Head(v); vh=np.c_[v,np.ones(len(v))]
    for n,i in IX.items():
        w=W[:,i]
        if w.max()<=0: continue
        p=h if n=='Head' else (vh@C[n].T)[:,:3] if n in C else t
        out+=w[:,None]*p
    return out
if __name__=='__main__':
    d=np.load('male.npz'); v=d['v0'][:, [0,2,1]].astype(float); v[:,2]*=-1
    li,ls,lt=d['li0'],d['ls0'],d['lt0']; W=np.load('w0_heat.npy').astype(float); W/=W.sum(1,keepdims=True)
    Ad=adj(li,ls,lt,len(v))
    # the skull moves as one; the neck eases into it
    y=v[:,1]; head=(np.isin(np.arange(len(v)),np.unique(np.concatenate([li[ls[i]:ls[i]+lt[i]] for i in np.where(np.isin(d['faceset'],[2,3,4,5,7,8,17,22]))[0]]))))
    jaw=1.462-.55*(v[:,2]-.03)*0; k=np.clip((y-(1.415+.0*v[:,2]))/(1.478-1.415),0,1); k=np.where(v[:,2]>.075,np.clip((y-1.440)/(1.462-1.440),0,1),k); k=k*k*(3-2*k)
    Wh=np.zeros(len(BN)); Wh[IX['Head']]=1
    up=(y>1.41)&(np.abs(v[:,0])<.12)
    Wn=W.copy(); Wn[up]=(1-k[up])[:,None]*W[up]+k[up][:,None]*Wh
    nn=up&(k<1); r=Wn[nn]; hh=r[:,IX['Head']].copy(); r[:,IX['Head']]=0; r/=np.maximum(r.sum(1,keepdims=True),1e-6); r*=(1-k[nn])[:,None]; r[:,IX['Head']]=k[nn]; Wn[nn]=r
    for it in range(6): 
        S=Ad@Wn; keep=np.any(Wn[:,[IX[b] for b in BN if any(b.startswith(q) for q in ('index','middle','ring','pinky','thumb'))]]>.02,1); a=np.where(keep,.15,.5)[:,None]; Wn=(1-a)*Wn+a*S
    Wn=top4(Wn); vs=warp(v,Wn); vr=unskin(vs,Wn,BM)
    np.save('BM.npy',BM); np.savez('body0.npz',v=v,W=Wn,vs=vs,vr=vr,li=li,ls=ls,lt=lt,fs=d['faceset'],uv=d['uv0'])
    print('shape pose',vs.min(0).round(3),vs.max(0).round(3)); print('rest',vr.min(0).round(3),vr.max(0).round(3))
    print('elbow dir check: idle elbow flex')
    # finer copies of the body (sculpt levels 1 and 2), carried along with the same map
    from scipy.spatial import cKDTree
    T=tris(li,ls,lt); P=v[T]; cen=P.mean(1); kd=cKDTree(cen)
    def carry(q):
        best=np.full(len(q),1e9); WW=np.zeros((len(q),len(BN)))
        _,nn=kd.query(q,k=10)
        for j in range(10):
            t=T[nn[:,j]]; a,b,c=v[t[:,0]],v[t[:,1]],v[t[:,2]]
            e0,e1,e2=b-a,c-a,q-a; d00=(e0*e0).sum(1);d01=(e0*e1).sum(1);d11=(e1*e1).sum(1);d20=(e2*e0).sum(1);d21=(e2*e1).sum(1); den=d00*d11-d01*d01+1e-18
            B1=np.clip((d11*d20-d01*d21)/den,0,1);B2=np.clip((d00*d21-d01*d20)/den,0,1);s=np.maximum(B1+B2,1);B1/=s;B2/=s
            p=a+B1[:,None]*e0+B2[:,None]*e1; dd=((p-q)**2).sum(1); m=dd<best; best[m]=dd[m]
            WW[m]=((1-B1-B2)[:,None]*Wn[t[:,0]]+B1[:,None]*Wn[t[:,1]]+B2[:,None]*Wn[t[:,2]])[m]
        return WW
    for L in (1,2):
        q=d[f'v{L}'][:, [0,2,1]].astype(float); q[:,2]*=-1; w=carry(q); s=warp(q,w)
        np.savez(f'body{L}.npz',vs=s.astype(np.float32),W=w.astype(np.float32),li=d[f'li{L}'],ls=d[f'ls{L}'],lt=d[f'lt{L}'])
    e={}
    for s_ in 'LR':
        q=d['eye'+s_][:, [0,2,1]].astype(float); q[:,2]*=-1; q[:,0]+=2.2643; e[s_]=Head(q)
    np.savez('eyes.npz',**e); print('eyes',e['L'].mean(0).round(4),e['R'].mean(0).round(4), np.ptp(e['L'],0).round(4))
    # sizes against the old bare body
    rr=vr
    for n,x in (('forearm',.56),('elbow',.466),('wrist',.72),('biceps',.33)):
        m=np.abs(rr[:,0]-x)<.012; print(n,'half y',np.ptp(rr[m,1])/2,'half z',np.ptp(rr[m,2])/2)
    for n,y in (('calf',.33),('knee',.53),('thigh',.75),('ankle',.13)):
        m=(np.abs(rr[:,1]-y)<.012)&(rr[:,0]>0)&(rr[:,0]<.3); print(n,'half x',np.ptp(rr[m,0])/2,'half z',np.ptp(rr[m,2])/2)
