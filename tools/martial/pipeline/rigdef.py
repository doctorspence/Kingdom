"""Joint positions in the sculpt (game axes: x left, y up, z front) and the maps to the game's skeleton."""
import numpy as np, json, os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','rig')
I=json.load(open(R+'/info.json')); BN=I['bones']; PAR=I['parents']; IX={n:i for i,n in enumerate(BN)}
REST=np.load(R+'/rest.npy').astype(np.float64); POSES=np.load(R+'/poses.npy').astype(np.float64)
UJ={n:REST[i,:,3] for n,i in IX.items()}
def A(*x): return np.array(x,float)
H={ # sculpt joints, left side
 'pelvis':A(0,.845,-.02),'spine_01':A(0,.965,.0),'spine_02':A(0,1.082,.0),'spine_03':A(0,1.212,.0),'neck_01':A(0,1.383,.005),'Head':A(0,1.46,.04),
 'clavicle_l':A(.02,1.36,.05),'upperarm_l':A(.163,1.338,-.012),'lowerarm_l':A(.289,1.100,-.004),'hand_l':A(.3745,.884,.062),
 'thigh_l':A(.086,.862,.008),'calf_l':A(.137,.462,-.016),'foot_l':A(.170,.078,-.056),'ball_l':A(.218,.012,.058),'ball_leaf_l':A(.243,.010,.118)}
f={'index':[(.4104,.805,.13),(.4194,.7833,.1476),(.42,.7598,.1605),(.4225,.743,.171)],
   'middle':[(.4192,.7956,.1106),(.4296,.7688,.1235),(.4322,.7394,.1362),(.436,.719,.149)],
   'ring':[(.4188,.7885,.0884),(.4302,.7593,.0983),(.4279,.7332,.1063),(.431,.714,.116)],
   'pinky':[(.4107,.7858,.0661),(.4213,.7579,.0631),(.4236,.7395,.0626),(.429,.722,.062)]}
for n,p in f.items():
    p=np.array(p); back=p[0]-p[1]; back/=np.linalg.norm(back)
    towrist=H['hand_l']-p[1]; towrist/=np.linalg.norm(towrist); dirn=.55*back+.45*towrist; dirn/=np.linalg.norm(dirn)
    L=np.linalg.norm(p[2]-p[1])*1.62; mcp=p[1]+dirn*L
    for k,q in zip(('_01_l','_02_l','_03_l','_04_leaf_l'),(mcp,p[1],p[2],p[3])): H[n+k]=q
H['thumb_01_l']=A(.3735,.866,.090); H['thumb_02_l']=A(.3683,.8435,.1255); H['thumb_03_l']=A(.3695,.8185,.157); H['thumb_04_leaf_l']=A(.3695,.809,.178)
for k in list(H):
    if k.endswith('_l'): H[k[:-2]+'_r']=H[k]*A(-1,1,1)
CHILD={'pelvis':'spine_01','spine_01':'spine_02','spine_02':'spine_03','spine_03':'neck_01','neck_01':'Head'}
for s in 'lr':
    CHILD.update({f'clavicle_{s}':f'upperarm_{s}',f'upperarm_{s}':f'lowerarm_{s}',f'lowerarm_{s}':f'hand_{s}',f'hand_{s}':f'middle_01_{s}',
      f'thigh_{s}':f'calf_{s}',f'calf_{s}':f'foot_{s}',f'foot_{s}':f'ball_{s}',f'ball_{s}':f'ball_leaf_{s}'})
    for n in ('index','middle','ring','pinky','thumb'):
        CHILD.update({f'{n}_01_{s}':f'{n}_02_{s}',f'{n}_02_{s}':f'{n}_03_{s}',f'{n}_03_{s}':f'{n}_04_leaf_{s}'})
DEFORM=list(CHILD)+['Head']
def top4(W,k=4):
    W=W.copy(); o=np.argsort(-W,1)[:,k:]; np.put_along_axis(W,o,0,1); W[W<.004]=0; return W/W.sum(1,keepdims=True)
def skin(v,W,M):
    X=np.einsum('vb,bij->vij',W,M[:,:3,:]) if M.shape[1]==4 else np.einsum('vb,bij->vij',W,M)
    return np.einsum('vij,vj->vi',X,np.c_[v,np.ones(len(v))])
def unskin(v,W,M):
    X=np.einsum('vb,bij->vij',W,M[:,:3,:]); return np.linalg.solve(X[:,:,:3],(v-X[:,:,3])[:,:,None])[:,:,0]
def game_mats(k):
    P=np.zeros((len(BN),4,4)); P[:,3,3]=1; P[:,:3]=POSES[k]; R4=np.zeros_like(P); R4[:,3,3]=1; R4[:,:3]=REST
    return P@np.linalg.inv(R4)
def tris(li,ls,lt):
    o=[]
    for s,t in zip(ls,lt):
        for j in range(1,t-1): o.append((li[s],li[s+j],li[s+j+1]))
    return np.array(o)
G2B=lambda v: np.stack([v[:,0],-v[:,2],v[:,1]],1)
B2G=lambda v: np.stack([v[:,0],v[:,2],-v[:,1]],1)
