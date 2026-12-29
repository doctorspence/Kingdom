"""The scan's fine relief as a height map (its normal map, integrated) -> lps/h.npy in texture pixels"""
import numpy as np, scipy.fft as F
from PIL import Image
n=np.asarray(Image.open('lps/nrm.png').convert('RGB')).astype(np.float32)/255*2-1; x,y=n[...,0],n[...,1]; print('mean',x.mean(),y.mean(),'std',x.std(),y.std())
x=x-np.median(x); y=y-np.median(y); nz=np.sqrt(np.clip(1-x*x-y*y,.05,1)); p,q=x/nz,y/nz
# a true relief has no curl: that tells which way the two channels point
c=lambda a,b:np.abs(np.gradient(a,axis=0)-np.gradient(b,axis=1))[1200:2600,1400:2700].mean()
print('curl same',c(p,q),'flipped',c(p,-q)); sg=1 if c(p,q)<c(p,-q) else -1
def solve(p,q,lo=90.):
    N=4096; wx=F.rfftfreq(N)*2*np.pi; wy=F.fftfreq(N)[:,None]*2*np.pi; P,Q=F.rfft2(p,workers=8),F.rfft2(q,workers=8); d=wx**2+wy**2; d[0,0]=1; H=(-1j*wx*P-1j*wy*Q)/d; r=np.sqrt(wx**2+wy**2)/(2*np.pi); H*=1-np.exp(-(r*lo)**2*.7); return F.irfft2(H,s=(N,N),workers=8)
h=solve(-p,-sg*q).astype(np.float32); print('height std px',h.std(),np.abs(h).max())
np.save('lps/h.npy',h)
g=lambda a,k:(np.clip(a/k*.5+.5,0,1)*255).astype(np.uint8)
Image.fromarray(np.hstack([g(h[1100:2100,1500:2500],3.),g(h[2000:3000,1500:2500],3.)])).save('shots/h.png')
# known hairs stand out from the skin: is up really up?
col=np.asarray(Image.open('lps/col.png').convert('L')).astype(np.float32); b=col-np.asarray(Image.open('lps/col.png').convert('L').resize((512,512),Image.BOX).resize((4096,4096),Image.BILINEAR)); m=b[1000:1120,1580:1980]; hh=h[1000:1120,1580:1980]; print('height of dark brow hairs',hh[m<-25].mean(),'between',hh[m>5].mean())
