"""Rebuild the pilgrim's broad-brimmed hat. Run with numpy and scipy.
All dimensions mm. The HD head peaks at 1802, ear at 1708, brow peak at 1708.
Rest axes X left, Y up, Z forward. Bone 6 = Head in UAL1_Standard."""
from pathlib import Path
import numpy as np
from numpy import sin, cos, pi, exp, array, cross
from scipy.interpolate import CubicSpline

root = Path(__file__).resolve().parent
parts = []
tau = 2*pi
felt, leather, lining, linen, blue = 0,1,4,5,7
def xyz(*a):
    return np.stack(np.broadcast_arrays(*a), -1)
def unit(v):
    return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
def smooth(v):
    x = np.clip(v,0,1)
    return x*x*(3-2*x)
def dent(a,mid,k):
    return exp((cos(a-mid)-1)/k**2)

# Gridded tailor's pattern. Duplicated end knots for UV seam, shared shading.
def grid(P,m,u,v,light=1,flip=False,cyclic=True,ring=False,tint=(1,1,1)):
    h,w,_=P.shape
    du=np.gradient(P,axis=1)
    dv=np.gradient(P,axis=0)
    if cyclic:
        du[:,0]=du[:,-1]=(P[:,1]-P[:,-2])/2
    if ring:
        dv[0]=dv[-1]=(P[1]-P[-2])/2
    N=unit(cross(du,dv))
    k=np.arange(w*h).reshape(h,w)[:-1,:-1].reshape(-1,1)
    T=(k+array([[0,1,w+1,0,w+1,w]])).reshape(-1,3)
    if flip:
        T=T[:,::-1]
        N=-N
    U=xyz(u,v,P[...,0])[...,:2]
    C=np.clip(np.broadcast_to(light,(h,w))[...,None]*array(tint),0.04,1)
    parts.append((P.reshape(-1,3),N.reshape(-1,3),T,U.reshape(-1,2),m,C.reshape(-1,3)))

def line(P,r,m,up,shade=1,sides=5,loop=True):
    d=np.gradient(P,axis=0)
    if loop: d[0]=d[-1]=P[1]-P[-2]
    X=unit(d)
    Y=unit(cross(up,X))
    Z=unit(cross(X,Y))
    a=np.linspace(0,tau,sides+1)[:,None,None]
    Q=P+r*(Y*cos(a)+Z*sin(a))
    length=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]
    grid(Q,m,length[None,:],a[...,0]*r,shade,flip=True,cyclic=loop,ring=True)

# Radial pattern at the sweatband, offset from the ears at the sides.
def seat(a):
    return 1716-33*smooth((-cos(a)-.06)/.94)+1.1*cos(a)+1.4*sin(a+.4)+.9*sin(3*a+.35)-2.5*dent(a,.1,.61)
def radial(a,r=1):
    return xyz(sin(a)*r,0,cos(a)*r)
up=array([0.,1.,0.])
A=np.linspace(0,tau,65)[None,:]

# Broad old felt brim, pulled up on the left side and rolled down behind.
# Sewn inside and out with a tightly bound edge.
def brim(a,s):
    f=dent(a,-.48,.65)
    r=132+11*cos(a-1.5)+7*sin(3*a+.37)+3*cos(6*a+1.9)
    d=2*sin(3*a+s)+1.9*sin(a*5+.3)
    y=seat(a)-5*s-28*s**1.55 + (10+14*f)*s**4
    y+=s**1.45*(7*sin(3*a+1)+10*sin(2*a+.2)+12*cos(a+.7)+10*cos(3*a-.3))
    y+=s**3*(38*dent(a,-1.27,.38)-12*dent(a,2.56,.43)+4*sin(5*a-1))
    y+=s*(d+3*sin(6*a-1+s*1.2)+1.7*cos(9*a+.5*s))
    # The crown seats on the brow. A lifted fore-edge keeps the eyes clear as the head tips.
    y+=s*(16*dent(a,-.33,.61)+12*dent(a,-.42,.28)+10*dent(a,.65,.47)+16*dent(a,1.22,.36))
    # The nape sits below the brow, even with the idle pose tipping the head forward.
    y-=s*(54*smooth((.12-cos(a))/1.12)+12*dent(a,-2.42,.48))
    return xyz((76+r*s+d)*sin(a),y,3+(98+(r-16*smooth(-cos(a)))*s+d)*cos(a))
s=np.r_[0,.051,.095,.134,.172,np.linspace(.24,.90,9),.955,.985,1][:,None]
for sign,mat in [(1,felt),(-1,lining)]:
    P=brim(A,s)
    P[...,1]+=sign*(3.6-1.4*s)
    grid(P,mat,P[...,0],P[...,2],(.63+.36*smooth((s-.05)*3))*(1-.15*s**6),flip=sign==1)
line(brim(A,1)[0],3.33,leather,up,.96,6)
for side in (-1,1):
    ss=np.array([.918,.925,.948,.955])[:,None]
    Q=brim(A,ss)+side*xyz(0,np.array([2.1,2.96,2.96,2.1])[:,None],0)
    grid(Q,leather,A*218,ss*132,.89,flip=side==1)
    line((brim(A,.924)+side*up*2.7)[0],.76,linen,up,.67,4)

# Collapsed conical crown. The seam follows a bent centreline, so the tip
# can crease and fold down without stretching across a vertical axis.
key=np.array([
# arc,  x,   y,    z,  side, front
 [  0,  0,1718,    3,  84, 110],
 [  9,  0,1727,    3,  85, 111],
 [ 42, -1,1760,    2,  84, 108],
 [ 73, -3,1791,   -1,  83, 102],
 [ 94, -6,1812,   -3,  82,  94],
 [118, -9,1836,   -4,  74,  84],
 [149,-12,1867,   -7,  63,  70],
 [183, -9,1901,  -12,  57,  57],
 [216,  1,1933,  -15,  42,  48],
 [251, 18,1964,  -18,  35,  39],
 [283, 42,1985,  -19,  29,  31],
 [315, 72,1996,  -14,  23,  25],
 [346,102,1992,  -11,  16,  17],
 [376,126,1974,  -13,  10,  12],
 [404,146,1955,  -19,   4,   5],
 [411,152,1952,  -20,  .65, .75]])
rail=CubicSpline(key[:,0],key[:,1:],axis=0)
def crown(a,l):
    coord=rail(l)
    ang=np.arctan2(rail(l,1)[...,0],rail(l,1)[...,1])*smooth((l-59)/240)
    ca,sa=cos(ang),sin(ang)
    g=lambda mid,w:exp(-((l-mid)/w)**2)
    r1=104+22*sin(a-.6)+7*cos(2*a+.5)
    r2=155+18*cos(a+.38)-11*sin(2*a+1)
    r3=209-17*sin(a+1.25)+8*sin(2*a-.6)
    r4=273+19*cos(a+.48)
    # A raised fold lip on one side of each indentation
    ind=(g(r1,8)*(.62+.35*cos(a-.15))+g(r2,9)*(.71+.26*sin(a))+
         g(r3,12)*(.66+.34*cos(a+1.2))+.62*g(r4,8))
    lips=g(r1-14,12)*6+g(r2+14,13)*4+g(r3-15,13)*5+g(r4+11,10)*3
    pinch=4.9*dent(a,.32+.003*l,.17)*g(120,85)+6.4*dent(a,-1.15+.002*l,.14)*g(152,110)+5.8*dent(a,2.1+.002*l,.16)*g(220,99)
    d=(.9*sin(4*a+.02*l)+.3*sin(8*a-.014*l)+.5*cos(5*a+.021*l))
    d+=(lips-10.1*ind-1.2*pinch+2.9*sin(3*a-.026*l)+1.58*cos(6*a-.023*l))*smooth((l-40)/52)
    # Local crush marks and hand-pressed furrows.
    d-=g(180,89)*(4.1*dent(a,1.41-.007*l,.13)+3.6*dent(a,4.29+.002*l,.11))
    d+=g(117,70)*1.9*sin(10*a+.03*l)*smooth((l-56)/45)
    d*=smooth((411-l)/131)
    x=(coord[...,3]+d)*sin(a)
    z=(coord[...,4]+d)*cos(a)
    h=(seat(a)-1720)*(1-smooth(l/113))-7*smooth(l/113)+(1.7*sin(a*3+l*.017)+1.1*cos(5*a+l*.025))*smooth((411-l)/130)
    P=coord[...,:3]+xyz(ca*x,h-sa*x,z)
    c=.97-.28*ind-.02*pinch-.25*g(53+4*sin(a+.3),8)-.23*g(0,13)
    return P,c
L=np.r_[0,7,19,35,47,54,np.arange(60,301,6.25),np.linspace(309,411,12)][:,None]
# Unroll as a sector so the grain retains its scale up to the tip.
# The cut lies beneath the piped seam at the back.
P,C=crown(A+pi-.49,L)
radius=414-L
azimuth=(A-pi)*.25
grid(P,felt,radius*sin(azimuth),-radius*cos(azimuth),C)

# Stitched back seam along the crown.
for t in [pi-.52,pi-.46]:
    Q=crown(t,L[1:])[0][:,0]
    line(Q,.97,blue,radial(t),.90,4,False)
# A rolled sweatband covers the inner edge. Leather lies atop velvet facing.
line(brim(A,0)[0],4.82,leather,up,.77,5)
def belt(a,t,d=0):
    l=7+t*45+3.7*sin(a+.5)+1.6*cos(2*a+1.2)+1.05*sin(4*a+1.8)
    return crown(a,l)[0]+radial(a,3.2+d+.6*sin(a*9+t*2))
tt=array([0,.016,.039,.11,.24,.45,.68,.92,.965,.984,1])[:,None]
d=array([-4,0,.6,.1,.1,.17,.12,.14,.65,0,-4])[:,None]
grid(belt(A,tt,d),leather,A*108,tt*45,.87+.1*cos(6*tt))
for t in [.047,.956]:
    line(belt(A,t,.3)[0],1.29,leather,up,.99,4)
# Short lengths of waxed linen, slightly skewed saddle stitches.
def stitch(P,Q,N,r,m=linen,c=.72):
    V=unit(Q-P)
    W=unit(cross(N,V))
    B=np.stack([P-r*W,P+r*W,(P+Q)*.5+r*W+N*r,(P+Q)*.5-r*W+N*r,Q-r*W,Q+r*W])

    T=array([[0,1,2],[0,2,3],[3,2,5],[3,5,4]])
    if np.dot(cross(B[1]-B[0],B[2]-B[0]),N)<0:T=T[:,::-1]
    uv=r*array([[0,0],[0,1],[3,1],[3,0],[6,0],[6,1]])
    parts.append((B,np.tile(N,(6,1)),T,uv,m,np.full((6,3),c)))
for t in (.147,.862):
    for a in np.arange(84)*tau/84:
        stitch(belt(a,t,.16),belt(a+.042,t+.013,.16),radial(a+.02),.56)

tiers=[0]*len(parts)
last=[4]*len(parts)

def export():
    off=0
    chunks=[]
    for stage,limit,(p,n,t,uv,m,c) in zip(tiers,last,parts):
        size=len(p)
        chunks.append((p/1000,n,t+off,uv/1000,np.full(size,m),c,np.full(size,stage),np.full(size,limit)))
        off+=size
    v,n,t,uv,mat,c,tier,max_tier=[np.concatenate(arr) for arr in zip(*chunks)]
    assert np.linalg.norm(n,axis=1).min()>.99
    assert np.all(np.isfinite(v))
    assert np.all(np.isfinite(uv))
    b=np.tile([6,0,0,0],(len(v),1))
    w=np.tile([1.,0,0,0],(len(v),1))
    np.savez(root/'hat.npz',v=v,n=n,t=t,uv=uv,b=b,w=w,mat=mat,c=c,tier=tier,max_tier=max_tier)
    print(len(v),'vertices,',len(t),'triangles:',np.bincount(tier[t[:,0]]))
if __name__=='__main__':
    export()
