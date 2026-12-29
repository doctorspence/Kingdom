"""a small tile of pores and fine lines (repeats), from the scan's forehead and cheek -> tex/martial_pores.png"""
import numpy as np,cv2; from PIL import Image
Z=np.load('maps_4096.npz'); h=Z['h']; S=512
def tile(x,y):
    a=h[y:y+S+128,x:x+S+128].astype(np.float32); a=a-cv2.GaussianBlur(a,(0,0),7); t=a[:S,:S].copy(); w=np.linspace(0,1,128); t[:,:128]=a[:S,:128]*w+a[:S,S:S+128]*(1-w); b=np.vstack([a[:,:]])[S:S+128,:S].copy(); bb=a[S:S+128,S:S+128]; b[:,:128]=b[:,:128]*w+bb*(1-w); t[:128]=t[:128]*w[:,None]+b*(1-w)[:,None]; return t/t.std()
t=tile(1000,560); r=np.random.default_rng(1); f=np.fft.rfft2(r.standard_normal((S,S))); k=np.hypot(np.fft.fftfreq(S)[:,None],np.fft.rfftfreq(S)[None]); n=np.fft.irfft2(f*np.exp(-((k-.12)/.05)**2)); t=t*.8+n/n.std()*.45
g=lambda a,ax:(np.roll(a,-1,ax)-np.roll(a,1,ax))/2; nx,ny=-g(t,1)*.30,g(t,0)*.30; N=np.dstack([nx,ny,np.ones_like(nx)]); N/=np.linalg.norm(N,axis=2,keepdims=True); Image.fromarray(((N*.5+.5)*255).astype(np.uint8)).save('tex/martial_pores.png'); im=np.full((8,8,4),255,np.uint8); im[...,:3]=(np.array([.5892,.3141,.2238])**(1/2.2)*255); im[...,3]=0; Image.fromarray(im).save('tex/martial_bust.png'); print(np.abs(nx).mean())
