"""Paints the head's pictures from the scan skin: albedo (+ scalp in alpha), normal, AO/roughness/thinness, marks. -> tex/martial_head_*.png"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np,cv2,pickle; from PIL import Image
from concurrent.futures import ThreadPoolExecutor
from reg import N0_,NE; from scan import F0; from quick import vn
from headshape import sst,yline
H='../human_dec29/'; os.makedirs(H+'tex',exist_ok=True); W,HH=3072,2304
A=np.load(H+'atlas_4096.npz'); tid,bc,Tq,Uq,hu=[A[k] for k in('tid','bc','T','U','hu')]; Z=np.load(H+'maps_4096.npz'); P=pickle.load(open(H+'head2.pkl','rb')); X=P['X']
small=lambda a:cv2.resize(a,(W,HH),interpolation=cv2.INTER_AREA)
cv2.setNumThreads(8)
# ---- where each texel lies, on this face (p) and on the plain head (o); millimetres per texel across and up
def field(V,k=2):
    t=tid[::k,::k]; b=bc[::k,::k]; m=t>=0; tt=Tq[np.maximum(t,0)]; q=V[tt[...,0]]*(1-b[...,0]-b[...,1])[...,None]+V[tt[...,1]]*b[...,0][...,None]+V[tt[...,2]]*b[...,1][...,None]; return q.astype(np.float32),m
from scipy.ndimage import distance_transform_edt as edt
with ThreadPoolExecutor(3) as ex:
    a1=ex.submit(field,X); a2=ex.submit(field,F0[:NE]); a3=ex.submit(field,vn(X,Tq)); (p,M2),(o,_),(nrm_,_)=a1.result(),a2.result(),a3.result()
ii=edt(~M2,return_distances=False,return_indices=True); p,o,nrm_=[q[ii[0],ii[1]] for q in(p,o,nrm_)]
P3=X[Tq]; uvp=hu[Uq]*[4096,3072]; e1,e2=uvp[:,1]-uvp[:,0],uvp[:,2]-uvp[:,0]; d1,d2=P3[:,1]-P3[:,0],P3[:,2]-P3[:,0]; de=e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]; de=np.where(np.abs(de)<1e-9,1e-9,de); du=np.linalg.norm((d1*e2[:,1:]-d2*e1[:,1:])/de[:,None],axis=1)*1000; dv=np.linalg.norm((d2*e1[:,:1]-d1*e2[:,:1])/de[:,None],axis=1)*1000
def per(x): q=np.clip(x[np.maximum(tid[::4,::4],0)],.02,.4).astype(np.float32); m=(tid[::4,::4]>=0); i=edt(~m,return_distances=False,return_indices=True); q=cv2.GaussianBlur(q[i[0],i[1]],(0,0),9); return cv2.resize(q,(W,HH))*4096/W
mu,mv=per(du),per(dv); print('mm per texel',np.median(mu),np.median(mv))
full=lambda a:cv2.resize(a.astype(np.float32),(W,HH),interpolation=cv2.INTER_LINEAR)
p,o,nrm_=full(p),full(o),full(nrm_); ax=np.abs(p[...,0]); y=p[...,1]; z=p[...,2]
def G(c,s,q=p,sym=True): a=np.abs(q[...,0]) if sym else q[...,0]; return np.exp(-((a-c[0])/s[0])**2-((q[...,1]-c[1])/s[1])**2-((q[...,2]-c[2])/s[2])**2)
col=small(Z['col'].astype(np.float32)); h=small(Z['h']); hh=small(Z['hhair']); stub=small(Z['stub'].astype(np.float32)); lips=np.clip(small(Z['lips'].astype(np.float32)),0,1)
g=lambda a,s:cv2.GaussianBlur(a,(0,0),s)
# ---- spots of the scan man that do not belong: a ring and a line on the chin, a dark streak on the neck, moles on the nape
def heal(cx,cy,rx,ry,sx,sy,f=.0):
    """take the grain of a clean place (sx,sy) and the colour of the surroundings"""
    global col,h
    x0,x1,y0,y1=[int(v) for v in((cx-rx*1.6)*W,(cx+rx*1.6)*W,(cy-ry*1.6)*HH,(cy+ry*1.6)*HH)]; x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,W),min(y1,HH); yy,xx=np.mgrid[y0:y1,x0:x1]; r=np.hypot((xx-cx*W)/(rx*W),(yy-cy*HH)/(ry*HH)); w=sst(1.25,.85,r).astype(np.float32)[...,None]
    c=col[y0:y1,x0:x1]; X0=int(sx*W)-(x1-x0)//2; Y0=int(sy*HH)-(y1-y0)//2; s_=col[Y0:Y0+y1-y0,X0:X0+x1-x0]; k=np.clip((r>1.2).astype(np.float32),0,1); sg=max(rx*W,ry*HH)*.35; lo=g(c*k[...,None],sg)/(g(k,sg)[...,None]+1e-3); lo=np.where(g(k,sg)[...,None]>.02,lo,c[k>0].mean(0)); hi=s_-g(s_,14); hi*=.9; col[y0:y1,x0:x1]=c*(1-w)+(lo+hi)*w; hs=h[Y0:Y0+y1-y0,X0:X0+x1-x0]; w=w[...,0]; h[y0:y1,x0:x1]=h[y0:y1,x0:x1]*(1-w)+hs*w
heal(.362,.733,.050,.034,.52,.70); heal(.300,.730,.040,.022,.52,.76); heal(.420,.735,.040,.022,.55,.76); heal(.125,.862,.080,.050,.50,.80); heal(.215,.895,.040,.025,.52,.80); heal(.848,.913,.012,.014,.87,.86); heal(.865,.925,.05,.03,.88,.84); heal(.690,.795,.02,.02,.60,.76)
heal(.848,.562,.012,.012,.87,.60)
# ---- colour: evened toward one average, redder where blood shows, lids and lips
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); srgb=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-6)**(1/2.4)-.055)
c=lin(np.clip(col,0,1)).astype(np.float32); LUM=np.array([.30,.59,.11],np.float32); AVG=np.array([.585,.318,.226],np.float32)
face=(z>.02)&(y>1.57)&(y<1.75)&(lips<.05); mean=c[face].mean(0); print('scan mean linear',mean,srgb(mean)); 
lo=np.stack([cv2.resize(g(cv2.resize(c[...,i],(W//8,HH//8),interpolation=cv2.INTER_AREA),18),(W,HH)) for i in range(3)],-1); keep=(1-g(np.clip(lips*3,0,1),12))[...,None]; tgt=lo+(mean-lo)*.45*keep; c=c*(tgt/np.maximum(lo,1e-3)); c*=AVG/mean
def tone(w,mul): 
    global c
    c=c*(1+(np.array(mul,np.float32)-1)*w[...,None])
eye=G((.0325,1.690,.084),(.019,.0125,.02)); under=G((.031,1.6765,.088),(.014,.006,.02))
tone(under,(.90,.83,.88)); tone(np.clip(eye,0,1)*.8,(.93,.84,.84)); tone(G((.047,1.660,.075),(.020,.017,.05)),(1.03,.90,.89)); tone(G((0,1.657,.118),(.013,.013,.03)),(1.03,.88,.86)); tone(G((.0145,1.648,.105),(.006,.007,.02)),(1.0,.84,.82))
er_,_=field(np.repeat(P['ear'][:,None],3,1)); er_=er_[ii[0],ii[1]]; earz=sst(.1,.7,full(er_)[...,0]); tone(earz,(1.03,.88,.86)); tone(G((0,1.735,.08),(.06,.025,.05)),(1.0,1.02,.99)); tone(sst(1.585,1.555,y)*sst(-.02,.03,z)*.7,(1.02,.95,.93)); tone(sst(-.02,-.05,z)*sst(1.60,1.57,y)*.8,(1.0,.90,.86))
ll=(c@LUM)[...,None]; lipc=np.array([1.72,.68,.60],np.float32)*.86; c=c*(1-lips[...,None]*.66)+(ll*lipc*1.10)*(lips[...,None]*.66)
from scipy.spatial import cKDTree
E2=pickle.load(open(H+'eyes2.pkl','rb')); lidk=cKDTree(P['X'][np.unique(E2['lashes']['follow'][0])]); near_=(np.abs(np.abs(o[...,0])-.032)<.026)&(np.abs(o[...,1]-1.690)<.02)&(o[...,2]>.04); rim=np.zeros((HH,W),np.float32); rim[near_]=np.exp(-(lidk.query(o[near_],workers=8)[0]/.0019)**2); rim=g(rim,1.5); tone(rim,(.70,.50,.47))
rng=np.random.default_rng(5)
def nz(s,seed): r=np.random.default_rng(seed); k=max(int(W/s),2); a=r.standard_normal((max(int(HH/s),2),k)).astype(np.float32); return cv2.resize(a,(W,HH),interpolation=cv2.INTER_CUBIC)
blot=nz(90,1)*.5+nz(38,2)*.35+nz(15,3)*.25; tone(np.clip(blot*.35,-.6,.6),(1.02,.93,.93)); mel=np.clip(nz(13,4)*nz(45,5)-1.1,0,1)*(1-lips); mel=g(mel,2.5); tone(mel*.18,(.80,.68,.60))
# ---- relief -> normal
hs=h*1.0
def normal(h_,amp=1.):
    hx=cv2.Sobel(h_,cv2.CV_32F,1,0,ksize=3)/8/mu*amp; hy=cv2.Sobel(h_,cv2.CV_32F,0,1,ksize=3)/8/mv*amp; n=np.stack([-hx,hy,np.ones_like(hx)],-1); return n/np.linalg.norm(n,axis=2,keepdims=True)
# expression lines a man of thirty has: forehead, crow's feet, between the brows; soft
oy,oz,oax=o[...,1],o[...,2],np.abs(o[...,0])
def fold(y0,a,w=.0011): return np.exp(-((oy-y0-.0022*np.cos(oax*95)-.0004*nz(120,int(y0*1e4)%97))/w)**2)*sst(.050,.026,oax)*(oz>.05)*a
fh=fold(1.7285,.6)+fold(1.7385,.8)+fold(1.7485,.55); t_=np.clip((1.650-oy)/.034,0,1); nl=np.exp(-((oax-.0205-.0125*t_)/.0013)**2)*sst(1.612,1.620,oy)*sst(1.655,1.648,oy)*(oz>.07); cf=sum(np.exp(-((oy-1.6905-(i-1)*(.003+.22*np.clip(oax-.05,0,1)))/.0007)**2) for i in range(3))*sst(.048,.0505,oax)*sst(.064,.056,oax)*(oz>.045); gl=np.exp(-((oax-.0065-.10*np.clip(oy-1.705,0,1))/.0009)**2)*sst(1.700,1.705,oy)*sst(1.722,1.714,oy)*(oz>.08); wr=np.clip(fh+nl+cf+gl,0,1)
hs=hs-.040*fh-.030*cf-.022*gl
n=normal(hs,.95); n8=((n*.5+.5)*255+.5).clip(0,255).astype(np.uint8)
# ---- ao, roughness, how much light shines through
ao=np.load(H+'ao.npy'); ao=cv2.resize(ao,(W,HH),interpolation=cv2.INTER_CUBIC); ao=np.clip(ao,0,1); cav=np.clip(1-np.clip(-(h-g(h,5))/.05,0,1)*.45,0,1)
rough=np.full((HH,W),.545,np.float32); rough-=.075*G((0,1.735,.085),(.040,.022,.05)); rough-=.115*G((0,1.665,.112),(.013,.022,.03)); rough-=.05*G((.045,1.672,.075),(.018,.012,.04)); rough-=.06*G((0,1.588,.10),(.02,.012,.04)); rough+=.05*G((.055,1.625,.04),(.02,.03,.05)); rough-=.05*eye; rough-=.06*earz; rough=rough*(1-lips)+.40*lips
rough+=np.clip(-(h-g(h,4))/.05,0,1)*.13+(nz(5,9)*.012+nz(40,8)*.018); rough+=.16*G((.024,1.668,.088),(.008,.016,.03))+.10*sst(1.60,1.56,oy)+.06*sst(-.01,-.05,oz); rough=np.clip(rough,.25,.9)
thin=np.clip(earz*1.0+.55*G((.016,1.648,.10),(.006,.007,.016))+.35*lips+.25*eye,0,1)
# ---- marks (same meaning as before): cheeks red, nose red, beard shadow, wrinkles | eye scar, cheek scar, freckles, soot
rud=np.clip(G((.045,1.662,.08),(.028,.022,.05),o)+.8*G((0,1.655,.118),(.02,.014,.03),o)+.6*G((0,1.59,.1),(.03,.014,.04),o)+.35*G((0,1.735,.09),(.05,.02,.05),o),0,1); nr=np.clip(G((0,1.655,.118),(.018,.016,.03),o)*1.3,0,1)
bz=np.load('beardzone.npy'); from scipy.spatial import cKDTree; o4=o[::8,::8]; dz=cKDTree(bz).query(o4.reshape(-1,3),workers=8)[0].reshape(o4.shape[:2]).astype(np.float32); dz=cv2.resize(dz,(W,HH))
th=np.degrees(np.arctan2(oax,oz)); up=np.interp(th,[0,25,50,75,95],[1.6395,1.632,1.640,1.668,1.700]); lipz=np.clip(g(np.clip(lips*2.2,0,1),3)*1.6,0,1); zone=np.maximum(np.clip(1.15-dz/.015,0,1),np.clip((up+.004-oy)/.014,0,1)*np.clip((oy-1.545)/.02,0,1)*sst(-.012,.008,oz)*(oz>-.01))*(1-lipz)*sst(1.676,1.644,oy); zone=sst(0,1,zone)
hair=np.clip((hh-g(hh,6))/.10,0,1); den=np.clip(stub*.55+hair*.9,0,1); den=np.clip(den/np.percentile(den[zone>.8],96),0,1)
# single short hairs everywhere in the zone: strokes along the growth
def strokes(N,seed,zone_,dirf,Lmm=(.7,1.6),wpx=1):
    r=np.random.default_rng(seed); im=np.zeros((HH*2,W*2),np.uint8); w_=(zone_[::4,::4]/(mu[::4,::4]*mv[::4,::4])**-1).ravel(); w_=np.maximum(w_*((tid[::1,::1][:0].size==0)),0); w_/=w_.sum(); i=r.choice(len(w_),N,p=w_); yy,xx=np.unravel_index(i,zone_[::4,::4].shape); yy=yy*4+r.uniform(0,4,N); xx=xx*4+r.uniform(0,4,N); yi,xi=yy.astype(int),xx.astype(int); d=dirf(yi,xi)+r.normal(0,.28,(N,2)); d/=np.linalg.norm(d,axis=1,keepdims=True); L=r.uniform(*Lmm,N); x2=xx+d[:,0]*L/mu[yi,xi]; y2=yy+d[:,1]*L/mv[yi,xi]; v=(r.uniform(.45,1,N)*255).astype(int)
    for a,b,c_,e,k in zip(xx,yy,x2,y2,v): cv2.line(im,(int(a*2*8),int(b*2*8)),(int(c_*2*8),int(e*2*8)),int(k),wpx,cv2.LINE_AA,3)
    return cv2.resize(im,(W,HH),interpolation=cv2.INTER_AREA).astype(np.float32)/255
down=lambda yi,xi:np.c_[np.clip((xi/W-.37)*1.2,-.5,.5),np.ones(len(xi))]
st=np.clip(strokes(26000,7,zone,down)*1.25,0,1); beard=np.clip(zone*(.33+.20*nz(30,12)*.3)+zone*st*.85+zone*den*.25,0,1)
wrm=np.clip(wr,0,1)
def seg(a,b,w):
    a,b=np.array(a),np.array(b); q=np.stack([o[...,0]-a[0],oy-a[1]],-1); ab=b-a; t=np.clip(q@ab/(ab@ab),0,1); d=np.linalg.norm(q-t[...,None]*ab,axis=2)+.0004*nz(40,3)*.5; return np.exp(-(d/w)**2)*(oz>.03)
s1=np.clip(seg((-.0370,1.7340),(-.0325,1.7045),.0016)+seg((-.0300,1.6765),(-.0255,1.6460),.0016),0,1); s2=np.clip(seg((.0225,1.6330),(.0420,1.6590),.0015)+seg((.0245,1.6440),(.0330,1.6350),.0007)+seg((.0315,1.6530),(.0400,1.6440),.0007),0,1)
fr=np.zeros((HH,W),np.float32); r=np.random.default_rng(3); nf=420; w_=(G((.030,1.668,.095),(.030,.016,.05),o)+.5*G((0,1.665,.115),(.014,.018,.03),o)+.15*G((0,1.735,.09),(.05,.02,.05),o))[::4,::4]; w_=w_/w_.sum(); i=r.choice(w_.size,nf,p=w_.ravel()); yy,xx=np.unravel_index(i,w_.shape); 
for a,b,k,s_ in zip(xx*4,yy*4,r.uniform(.25,1,nf),r.uniform(2.5,6.5,nf)): cv2.ellipse(fr,(int(a),int(b)),(int(s_),int(s_*r.uniform(.7,1.2))),float(r.uniform(0,180)),0,360,float(k),-1,cv2.LINE_AA)
fr=g(fr,1.6); so=np.clip(sst(.2,1.3,nz(110,21)+.6*nz(45,22)+.35*nz(12,23)),0,1)
# ---- the scalp: hair colour shows through between the locks. hair line: temples back, a little uneven
hl=1.7485+.0035*np.cos(np.clip(ax/.03,0,3.1))-.0*ax; front=sst(-.004,.007,(y-hl)+.0025*nz(26,31)*.5)*(z>.02); angle=np.degrees(np.arctan2(ax,z)); tl=np.interp(angle,[0,20,34,46,58,70,84,97,110,125,150,180],[1.7510,1.7525,1.7550,1.7450,1.7240,1.6920,1.6640,1.6700,1.6480,1.6200,1.6030,1.6000]); scalp=sst(-.0045,.0065,(y-tl)+.0016*nz(22,31)+.0009*nz(9,32)); scalp=scalp*(1-sst(.0,.35,earz)); np.save(H+'scalp.npy',cv2.resize(scalp.astype(np.float32),(1536,1152)))
sst_=np.clip(strokes(42000,8,scalp,lambda yi,xi:np.c_[np.clip((xi/W-.37)*2,-1,1)*.6,-np.ones(len(xi))*np.sign(z[yi,xi]+.01)],(1.2,2.6))*1.2,0,1); scalpa=np.clip(scalp*.62+scalp*sst_*.38+.55*sst(-.012,.0,(y-tl))*(1-scalp)*sst_,0,1)
P8=lambda a:(np.clip(a,0,1)*255+.5).astype(np.uint8); fin=lambda a,s:cv2.resize(a.astype(np.float32),s,interpolation=cv2.INTER_AREA)
alb=np.dstack([P8(srgb(np.clip(c,0,1))),P8(scalpa)]); S2=(1536,1152)
print('mean of the face now',c[face].mean(0),srgb(c[face].mean(0)))
jobs=[(alb,'martial_head_albedo'),(n8,'martial_head_normal'),(np.dstack([P8(fin(ao,S2)),P8(fin(rough,S2)),P8(fin(thin,S2))]),'martial_head_orm'),(np.dstack([P8(fin(q,S2)) for q in(rud,nr,beard,wrm)]),'martial_face_marks_a'),(np.dstack([P8(fin(q,S2)) for q in(s1,s2,fr,so)]),'martial_face_marks_b')]
with ThreadPoolExecutor(5) as ex: list(ex.map(lambda j:Image.fromarray(j[0]).save(H+'tex/'+j[1]+'.png',compress_level=4),jobs))
v=np.hstack([cv2.resize(alb[...,:3],(1024,768),interpolation=cv2.INTER_AREA),cv2.resize(n8,(1024,768),interpolation=cv2.INTER_AREA)]); v2=np.hstack([cv2.resize(np.dstack([P8(beard),P8(scalpa),P8(wrm)]),(1024,768),interpolation=cv2.INTER_AREA),cv2.resize(np.dstack([P8(ao),P8(rough),P8(thin)]),(1024,768),interpolation=cv2.INTER_AREA)]); Image.fromarray(np.vstack([v,v2])).save(H+'shots/skin.png')
