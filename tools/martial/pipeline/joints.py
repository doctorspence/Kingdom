import numpy as np
d=np.load('male.npz'); v=d['v0'][:, [0,2,1]].copy(); v[:,2]*=-1
li,ls,lt=d['li0'],d['ls0'],d['lt0']; fs=d['faceset']
V={f:set(np.concatenate([li[ls[i]:ls[i]+lt[i]] for i in np.where(fs==f)[0]])) for f in np.unique(fs)}
def b(a,c):
    s=[i for i in V[a]&V[c] if v[i,0]>0.001]
    if not s: return None
    p=v[s]; return p.mean(0).round(4), len(s), (p.max(0)-p.min(0)).round(3)
for n,a,c in [('shoulder',1,21),('elbow',21,12),('wrist',12,9),('hip',18,24),('knee',24,15),('ankle',15,14),('neck',1,17),
  ('idx1',9,76),('idx2',76,77),('idx3',77,78),('mid1',9,72),('mid2',72,73),('mid3',73,74),('ring1',9,68),('ring2',68,69),('ring3',69,70),('pin1',9,64),('pin2',64,65),('pin3',65,66),('th1',9,80),('th2',80,81),('th3',81,82)]:
    print(n,b(a,c))
import itertools
for a,c in itertools.combinations(sorted(V),2):
    if a<30 and c<48 and V[a]&V[c]: print(a,c,len(V[a]&V[c]),end='; ')
