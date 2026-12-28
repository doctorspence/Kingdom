"""The strand sheet: 8 columns; 0-3 locks with split tips, 4-7 dense hair for the scalp skin and plaits."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
W,H=1024,1024; cw=W//8; r=np.random.RandomState(4); al=np.zeros((H,W)); lum=np.zeros((H,W)); hgt=np.zeros((H,W)); y=np.arange(H)/H; X=np.arange(cw)
for c in range(8):
    dense=c>=4; n=150 if dense else 78
    A=np.zeros((H,cw)); Lm=np.full((H,cw),.55 if dense else .5); Hg=np.zeros((H,cw))
    for s in range(n):
        x0=r.uniform(-4,cw+4) if dense else cw/2+np.clip(r.normal(0,.30),-.47,.47)*cw*.98; wv=r.uniform(1,4)*np.sin(y*r.uniform(3,9)+r.rand()*6.28)+r.uniform(-3,3)*np.sin(y*r.uniform(14,26)+r.rand()*6); conv=0 if dense else (x0-cw/2)*(-.42*np.clip((y-.55)/.45,0,1)**1.5+.10*np.sin(y*3)); x=x0+wv+conv
        end=1.1 if dense else np.clip(1-r.gamma(1.6,.075)-.16*abs(x0-cw/2)/(cw/2),.35,1.0); w=r.uniform(1.0,2.6) if dense else r.uniform(1.3,3.3); w=w*np.clip((end-y)/.16,0,1)**.7*np.clip(.55+y*6,0,1); d=np.abs(X[None]-x[:,None]); k=np.clip(w[:,None]-d+.5,0,1)*(y[:,None]<end); b=r.normal(.62,.13); z=r.rand(); sh=b*(1-.30*(d/np.maximum(w[:,None],.6))**2)+.05*np.sin(y*r.uniform(8,30)+r.rand()*6)[:,None]
        top=(z+.4*(1-(d/np.maximum(w[:,None],.6))**2))*k; m=top>Hg*np.where(k>.3,1,9); Lm=np.where(m,Lm*(1-k)+sh*k,Lm); Hg=np.where(m,top,Hg); A=np.maximum(A,k)
    if dense: z_=gaussian_filter(np.random.RandomState(c).rand(H,cw),(38,.9)); z_=(z_-z_.mean())/z_.std(); A=np.clip(.72+.20*z_,.44,1.0)   # the scalp's hair thins strand by strand where it fades out
    al[:,c*cw:(c+1)*cw]=A; lum[:,c*cw:(c+1)*cw]=Lm; hgt[:,c*cw:(c+1)*cw]=Hg
# painted: broad soft strokes with a few fine strands on top
lum=np.concatenate([(lambda q:.38*q+.62*gaussian_filter(q,(26,3.2)))(lum[:,c*cw:(c+1)*cw]) for c in range(8)],1); hgt=np.concatenate([(lambda q:.30*q+1.0*gaussian_filter(q,(26,3.2)))(hgt[:,c*cw:(c+1)*cw]) for c in range(8)],1)
# colour runs on under the cut-out edges so nothing dark shows there
bl=gaussian_filter(lum*al,(6,3))/np.maximum(gaussian_filter(al,(6,3)),1e-3); lum=np.where(al>.5,lum,np.where(bl>.1,bl,.55)); lum=np.clip(lum/ .60,0,1.35)
hg=gaussian_filter(hgt,.7); gx=np.gradient(hg,axis=1); gy=np.gradient(hg,axis=0); n=np.stack([-gx*1.6,gy*.4*0,np.ones_like(gx)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
g=np.clip(lum*.74,0,1); Image.fromarray((np.dstack([g,g,g,al])*255).astype(np.uint8),'RGBA').save('t_hair.png'); Image.open('t_hair.png').save('tex/martial_hair.png'); Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).save('tex/martial_hair_n.png'); print(al[:,:512].mean(),lum.mean())
