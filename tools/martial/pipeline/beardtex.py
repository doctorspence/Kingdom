"""The fine sheet for beards: 8 columns like hairtex.py, but single thin hairs with soft ends and skin showing between them."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as G
W=H=2048; cw=W//8; r=np.random.RandomState(11); A=np.zeros((H,W)); L=np.full((H,W),.5); Z=np.zeros((H,W)); y=np.arange(H)/H; X=np.arange(cw)
for c in range(8):
    dense=c>=4; a=np.zeros((H,cw)); l=np.full((H,cw),.45); z=np.zeros((H,cw))
    for s in range(150 if dense else 34):
        x0=r.uniform(0,cw) if dense else cw/2+r.uniform(-.44,.44)*cw; bend=0 if dense else r.normal(0,.055)*cw*y**2+(x0-cw/2)*.16*y; x=x0+bend+r.uniform(1,4)*np.sin(y*r.uniform(3,8)+r.rand()*6.28); e0=r.uniform(0,.30) if not dense else -.1; end=1.2 if dense else np.clip(1-r.gamma(1.8,.11),.30,.99)
        w=r.uniform(1.0,1.9)*np.clip((end-y)/.35,0,1)**.6*np.clip((y-e0)/.10,0,1); d=np.abs(X[None]-x[:,None]); k=np.clip(w[:,None]-d+.5,0,1); b=np.clip(r.normal(.50,.15),.18,.95); q=b*(1-.25*(d/np.maximum(w[:,None],.6))**2)*(.80+.35*y)[:,None]; t=(r.rand()+.3)*k; m=t>z; l=np.where(m,l*(1-k)+q*k,l); z=np.where(m,t,z); a=np.maximum(a,k*np.clip(1.15-.45*y,0,1)[:,None])
    if dense: a=np.clip(.40+.55*a,0,1)
    s_=slice(c*cw,(c+1)*cw); A[:,s_]=a; L[:,s_]=l; Z[:,s_]=z
bl=G(L*A,(5,3))/np.maximum(G(A,(5,3)),1e-3); L=np.where(A>.35,L,np.where(bl>.05,bl,.45)); h=G(Z,1.); gx=np.gradient(h,axis=1); n=np.stack([-gx*2,0*gx,np.ones_like(gx)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
Image.fromarray((np.dstack([L,L,L,A]).clip(0,1)*255).astype(np.uint8),'RGBA').save('tex/martial_beard.png'); Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).resize((1024,1024)).save('tex/martial_beard_n.png'); print('covered',(A[:,:W//2]>.4).mean().round(2),'light',L[A>.5].mean().round(2))
