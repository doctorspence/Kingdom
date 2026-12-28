import sys; sys.path.insert(0,'.')
from cloth import *
# run_grid.py -- name frames grow mass tension bend colliders selfc
a=argv(); clear(); d=np.load(a[0]+'0.npz'); o=from_faces('g',G2B(d['v']),d['q']); body_collider(.005)
for f in a[6].split(','):
    if f: q=np.load(f); collider(f,q['v'],q['t'],.005)
vv=sim(o,d['pin'] if d['pin'].max()>0 else None,frames=int(a[1]),grow=float(a[2]),mass=float(a[3]),tension=float(a[4]),bend=float(a[5]),selfc=a[7]=='1',quality=5,damp=8)
v=B2G(vv); print('nan',np.isnan(v).sum(),v.min(0).round(3),v.max(0).round(3)); k={x:d[x] for x in d.files if x not in('v','c','pin')}; np.savez(a[0]+'1.npz',v=v,v0=d['v'],**k)
