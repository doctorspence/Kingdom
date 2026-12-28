import numpy as np
d=np.load('male.npz'); v=d['v0'][:, [0,2,1]].copy(); v[:,2]*=-1   # godot axes
li,ls,lt=d['li0'],d['ls0'],d['lt0']; fs=d['faceset']
for f in np.unique(fs):
    idx=np.concatenate([li[ls[i]:ls[i]+lt[i]] for i in np.where(fs==f)[0]]); p=v[np.unique(idx)]
    if p[:,0].mean()<-0.01: continue
    print(f,len(p),'c',p.mean(0).round(3),'min',p.min(0).round(3),'max',p.max(0).round(3))
