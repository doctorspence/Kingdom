"""Worn leather: a grain that repeats, as grey + relief. -> tex/leather_grain.png, leather_grain_normal.png"""
import numpy as np; from PIL import Image; from scipy.spatial import cKDTree; from scipy.ndimage import gaussian_filter
N=1024; r=np.random.default_rng(3); g=np.stack(np.meshgrid(np.arange(N),np.arange(N)),-1).reshape(-1,2)/N
def cells(n,s):
    p=np.random.default_rng(s).random((n,2)); q=np.vstack([p+[a,b] for a in(-1,0,1) for b in(-1,0,1)]); d,_=cKDTree(q).query(g,k=2,workers=6); return (d[:,1]-d[:,0]).reshape(N,N)*np.sqrt(n)
def noise(s,seed): x=gaussian_filter(np.random.default_rng(seed).standard_normal((N,N)),s,mode='wrap'); return x/x.std()
c=np.clip(cells(5200,1)*2.6,0,1)**.6; c2=np.clip(cells(420,2)*5,0,1)          # pebbled grain, long creases
h=.72*c+.28*c2+.05*noise(1.2,4)+.10*noise(14,5)
scr=np.zeros((N,N))
for _ in range(70):
    x,y=r.random(2)*N; a=r.normal(0,.9); L=r.integers(20,170); t=np.arange(L); scr[(y+np.sin(a)*t).astype(int)%N,(x+np.cos(a)*t).astype(int)%N]=r.uniform(.4,1)
scr=gaussian_filter(scr,.8,mode='wrap'); h-=.5*scr
a=np.clip(.30+.42*c*c2**.35+.05*noise(22,7)+.05*noise(3,8)+.45*scr,0,1); Image.fromarray((a*255).astype(np.uint8)).convert('RGB').save('tex/leather_grain.png')
dx=(np.roll(h,-1,1)-np.roll(h,1,1))*2.2; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*2.2; n=np.stack([-dx,dy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).save('tex/leather_grain_normal.png')
