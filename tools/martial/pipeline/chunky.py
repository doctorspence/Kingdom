"""The style pass on the shapes: chunkier hands, bracers, boots, shoulders and belt kit, and broad folds in the hood.
Works on the game's rest pose (vr); every layer over a limb grows about the same bone, so nothing pokes through."""
import numpy as np
from rigdef import REST,IX
J=lambda n: REST[IX[n]][:,3]
def seg(p,a,b):
    ab=b-a; t=np.clip(((p-a)@ab)/(ab@ab),-.4,1.4)[:,None]; return a+ab*t,t[:,0]
def limb(f,v,bone,end,k,k2=None):
    """grow about the line bone->end by k (k2 at the far end), as far as the bone moves the point"""
    w=f['W'][:,IX[bone]]
    if w.max()<.02: return 0
    c,t=seg(v,J(bone),J(end)); s=k if k2 is None else k+(k2-k)*np.clip(t,0,1); return (np.asarray(s)-1)[...,None]*(v-c)*w[:,None] if np.ndim(s) else (s-1)*(v-c)*w[:,None]
def smooth(v,t,it,lam=.5):
    q,inv=np.unique(np.round(v,5),axis=0,return_inverse=True); inv=inv.ravel(); u=q.copy(); T=inv[t]; E=np.r_[T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]; E=np.r_[E,E[:,::-1]]; E=np.unique(E[E[:,0]!=E[:,1]],axis=0); n=np.bincount(E[:,0],minlength=len(u)); 
    e0=np.sort(np.r_[T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]],1); a,c=np.unique(e0,axis=0,return_counts=True); rim=np.zeros(len(u),bool); rim[a[c==1].ravel()]=True
    for i in range(it):
        for l in(lam,-lam*.96):   # there and back, so it does not shrink
            m=np.stack([np.bincount(E[:,0],u[E[:,1],k],len(u)) for k in range(3)],1)/np.maximum(n,1)[:,None]; d=(m-u)*l; d[rim]*=.25; u=u+d
    return u[inv]
def normals(v,t):
    q,inv=np.unique(np.round(v,5),axis=0,return_inverse=True); inv=inv.ravel(); f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); n=np.zeros((len(q),3))
    for k in range(3): np.add.at(n,inv[t[:,k]],f)
    n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12); return n[inv]
def about(v,c,k): return c+(v-c)*k
def chunk(F):
    pose=lambda f:f['piece']
    for i,f in enumerate(F):
        v=f['vr'].astype(np.float64); pc,mt=f['piece'],f['mat']; d=np.zeros_like(v); hand=pc in('bare_hands','bare_wrists','bare_forearms','bare_upper_arms')
        for s in('l','r'):
            if hand:
                d+=limb(f,v,'upperarm_'+s,'lowerarm_'+s,1.05)+limb(f,v,'lowerarm_'+s,'hand_'+s,1.05,1.12)+limb(f,v,'hand_'+s,'middle_01_'+s,1.12)
                for g in('index','middle','ring','pinky','thumb'):
                    for a,b in(('_01_','_02_'),('_02_','_03_'),('_03_','_04_leaf_')): d+=limb(f,v,g+a+s,g+b+s,1.17)
            elif pc=='bracers':
                leather=mt!='linen'; d+=limb(f,v,'lowerarm_'+s,'hand_'+s,1.30 if leather else 1.24,1.16 if leather else 1.12)+limb(f,v,'hand_'+s,'middle_01_'+s,1.14)
            elif pc in('shirt','shirt_yoke','cloak') and mt!='cloak':
                k={'cowl':1.14,'linen':1.16}.get(mt,1.07); d+=limb(f,v,'upperarm_'+s,'lowerarm_'+s,k)+limb(f,v,'clavicle_'+s,'upperarm_'+s,1.05 if mt=='cowl' else 1.02)
            elif pc=='boots':
                if mt in('wrap','leather','iron','leather2') and v[:,1].min()>.12: d+=limb(f,v,'calf_'+s,'foot_'+s,1.13,1.17)+limb(f,v,'foot_'+s,'ball_'+s,1.17)
                else:   # the shoe: wider and higher, a little longer, still flat on the ground
                    m=(v[:,0]>0)==(J('foot_'+s)[0]>0); c=np.array([J('foot_'+s)[0]*1.02,0,J('foot_'+s)[2]]); up=np.clip(v[:,1]/.12,0,1); d[m]+=((v[m]-c)*[.17,.13,.07]*np.c_[np.ones(m.sum()),np.ones(m.sum()),np.ones(m.sum())]); d[m,1]*=(1-.6*up[m])
            elif pc in('trousers',): d+=limb(f,v,'calf_'+s,'foot_'+s,1.10)*0+limb(f,v,'thigh_'+s,'calf_'+s,1.03)
        v=v+d
        if mt=='cowl': v=smooth(v,f['t'],14)
        f['vr']=v
    # belt kit: each thing grows about its own middle, pushed out so it keeps clear of the body
    grow=[((10,),1.42),((11,),1.18),((67,),1.55)]+[((k,),1.5) for k in range(16,33)]+[((33,34,35,36),1.20),((39,40,41,42),1.20),((59,60,61,62,63,64),1.10),((66,),1.25)]
    for ids,k in grow:
        P=np.concatenate([F[i]['vr'] for i in ids]); c=(P.min(0)+P.max(0))/2; r=c*[1,0,1]; r=r/max(np.linalg.norm(r),1e-9); half=np.abs((P-c)@r).max(); 
        for i in ids: F[i]['vr']=about(F[i]['vr'],c,k)+r*half*(k-1)*.9
    b=F[9]['vr']; m=(b[:,1].min()+b[:,1].max())/2; b[:,1]=m+(b[:,1]-m)*1.28; o=b*[1,0,1]; b+=o/np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-9)*.003
    for f in F:
        if f['mat']=='cowl': n=normals(f['vr'],f['t']); f['nr']=np.where((n*f['nr']).sum(1,keepdims=True)<0,-n,n)
