"""Splits the scan's colour into clean skin, stubble and brows -> lps/skin.npy (linear), lps/stub.npy, lps/skin_h.npy"""
import numpy as np,cv2
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter as G
c=np.asarray(Image.open('lps/col.png').convert('RGB')).astype(np.float32)/255; h=np.load('lps/h.npy'); N=4096
sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def poly(p,blur):
    I=Image.new('L',(1024,1024)); ImageDraw.Draw(I).polygon([(x/4,y/4) for x,y in p],fill=255); return cv2.resize(G(np.asarray(I).astype(np.float32)/255,blur/4),(N,N),interpolation=cv2.INTER_LINEAR)
# ---- hairs: darker than the skin round them, in the beard's area
L=c@np.array([.3,.59,.11],np.float32); k=cv2.resize(L,(2048,2048),interpolation=cv2.INTER_AREA)
hi=cv2.dilate(k,np.ones((9,9),np.uint8)); hi=cv2.blur(hi,(25,25)); hi=cv2.resize(hi,(N,N),interpolation=cv2.INTER_LINEAR)
med=cv2.medianBlur((cv2.resize(L,(1024,1024),interpolation=cv2.INTER_AREA)*255).astype(np.uint8),31).astype(np.float32)/255; med=cv2.resize(med,(N,N))
beard=poly([(1290,1480),(1450,1480),(1560,1640),(1640,1760),(1760,1830),(1830,1700),(2000,1700),(2090,1700),(2270,1700),(2330,1830),(2440,1760),(2560,1600),(2660,1460),(2820,1440),(2860,1900),(2800,2400),(2500,2760),(2250,3050),(2045,3150),(1840,3050),(1600,2760),(1320,2400),(1260,1900)],40)
lips=poly([(1800,1903),(1880,1850),(2000,1828),(2045,1836),(2090,1828),(2210,1850),(2305,1903),(2210,1965),(2045,1996),(1880,1965)],10)
dark=np.clip((hi-L)/np.maximum(hi,.05),0,1)
stub=sst(.10,.42,dark)*beard*(1-lips); stub=np.maximum(stub,0)
# ---- clean skin: hairs filled from the skin between them (weighted average that leaves them out)
def fill(c,w,s):
    o=np.zeros_like(c); d=G(w,s)+1e-4
    for i in range(c.shape[2]): o[...,i]=G(c[...,i]*w,s)/d
    return o
half=lambda a:cv2.resize(a,(2048,2048),interpolation=cv2.INTER_AREA); up=lambda a:cv2.resize(a,(N,N),interpolation=cv2.INTER_CUBIC)
m=np.clip(cv2.dilate(sst(.05,.16,dark),np.ones((5,5),np.uint8)),0,1); w=half((1-m)**2+.0); b=beard*(1-lips)
base=up(fill(half(c),w+1e-3,7.)); 
# the shadow of beard under the skin goes too: match the bearded area's slow colour to the bare cheek's
slow=up(cv2.resize(cv2.GaussianBlur(cv2.resize(base,(512,512),interpolation=cv2.INTER_AREA),(0,0),10),(2048,2048),interpolation=cv2.INTER_LINEAR))
ck=slow[1500:1640,1700:1840].reshape(-1,3).mean(0)*.5+slow[1500:1640,2260:2400].reshape(-1,3).mean(0)*.5; print('cheek',ck,'beard',slow[2300,1750],slow[2300,2300])
want=ck*np.array([.965,.955,.95]); ratio=want/np.maximum(slow,.05); base2=base*(1+(np.clip(ratio,.8,1.6)-1)*(.80*b)[...,None])
def quilt(a,seed,lim=None,sg=0):
    '''a big sheet of skin from one patch: mirrored tiles at random places, mixed by soft noise so that nothing repeats'''
    a=a.astype(np.float32); a=a if a.ndim==3 else a[...,None]
    if sg: a=np.stack([a[...,i]-cv2.GaussianBlur(a[...,i],(0,0),sg) for i in range(a.shape[2])],-1)
    if lim: a=np.clip(a,-lim,lim)
    t=np.concatenate([a,a[:,::-1]],1); t=np.concatenate([t,t[::-1]],0); r=np.random.default_rng(seed); O=[]; M=[]
    for i in range(5):
        y,x=r.integers(0,t.shape[0]),r.integers(0,t.shape[1]); q=np.roll(t,(y,x),(0,1)); q=q[::-1] if i%2 else q; q=q.transpose(1,0,2) if i>2 else q; O.append(np.tile(q,(N//q.shape[0]+1,N//q.shape[1]+1,1))[:N,:N]); M.append(cv2.resize(cv2.GaussianBlur(r.standard_normal((160,160)).astype(np.float32),(0,0),1.6),(N,N),interpolation=cv2.INTER_CUBIC)*22)
    M=np.stack(M,-1); M=np.exp(M-M.max(-1,keepdims=True)); M/=np.sqrt((M*M).sum(-1,keepdims=True)); o=sum(O[i]*M[...,i:i+1] for i in range(5)); return o if o.shape[2]>1 else o[...,0]
# pores for the filled area: the relief's own small dips and the cheek's fine grain
grain=c-up(cv2.GaussianBlur(half(c),(0,0),3.)); 
T=quilt(grain[1380:1660,1660:1860],1,.045)
skin=c*(1-b[...,None])+(base2+T*.85)*b[...,None]
# ---- brows out: filled with forehead skin
brow=np.maximum(poly([(1470,1215),(1500,1110),(1600,1000),(1700,950),(1880,975),(1995,1050),(2010,1110),(1960,1120),(1850,1105),(1740,1100),(1650,1120),(1590,1180)],14),poly([(2075,1110),(2110,1040),(2200,975),(2380,950),(2520,990),(2610,1100),(2590,1190),(2500,1160),(2440,1120),(2330,1105),(2210,1115),(2130,1125)],14)); brow=np.maximum(brow,poly([(1990,1070),(2095,1070),(2085,1190),(2000,1190)],16)*.9)
wb=half(1-np.clip(brow*3,0,1)); lowb=up(fill(half(skin),wb**4+1e-5,34.)); T2=quilt(grain[740:930,1800:2290],2,.05)
bb=np.clip(brow*1.6,0,1)[...,None]; skin=skin*(1-bb)+(lowb+T2)*bb
# ---- relief: hairs out of the beard and brow, pores in from the cheek and forehead
hf=h-cv2.GaussianBlur(h,(0,0),6.); hl=h-hf
def tile(a,y0,y1,x0,x1): a=a[y0:y1,x0:x1]; a=a-cv2.GaussianBlur(a,(0,0),9.); t=np.concatenate([np.concatenate([a,a[:,::-1]],1),np.concatenate([a,a[:,::-1]],1)[::-1]],0); return np.tile(t,(N//t.shape[0]+1,N//t.shape[1]+1))[:N,:N]
hb=np.clip(brow*1.6,0,1); hs=h*(1-b*.75)+(hl*.9+quilt(h[1380:1660,1660:1860],3,1.2,9.))*b*.75; hs=hs*(1-hb)+quilt(h[740:930,1800:2290],4,1.2,9.)*hb
# ---- the scan's own moles, spots and the scar: this is another man
LL=skin@np.array([.3,.59,.11],np.float32); red=skin[...,0]-skin[...,1]; k2=half(LL); lm=up(cv2.medianBlur((k2*255).astype(np.uint8),41).astype(np.float32)/255); rm=up(cv2.medianBlur((np.clip(half(red),0,1)*255).astype(np.uint8),41).astype(np.float32)/255)
spot=np.maximum(sst(.09,.16,lm-LL),sst(.07,.12,red-rm))*(1-lips)*(1-hb); face=np.zeros((N,N),np.float32); face[900:2900,900:3200]=1; spot=G(cv2.dilate(spot,np.ones((13,13),np.uint8)),4)*np.where(face>0,.85,.6); eyes=np.maximum(poly([(1590,1130),(1900,1130),(1900,1300),(1590,1300)],20),poly([(2190,1130),(2510,1130),(2510,1300),(2190,1300)],20)); spot*=1-eyes; spot=np.clip(spot,0,1)
sm=up(fill(half(skin),half(1-spot)**4+1e-4,9.)); skin=skin*(1-spot[...,None])+(sm+T*.7)*spot[...,None]; hs=hs*(1-spot*.8)
skin=np.clip(skin,0,1); np.save('lps/skin.npy',(skin*65535).astype(np.uint16)); np.save('lps/stub.npy',(stub*255).astype(np.uint8)); np.save('lps/skin_h.npy',hs.astype(np.float32)); np.save('lps/lips.npy',(lips*255).astype(np.uint8))
o=np.hstack([skin[900:3100,1200:2900],np.repeat(1-stub[900:3100,1200:2900,None],3,2)]); Image.fromarray((o[::2,::2]*255).astype(np.uint8)).save('shots/clean.png')
