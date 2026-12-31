"""Run from project root with Python, numpy, scipy, Pillow and a scratch directory argument."""
from pathlib import Path
import sys
import numpy as np
from math import sin,cos,pi,tau
from PIL import Image
from scipy.ndimage import zoom
from scipy.interpolate import CubicSpline
out=Path(sys.argv[1])
out.mkdir(exist_ok=True)
dest=Path('assets/equipment/Weapons/Hedge')
rng=np.random.default_rng(1219)
# Tangential ash grain with a slow meander and broken pores.
N=1024
def field(h,w):
    return zoom(rng.normal(size=(h,w)),(N/h,N/w),mode='grid-wrap',grid_mode=True)
y,x=np.mgrid[:N,:N]
grain=field(6,125)
phase=x*.29+field(5,12)*2+grain*.45
pores=np.maximum(0,field(65,640)-1)
height=grain*1.9+np.sin(phase)*2+field(29,510)*1.7-pores*6
fine=field(510,510)*3
def save(name,a):
    Image.fromarray(a.clip(0,255).astype('uint8')).save(dest/(name+'.png'))
save('grain',np.stack([148+height*3+fine,128+np.gradient(height,axis=1)*5,128-np.gradient(height,axis=0)*6,135+field(43,43)*16+fine*3],-1))
# All coordinates below in mm relative to the dominant palm. Alpha selects finish.
ash='956a45'; bark='452f26'; cut='cf9960'; hide='6a3925'; cord='baa07a'; bone='e0cba0'
iron='697078'; rim='999692'; black='37383b'; pane='82a4bf'
parts=[]
def norm(a):
    return a/np.maximum(1e-12,np.linalg.norm(a,axis=-1,keepdims=True))
def tube(path,r,c,n=12,finish=0,rough=0,tint=1):
    p=np.array(path,float)
    if c==iron and len(p)==14:
        k=np.arange(len(p))
        q=np.linspace(0,k[-1],80)
        p=CubicSpline(k,p)(q)
        r=np.interp(q,k,r)
    t=norm(np.gradient(p,axis=0))
    u=[]
    axis=np.eye(3)[np.argmin(abs(t[0]))]
    for tangent in t:
        axis=norm(axis-tangent*np.dot(tangent,axis))
        u.append(axis)
    u=np.array(u)
    a=np.linspace(0,tau,n+1)[None,:,None]
    ray=u[:,None]*np.cos(a)+np.cross(t,u)[:,None]*np.sin(a)
    length=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    radius=np.broadcast_to(r,(len(p),))[:,None,None]
    wav=np.sin(a*5+length[:,None,None]*.016)+.5*np.sin(9*a-length[:,None,None]*.046)
    v=p[:,None]+ray*radius*(1+wav*rough)
    notches=0.
    if c==bark and len(p)>100:
        # Incise the tally marks into the actual bark, exposing pale sapwood.
        h=p[:,None,None,1]+ray[:,:,0:1]*.29
        notches=sum(np.exp(-((h-k)/1.42)**2) for k in marks)*np.clip((ray[:,:,2:3]-.42)*6,0,1)
        v-=ray*notches*1.85
    normal=norm(np.cross(np.cross(t[:,None],ray),np.gradient(v,axis=0)))
    rgb=np.frombuffer(bytes.fromhex(c),dtype=np.uint8)/255.
    color=np.ones((*v.shape[:2],4))
    color[:,:,:3]=rgb*(1+wav*rough*1.9)*np.broadcast_to(tint,(len(p),))[:,None,None]
    color[:,:,:3]+=notches*np.array([.42,.29,.13])
    color[:,:,3]=finish
    uv=np.broadcast_arrays(a[:,:,0]/tau,length[:,None]/350)
    points=np.concatenate([v/1000,normal,color,np.stack(uv,-1)],-1)
    i=(np.arange(len(p)-1)[:,None]*(n+1)+np.arange(n)).ravel()
    faces=np.stack([i,i+n+1,i+1,i+1,i+n+1,i+n+2],-1)
    parts.append((points.reshape(-1,12),faces.ravel()))
def lathe(x,z,profile,c,n=16,f=.5):
    tube([(x,h,z) for h,r in profile],[r for h,r in profile],c,n,f)
def band(x,y,z,r,h,c=iron,f=.5,n=16):
    b=min(h*.2,r*.16)
    lathe(x,z,[(y-h/2,.05),(y-h/2,r-b),(y-h/2+b,r),(y+h/2-b,r),(y+h/2,r-b),(y+h/2,.05)],c,n,f)
def coil(x,y,z,r,h,turns,thick,c,f=.24):
    tube([(x+r*cos(a),y+h*a/(tau*turns),z+r*sin(a)) for a in np.linspace(0,tau*turns,int(turns*18)+1)],thick,c,7,f)
def ring(x,y,z,r,w,c,side=False):
    tube([(x+(0 if side else r*cos(a)),y+r*sin(a),z+(r*cos(a) if side else 0)) for a in np.linspace(0,tau,33)],w,c,9,.5)
def export(name):
    with (out/(name+'.bin')).open('wb') as file:
        offset=0
        indices=[]
        for pts,idx in parts:
            pts.astype('<f4').tofile(file)
            indices.append(idx+offset)
            offset+=len(pts)
        np.concatenate(indices).astype('<i4').tofile(file)
        np.array([offset],'<i4').tofile(file)
    parts.clear()
# Wickstaff. A forged crook overhangs the ferrule, with the lantern suspended on two links.
p=[]
for y in np.linspace(-465,1110,144):
    q=max(0,(y-560)/550)
    p.append((1.6*sin(y*.012)+q*q*19,y,1.2*sin(y*.02)))
tube(p,[17.6+1.7*sin(y*.006)+.5*sin(y*.039)+4*max(0,(y-900)/210) for x,y,z in p],ash,22,0,.035)
band(0,-462,0,19,35)
band(0,-446,0,20,4,rim)
for y,h in [(-289,145),(-24,164)]:
    band(0,y,0,20,h,hide,.24)
    coil(0,y-h/2+3,0,19.4,h-6,10,1.35,'9c6540')
    for s in [-1,1]:
        coil(0,y+s*(h/2-5)-5,0,20,10,3,1.95,cord)
for y in [905,923]:
    coil(3,y,0,17,13,4,2.1,cord)
band(18,1084,0,27,64,black)
for y in (1057,1110):
    band(18,y,0,28,5,iron)
tube([(20,1107,0),(18,1146,0),(6,1181,0),(-22,1226,0),(-59,1257,0),(-97,1262,0),(-128,1251,0),(-148,1229,0),(-149,1211,0),(-142,1200,0),(-130,1198,0),(-121,1208,0),(-124,1216,0),(-129,1217,0)], [17,15,13,12,10,9,8,7,6,6,5,5,4,.1],iron,12,.5)
X=-137
ring(X,1185,0,17,3.5,rim,True)
ring(X,1159,0,16,3.5,iron)
band(X,1140,0,13,13)
lathe(X,0,[(1097,1),(1098,60),(1104,61),(1132,24),(1136,22),(1136,1)],iron,8)
band(X,1100,0,63,6,rim,.5,8)
band(X,1037,0,49,119,pane,1,8)
for a in np.arange(8)*tau/8:
    x,z=X+50*cos(a),50*sin(a)
    tube([(x,973,z),(x,1101,z)],3.7,black,7,.5)
    for y in (983,1091):
        band(x,y,z,4.6,6,rim,.5,8)
    a+=pi/8
    tube([(X+39*cos(a),1116,39*sin(a)),(X+43*cos(a),1120,43*sin(a))],3.7,black,8,.5)
for y,r,h,c in [(1094,54,10,black),(982,54,10,black),(973,58,9,iron),(965,49,8,black),(956,21,12,iron)]:
    band(X,y,0,r,h,c,.5,8)
export('wickstaff')
# Blackthorn: clipped spurs, alternating bark cuts, a single bone toggle.
def stem(y):
    k=max(0,(y-82)/420)
    return np.array([k*(28*sin(y*.024)+11),y,9*k*sin(y*.033)])
marks=[196,206,216,234,366,376,386]
ys=np.unique(np.r_[np.linspace(-95,491,120),np.arange(186,244,1.),np.arange(356,397,1.)])
def girth(y):
    return 15+1.3*sin(y*.05)+sum(5*np.exp(-((y-k)/16)**2) for k in [171,263,335,423,480])
tube([stem(y) for y in ys],[girth(y) for y in ys],bark,22,0,.073)
for y,s in [(171,-1),(263,1),(335,-1),(423,1),(480,-1)]:
    p=stem(y)
    d=np.array([s,.84,.18])
    tube([p+d*k for k in [0,14,22,30,32]],[17,14,10,9,8],bark,14,0,.063)
    tube([p+d*k for k in [31,32,33]],[8,7,.02],cut,14)
x,y,z=stem(491)
tube([stem(490),stem(492),stem(493),stem(494)],[17,17,15,.01],cut,22)
band(0,-4,0,17.6,154,hide,.24)
coil(0,-78,0,17,148,11,1.7,'915438')
for y in [-80,73]:
    band(0,y,0,19,12,black)
    band(0,y,0,19.6,3,rim)
band(0,-91,0,18,15,bark,0)
coil(0,95,0,17,26,7,2.25,'b49162')
tube([(-14,111,6),(-28,115,8),(-36,107,12),(-43,81,13),(-48,57,16),(-40,53,16),(-33,78,12),(-25,100,11),(-12,103,9)],2.35,cord,8,.24)
tube([(-44,61,15),(-44,57,15),(-45,45,15),(-51,23,16),(-54,10,16),(-52,3,17),(-49,1,17)],[.1,8,9,7,4,2,.1],bone,16,.24,.035)
coil(-44,49,15,8,7,3,1.55,hide)
export('blackthorn_rod')
