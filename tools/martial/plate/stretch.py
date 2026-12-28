"""looks for torn, stretched or collapsed armor in fights filmed by tests/visual_armor_fights.gd, in every drawn frame.
   stretch.py <plate|mailset> <fight_*.bin ...>   (needs rigdef.py and packed.pkl beside it, like the other tools here)"""
import sys,pickle,numpy as np; sys.path[:0]=['.','plate']
from rigdef import REST,BN
PL=[p for p in pickle.load(open(sys.argv[1]+'/packed.pkl','rb'))['PL'] if p['tag']!='stud']
R4=np.zeros((65,4,4)); R4[:,3,3]=1; R4[:,:3]=REST; RI=np.linalg.inv(R4)
V=np.vstack([p['v'] for p in PL]); W=np.vstack([p['W'] for p in PL]); ix=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,ix,1); w/=w.sum(1,keepdims=True); H=np.c_[V,np.ones(len(V))]; E=[]; o=0; own=[]
for k,p in enumerate(PL):
    t=p['t']+o; e=np.unique(np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1),axis=0); E.append(e); own+=[k]*len(e); o+=len(p['v'])
E=np.vstack(E); own=np.array(own); L0=np.linalg.norm(V[E[:,0]]-V[E[:,1]],axis=1); g=L0>.002; E,own,L0=E[g],own[g],L0[g]; tot={}
for f in sys.argv[2:]:
    B=np.fromfile(f,np.float32).reshape(-1,65,3,4); worst={}
    if not np.isfinite(B).all(): print(f,'BROKEN BONES')
    pick=range(0,len(B),max(1,len(B)//220))
    for fr in pick:
        M=np.zeros((65,4,4)); M[:,3,3]=1; M[:,:3]=B[fr]; M=(M@RI)[:,:3]; q=np.einsum('vkij,vj->vki',M[ix],H); q=(q*w[...,None]).sum(1); L=np.linalg.norm(q[E[:,0]]-q[E[:,1]],axis=1); d=L-L0; bad=(d>.035)&(L>2.2*L0)
        if bad.any():
            for k in np.unique(own[bad]):
                m=bad&(own==k); j=np.where(m)[0][d[m].argmax()]; x=(float(d[j]),fr,int(m.sum()),V[E[j,0]].round(2).tolist())
                if x[0]>worst.get(k,(0,))[0]: worst[k]=x
    print(f.replace('\\','/').split('/')[-1],len(B),'frames,',len(pick),'looked at:',' | '.join(f"{PL[k]['item']}/{PL[k]['tag']} +{x[0]*100:.1f}cm frame {x[1]} edges {x[2]} at {x[3]}" for k,x in sorted(worst.items(),key=lambda z:-z[1][0])[:6]) or 'nothing torn')
