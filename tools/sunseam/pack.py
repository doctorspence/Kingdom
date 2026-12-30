"""Bake near-field self occlusion in rest pose and group details by their visible grade range."""
from pathlib import Path
import sys, json
import numpy as np
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh
root=Path(sys.argv[1])
def bake(v,n,t):
    scene=EmbreeScene()
    geometry=TriangleMesh(scene,v.astype('f'),t.astype('i'))
    rng=np.random.default_rng(421)
    hits=0.
    for _ in range(40):
        d=rng.normal(size=n.shape)
        d=n+d/np.linalg.norm(d,axis=1,keepdims=True)
        d/=np.linalg.norm(d,axis=1,keepdims=True)
        dist=scene.run((v+.0014*n).astype('f'),d.astype('f'),query='DISTANCE')
        hits+=np.maximum(0,1.-dist/.063)
    return 1.-.72*hits/40
def write(a):
    start=stream.tell()
    a.astype('<i4' if a.dtype.kind in 'iu' else '<f4').tofile(stream)
    return [start,a.size]
for part in sys.argv[2:] or ['top','bottom','hat']:
    p=dict(np.load(root/(part+'.npz')))
    v,n,t=p['v'],p['n'],p['t']
    lo=p.get('tier',np.zeros(len(v),int)).astype(int)
    hi=p.get('max_tier',np.full(len(v),4,int)).astype(int)
    assert np.max(abs(p['w'].sum(axis=1)-1))<.001 and p['w'].min()>=-1e-6
    for a in [lo,hi,p['mat']]: assert not np.ptp(a[t],axis=1).any()
    for arr in p.values(): assert np.isfinite(arr).all()
    occlusion=bake(v,n,t[hi[t[:,0]]==4])
    # Keep the hose fixed to the legs. Negative values identify only the two cord ends.
    flex=np.zeros(len(v))
    if part=='bottom':
        flex=np.where(p['mat']==4,0.,1.5-v[:,1])
    if part=='top':
        flex=np.where(p['mat']==5,-np.clip((.994-v[:,1])/.17,0,1),0.)
    attrs=dict(v=v,n=n,uv=p['uv'],b=p['b'].astype(int),w=p['w'].astype(float),
               c=np.c_[p['c'],occlusion],uv2=np.c_[p['mat'],flex])
    groups=[]
    with open(root/(part+'.bin'),'wb') as stream:
        for l,h in sorted(set(zip(lo.tolist(),hi.tolist()))):
            keep=(lo[t[:,0]]==l)&(hi[t[:,0]]==h)
            if not keep.any(): continue
            indices,inv=np.unique(t[keep,::-1].ravel(),return_inverse=True)
            groups.append(dict(low=l,high=h,t=write(inv),**{k:write(a[indices]) for k,a in attrs.items()}))
            print(part,l,h,len(indices),keep.sum())
    (root/(part+'.json')).write_text(json.dumps(groups))
