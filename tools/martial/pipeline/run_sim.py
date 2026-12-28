import sys; sys.path.insert(0,'.')
from cloth import *
# run_sim.py -- name out frames grow mass tension bend colliders(comma, npz) [selfc]
a=argv(); clear(); d=np.load(a[0]+'0.npz'); o=from_faces('g',G2B(d['v']),d['t']); body_collider(.004)
for f in a[7].split(','):
    if f: q=np.load(f); collider(f,q['v'],q['t'],.004)
vv=sim(o,d['pin'],frames=int(a[2]),grow=float(a[3]),cinch=G2B(d['c']),mass=float(a[4]),tension=float(a[5]),bend=float(a[6]),selfc=len(a)>8,quality=5)
v=B2G(vv); print('nan',np.isnan(v).sum(),v.min(0).round(3),v.max(0).round(3)); np.savez(a[1]+'1.npz',v=v,t=d['t'],v0=d['v'])
