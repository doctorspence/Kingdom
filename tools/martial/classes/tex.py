"""tiling weaves, seen from 16 cm: wool (soft twill, fuzz) and linen (plain, slubs), and rope fibre. grey pictures, coloured by the shader"""
import numpy as np; from PIL import Image; from scipy.ndimage import gaussian_filter as G
import os; os.makedirs('ctex',exist_ok=True); N=1024; r=np.random.default_rng(2); sv=lambda a,f:Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8)).save('ctex/'+f)
def nz(sx,sy): a=G(r.normal(size=(N,N)),(sy,sx),mode='wrap'); return a/a.std()
yy,xx=np.mgrid[0:N,0:N]/N
def weave(name,threads,twill,slub,fuzz,bone=0):
    u=xx*threads+.05*nz(30,60); v=yy*threads+.05*nz(60,30); iu,iv=np.floor(u).astype(int),np.floor(v).astype(int); fu,fv=u-iu-.5,v-iv-.5; over=((iu*np.where((iu//bone)%2,1,-1)+iv)%4<2) if bone else ((iu+iv)%4<2) if twill else ((iu+iv)%2==0)
    tu=r.normal(size=threads+2); tv=r.normal(size=threads+2); wu=np.sqrt(np.clip(1-(fu*2)**2,0,1)); wv=np.sqrt(np.clip(1-(fv*2)**2,0,1)); h=np.where(over,wu*(.75+.25*np.cos(fv*np.pi)),wv*(.75+.25*np.cos(fu*np.pi))); col=np.where(over,tu[iu%threads],tv[iv%threads])
    f=nz(.8,.8); st=nz(1,14)*.5+nz(14,1)*.5; big=nz(60,60); mid=nz(14,14); h=G(h,.7,mode='wrap')*(1-fuzz*.45)+fuzz*(.10*f+.12*st)+slub*.12*np.maximum(col,0)
    c=.60+.16*(h-h.mean())/h.std()*.6+.045*col*(1+slub)+.03*st+.035*mid+.03*big+.03*f*fuzz
    gy,gx=np.gradient(G(h,.6,mode='wrap')*N/threads*.55); n=np.stack([-gx,gy,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True); c=.60+(c-.60)*.55; sv(c,name+'_weave.png'); sv(n*.5+.5,name+'_weave_normal.png')
weave('wool',112,True,.4,1.); weave('linen',150,False,1.1,.35)
big=sum(nz(s,s)*w for s,w in((90,1),(36,.6),(13,.35),(4,.15))); b2=sum(nz(s,s)*w for s,w in((50,1),(18,.7),(6,.4))); st=sum(np.maximum(nz(s*.8,s*2.2)-1.1,0)*w for s,w in((22,1),(9,.8))); sv(np.stack([.5+.17*big,.5+.17*b2,np.clip(st*.6,0,1)],-1),'cloth_stains.png'); 
sc=np.zeros((N,N)); 
for k in range(420):
    x,y,a,l=r.random()*N,r.random()*N,r.normal(0,.5)+(r.random()<.3)*1.5,r.integers(30,260); t=np.arange(l); sc[(y+t*np.sin(a)).astype(int)%N,(x+t*np.cos(a)).astype(int)%N]+=r.random()
sc=G(sc,.8,mode='wrap'); pit=np.maximum(nz(5,5)-1.6,0); h=.25*big-.35*pit; sv(np.stack([np.ones_like(h)*.97-.25*np.clip(pit,0,1),np.clip(.45+.02*big+.05*b2+.35*np.clip(pit,0,1)-.2*sc,0,1),np.clip(1-.35*pit,0,1)],-1),'steel_orm.png'); alb=np.clip(.44+.012*big+.02*b2+.10*sc-.10*np.clip(pit,0,1),0,1); sv(np.stack([alb*1.02,alb,alb*.98],-1)**(1/1.4),'steel_albedo.png'); gy,gx=np.gradient(G(b2*2+nz(9,9)*1.0-6*sc-3*pit,1.2,mode='wrap')*.35); m=np.stack([-gx,gy,np.ones_like(h)],-1); m/=np.linalg.norm(m,axis=-1,keepdims=True); sv(m*.5+.5,'steel_normal.png'); print('ok')
r=np.random.default_rng(12); weave('habit',72,True,.7,.9,12)      # heavy undyed wool in herringbone
