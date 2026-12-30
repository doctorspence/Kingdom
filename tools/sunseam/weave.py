"""Bake tileable micro-relief, dye, occlusion and roughness and non-metal masks. All measurements in px in the master."""
from pathlib import Path
import numpy as np, cv2
from scipy.ndimage import gaussian_filter as blur
from PIL import Image
out=Path("assets/equipment/Armor/Sunseam")
rng=np.random.default_rng(129)
def noise(n,k,l=None):
    a=rng.normal(size=(l or k,k)).astype('f')
    return cv2.resize(a,(n,n),interpolation=cv2.INTER_CUBIC)
def tile(n):
    y,x=np.mgrid[:n,:n].astype('f')/n
    return x,y
def clip(a):return np.clip(a,0,1)
def surface(col,h,r,m,ao,power=1.):
    dx=(np.roll(h,1,1)-np.roll(h,-1,1))*power
    dy=(np.roll(h,-1,0)-np.roll(h,1,0))*power
    s=np.sqrt(1+dx*dx+dy*dy)
    normal=np.stack([dx/s,dy/s,1/s],2)*.5+.5
    return [np.clip(a,0,255).astype('uint8') for a in [col,255*normal,255*np.stack(np.broadcast_arrays(ao,r,m),2)]]
def save(name,planes):
    for kind,p in zip(['albedo','normal','orm'],planes):
        Image.fromarray(p).save(out/(name+'_'+kind+'.png'),compress_level=2)
def tint(c,s):
    return np.array(c,'f')[None,None,:]*s[...,None]
def wool():
    n=2048;x,y=tile(n)
    # 2/2 broken twill. Each pick alternates above and below the warp.
    u=x*338+noise(n,9)*.72+noise(n,370,30)*.14
    v=y*370+noise(n,10)*.6+noise(n,26,360)*.16
    line=np.cos(1.570796*(u-v))
    ridge=np.where(line>0,np.cos(6.283*u),np.cos(6.283*v))
    slub=noise(n,350,17)+noise(n,16,355)
    fleck=noise(n,n)
    fade=noise(n,8)*.035+noise(n,42)*.023+noise(n,200)*.018
    fibre=blur(fleck,(.4,1.2))
    h=.17*ridge+.22*abs(line)+.12*slub+.115*fleck+.21*fibre
    k=1+fade+slub*.024+.073*ridge+.08*fleck+.104*fibre
    col=tint([49,79,87],k)+tint([26,15,8],clip(slub-.96)*.55)
    return surface(col,h,.832+fade+.034*fleck,0,.92+.08*ridge,.76)
def hide():
    n=2048;x,y=tile(n)
    # cracked pebble grain with meandering compression wrinkles
    u=x*198+.46*noise(n,11)+.18*noise(n,97)
    v=y*298+.62*noise(n,12)+.31*noise(n,103)
    du=np.floor(u).astype(int);dv=np.floor(v).astype(int)
    d=9.;e=9.
    for i in range(-1,2):
        for j in range(-1,2):
            ra=np.sin((du+i)*412.36+(dv+j)*457.1)*2371
            f=(u-du-i-ra%1)**2+(v-dv-j-(ra*43.237)%1)**2
            e=np.minimum(e,np.maximum(d,f));d=np.minimum(d,f)
    grain=clip((e-d)*4)**.43
    pore=noise(n,n);patch=noise(n,9)*.063+noise(n,29)*.043
    crease=np.exp(-8*abs(np.sin(26*x+59*y+noise(n,6)*2)))*clip(.5+noise(n,8))
    h=.46*grain-1.32*blur(crease,1.4)+.07*pore+patch
    return surface(tint([96,59,39],.81+.23*grain+patch+.055*pore-.23*crease),h,.57+patch+.1*(1-grain),0,.75+.25*grain-.22*crease,.85)

save("loom",wool())
save("findings",hide())
