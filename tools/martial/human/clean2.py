"""Evens the slow colours: dense beard patch at the chin, baked shade at the nose; lips given their full colour. -> lps/skin2.npy"""
import numpy as np,cv2
from PIL import Image
N=4096; sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
s=np.load('lps/skin.npy').astype(np.float32)/65535; st=np.load('lps/stub.npy').astype(np.float32)/255; lips=np.load('lps/lips.npy').astype(np.float32)/255
k=1024; q=cv2.resize(s,(k,k),interpolation=cv2.INTER_AREA); d=cv2.GaussianBlur(cv2.resize(st,(k,k),interpolation=cv2.INTER_AREA),(0,0),5); l=cv2.GaussianBlur(cv2.resize(lips,(k,k),interpolation=cv2.INTER_AREA),(0,0),4)
Lq=q.mean(2); Y,X=np.mgrid[0:k,0:k]*4
chin=np.exp(-((X-2060)/420.)**4-((Y-2330)/300.)**4)
w=(1-sst(.03,.16,d))*(1-np.clip(l*3,0,1))+1e-4; w*=1-.999*chin*sst(.60,.55,Lq)
def smooth(a,w,sg): dn=cv2.GaussianBlur(w,(0,0),sg); return np.stack([cv2.GaussianBlur(a[...,i]*w,(0,0),sg)/dn for i in range(3)],-1)
far=smooth(q,w.astype(np.float32),42); near=np.stack([cv2.GaussianBlur(q[...,i],(0,0),7) for i in range(3)],-1); r=np.clip(far/near,.75,1.7); m=np.clip(chin*1.0+.9*sst(.05,.15,d),0,1)*(1-np.clip(l*2.5,0,1)); m=cv2.GaussianBlur(m.astype(np.float32),(0,0),6)
# nose and brow: the light of the photo is still in the skin
def G(cx,cy,sx,sy): return np.exp(-((X-cx)/sx)**2-((Y-cy)/sy)**2)
no=np.clip(G(1935,1560,95,190)+G(2160,1560,95,190)+G(1925,1330,60,150)+G(2165,1330,60,150)+.8*G(1750,1040,260,80)+.8*G(2340,1040,260,80)+.6*G(2045,1080,120,80),0,1).astype(np.float32); m=np.maximum(m,no*.62*(1-np.clip(l*2,0,1)))
n3=np.stack([cv2.GaussianBlur(q[...,i],(0,0),2.2) for i in range(3)],-1); r3=np.clip(far/n3,.7,2.0); cm=cv2.GaussianBlur((np.clip(chin*1.3,0,1)*(1-np.clip(l*3,0,1))).astype(np.float32),(0,0),6)[...,None]; R=1+(r-1)*m[...,None]; R=R*(1-cm)+r3*cm; o=s*cv2.resize(R.astype(np.float32),(N,N),interpolation=cv2.INTER_LINEAR)
# a mottled life put back where it was evened: fine blotches of the cheek
rs=np.random.default_rng(5); bl=sum(cv2.resize(cv2.GaussianBlur(rs.standard_normal((z,z)).astype(np.float32),(0,0),1.2),(N,N),interpolation=cv2.INTER_CUBIC)*a for z,a in((128,.020),(300,.016),(700,.010))); mm=cv2.resize(m.astype(np.float32),(N,N))[...,None]; o=o*(1+mm*np.stack([bl*.6,bl*1.1,bl*1.2],-1))
# lips: the photo has them only at the rim. Muted rose, paler at the edge, darker toward the line where they meet
yy,xx=np.mgrid[0:N,0:N].astype(np.float32); Li=lips; t=np.abs(yy-1904)/np.where(yy<1904,62.,80.); base=np.array([.690,.400,.360],np.float32); inn=np.array([.540,.265,.245],np.float32); u=xx-2045; wr=np.sin(u*.115+2.2*np.sin(u*.031)+.004*(yy-1904)*np.sin(u*.02))*np.sin(u*.047+.6); wr=np.clip(wr,-1,1)
lc=inn+(base-inn)*sst(.0,.75,t)[...,None]; lc=lc*(1+.05*wr+.6*bl)[...,None]; sm=cv2.resize(cv2.GaussianBlur(cv2.resize(o,(1024,1024),interpolation=cv2.INTER_AREA),(0,0),3),(N,N)); a=(cv2.GaussianBlur(Li,(0,0),9)*.80)[...,None]; o=o*(1-a)+(lc+(o-sm)*.6)*a
# the red dots of the tear corners
for cx in(1853,2240): g=np.exp(-((xx-cx)/34)**2-((yy-1213)/30)**2)[...,None]; o=o*(1-g*.8)+np.array([.74,.44,.40],np.float32)*g*.8
o=np.clip(o,0,1); np.save('lps/skin2.npy',(o*65535).astype(np.uint16)); h=np.load('lps/skin_h.npy'); wl=cv2.GaussianBlur(Li,(0,0),7)*sst(.12,.45,t)*(1-sst(.85,1.15,t)); h=h+wl*(-1.5*np.clip(np.abs(wr)-.25,0,1)+.35*wr); np.save('lps/skin_h2.npy',h.astype(np.float32))
Image.fromarray((o[900:3100:2,1200:2900:2]*255).astype(np.uint8)).save('shots/clean2.png')
