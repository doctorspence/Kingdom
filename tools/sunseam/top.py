"""Plain robe. All dimensions in metres, sculpted on the HD torso and sleeves in bind.
Build with the Martial source path as first argument and output npz as second.
"""
from pathlib import Path
import sys
import numpy as np
from scipy.interpolate import PchipInterpolator
from numpy import cos,sin,pi
root = Path(sys.argv[1] if len(sys.argv)>1 else 'F:/Kingdom-Martial-source')
bm = np.load(root/'work/BM.npy')
anatomy = np.load(root/'plate_dec28/mail_fuller_dec29/body.npz')
assert anatomy['names'][8]=='upperarm_l' and anatomy['names'][32]=='upperarm_r'
assert anatomy['names'][4]=='spine_03'
pieces=[]
tier,max_tier=0,4
count=0
def vec(*arr):return np.stack(np.broadcast_arrays(*arr),-1)
def col(a):return np.asarray(a)[...,None]
def norm(a):return np.linalg.norm(a,axis=-1)
def unit(a):return a/np.maximum(col(norm(a)),1.e-14)
def sq(z):return np.exp(-z*z)
def step(a,b,x):
    q=np.clip((x-a)/(b-a),0.,1.)
    return q*q*(3-2*q)
def mesh(u,v):return np.meshgrid(u,v)
def lin(n,a=0,b=1):return np.linspace(a,b,n+1)
def power(x,k):return np.sign(x)*abs(x)**k
def weight_matrix(items,shape):
    weights=np.zeros((*shape,len(bm)))
    for i,w in items.items():
        weights[...,i]=w
    b=np.argsort(-weights,axis=-1)[...,:4]
    w=np.take_along_axis(weights,b,axis=-1)
    return b,w/w.sum(-1,keepdims=True)

def body(p):
    """Analytic field on the sternum. Fit the garment to the spine and hips."""
    x,y,z=p.transpose(2,0,1)
    w=step(1.048,1.175,y)
    v=step(1.157,1.351,y)
    return {1:.65*(1-w),2:.35*(1-w)+w*(1-v)*step(1.225,1.069,y),3:(1-v)*w*step(1.069,1.225,y),4:v}

belt={1:.65,2:.35}
def grid(p,m,W,shade=1.,direction=1,closed=True):
    """U is the course, V the length of a seam. Duplicate the seam for tangent space."""
    global count
    rows,cols=p.shape[:2]
    assert p.shape==(rows,cols,3)
    distance=lambda axis: np.r_[0,np.cumsum(norm(np.diff(p,axis=axis)).mean(1-axis))]
    s,t=distance(1),distance(0)
    uv=vec(*mesh(s,t))
    du=np.gradient(p,axis=1)
    if closed: du[:,0]=du[:,-1]=(p[:,1]-p[:,-2])*.5
    n=direction*unit(np.cross(du,np.gradient(p,axis=0)))
    b,w=weight_matrix(W(p) if callable(W) else W,p.shape[:2])
    idx=np.arange(rows*cols).reshape(rows,cols)
    ix=idx[:-1,:-1].ravel()
    faces=np.vstack([vec(ix,ix+1,ix+cols+1),vec(ix,ix+cols+1,ix+cols)])
    if direction<0:faces=faces[:,::-1]
    colors=np.broadcast_to(col(np.clip(shade,.12,1.)),p.shape)
    pieces.append(dict(v=p.reshape(-1,3),n=n.reshape(-1,3),t=faces+count,uv=uv.reshape(-1,2),
                       b=b.reshape(-1,4),w=w.reshape(-1,4),mat=np.full(rows*cols,m),tier=np.full(rows*cols,tier),max_tier=np.full(rows*cols,max_tier),c=colors.reshape(-1,3)))
    count+=rows*cols

# Single continuous body from gathered waist to shallow notched neckline.
def shoulder(p):
    x,y,z=p.transpose(2,0,1)
    W=body(p)
    u=step(.082,.225,abs(x))*step(1.27,1.47,y)
    W={i:t*(1-u) for i,t in W.items()}
    for i,sign in ((7,1),(31,-1)):
        arm=step(.126,.293,sign*x)
        W[i]=u*(sign*x>0)*(1-arm)
        W[i+1]=u*(sign*x>0)*arm
    return W
knots=np.array([
    [.985,.185,.150,-.121],[1.004,.180,.146,-.116],[1.026,.177,.141,-.111],
    [1.052,.186,.148,-.112],[1.089,.189,.154,-.119],[1.155,.19,.152,-.131],
    [1.246,.212,.152,-.159],[1.312,.221,.144,-.181],[1.366,.225,.131,-.18],
    [1.412,.224,.104,-.172],[1.458,.224,.075,-.162],[1.495,.208,.058,-.145],
    [1.517,.169,.055,-.126],[1.536,.119,.054,-.112],[1.554,.081,.055,-.098],
    [1.566,.073,.056,-.09]])
shape=PchipInterpolator(knots[:,0],knots[:,1:])
def gown(a,y):
    rx,f,b=np.moveaxis(shape(y),-1,0)
    h=y-1.029
    s,c=sin(a),cos(a)
    # Warp pinches into the tie and fans out vertically across the ribs.
    an=a+.063*sin(a*3+.7)+.084*sin(h*7+.21+a*2)
    gath=step(1.014,1.076,y)*step(1.461,1.115,y)
    edge=.004*sin(15*an+2*h)+.004*cos(11*a+5*h)+.0027*sin(23*a-12*h+sin(a*5))
    crease=h+.028*cos(2*a)-.024*sin(3*a)
    d=edge*gath*1.65
    d+=(.009*sq((crease-.049)/.02)-.005*sq((crease-.071)/.016)+.0045*sq((crease-.104)/.028))*(.45+.55*s**2)
    d+=.005*sq((h-.133-.075*sin(a))/.036)-.004*sq((h-.105-.063*sin(a))/.018)
    d+=.0038*sin(13*a+1.4*sin(y*10+a))*step(1.20,1.35,y)*step(1.555,1.445,y)
    d+=.0038*sin(9*a-7*h)*sq((y-1.36)/.094)
    d*=step(1.03,1.061,y)
    # Taper the underlap into the waist instead of leaving a floating ledge.
    fold=step(1.022,.998,y)
    rx-=.011*fold
    f-=.010*fold
    b+=.010*fold
    z=(f+b)*.5+((f-b)*.5+d)*power(c,.94)
    yy=y-(.038*step(.04,1.,c)+.024*sq(a/.26))*step(1.398,1.565,y)**2
    z+=.019*step(.53,1.,c)*step(1.411,1.539,y)
    return vec((rx+d)*power(s,.953),yy,z),.91+.088*np.clip(d/.009,-1,1)-.12*sq((h-.006)/.01)
a,y=mesh(lin(92,-pi,pi),lin(65,.998,1.566))
p,h=gown(a,y)
grid(p,0,shoulder,h)
# Same-cloth facing with a narrow turned lip.
a,y=mesh(lin(92,-pi,pi),[1.539,1.542,1.545,1.553,1.562,1.566,1.568,1.569,1.565,1.556])
p,_=gown(a,y)
off=np.array([-.001,.003,.004,.004,.004,.004,.001,-.003,-.007,-.008])[:,None]
p+=vec(sin(a)*off,off*.6,cos(a)*off)
grid(p,0,shoulder,.75)
# Low, raised seam at the inside of the facing. The same dye as the garment.
a,y=mesh(lin(106,-pi,pi),[1.548,1.5495,1.551,1.552])
p,_=gown(a,y)
off=np.array([.0036,.005,.005,.0036])[:,None]
grid(p+vec(sin(a)*off,.6*off,cos(a)*off),0,shoulder,.9)
# ---- Full sleeves. Fit from HD arm cross-sections in UAL1 rest coordinates.
V=anatomy['v']
xs=np.linspace(.32,.72,26)
def section(x):
    part=V[(abs(V[:,0]-x)<.018)&(V[:,1]>1.35),1:]
    return np.array([(part.max(0)+part.min(0))/2,(part.max(0)-part.min(0))/2]).ravel()
arm_dims=PchipInterpolator(xs,np.array([section(x) for x in xs]))
for sign,ua in [(1,8),(-1,32)]:
    def sleeve_weights(p):
        x=sign*p[...,0]
        u=step(.132,.302,x)
        l=step(.404,.529,x)
        a=.42*step(.249,.139,x)
        return {4:a,ua-1:1-u-a,ua:u*(1-l),ua+1:l}
    def sleeve(a,x,off=0.):
        cy,cz,ry,rz=np.moveaxis(arm_dims(np.clip(x,.32,.718)),-1,0)
        # Inner arm and the elbow crook take up more fabric than the outside.
        d=x-.461
        factor=step(.644,.566,x)*step(.217,.327,x)
        r=.001+.008*factor+.002*sq((x-.352)/.061)-.008*step(.424,.318,x)
        f=d+.022*cos(a-sign*.5)+.007*sin(3*a+sign)+sign*.005
        folds=.0056*sin(103*f+.76*sin(4*a+f*4))*sq(d/.103)
        folds+=.006*sq((f+.041)/.012)-.003*sq((f+.019)/.009)+.005*sq((f-.033)/.020)
        folds+=.0032*sin(7*a+.7*cos(20*d)+21*d+sign)
        folds+=.0018*cos(a*10+19*d-1.7*sin(21*d))
        folds+=.009*sq((x-.586+.014*cos(a*3))/.014)
        r+=folds*factor*step(.303,.422,x)
        r-=.002*step(.58,.633,x)
        # Ease at the shoulder, a wide hanging sleeve pulled up at the elbow.
        drape=step(.462,.737,x)
        r+=off+.012+.024*drape+.008*step(.355,.23,x)
        r+=.0048*cos(a*9+x*10+sign)*drape+.004*sin(a*6+x*13)*step(.52,.28,x)
        cy-=.012*drape
        r-=.008*step(.245,.16,x)
        cz+=.008*step(.31,.178,x)
        return vec(sign*x,cy+(ry+r)*cos(a),cz+(rz+r)*sin(a)),.83+.16*np.clip(folds/.009,-1,1)
    a,x=mesh(lin(46,-pi,pi),lin(55,.149,.725))
    p,c=sleeve(a,x)
    grid(p,0,sleeve_weights,c*(.84+.16*step(.191,.309,x)),sign)

    # Inside return at the cuff and a plain stitched facing.
    a,x=mesh(lin(46,-pi,pi),[.684,.686,.69,.704,.722,.725,.727,.725,.715,.704])
    off=np.asarray([-.002,.002,.003,.003,.004,.003,0,-.004,-.005,-.007])[:,None]
    p,_=sleeve(a,x,off)
    grid(p,0,sleeve_weights,.78,sign)
    # Taper the dark inside facing to the wrist so raised sleeves are never hollow.
    a,x=mesh(lin(46,-pi,pi),[.704,.699,.696,.697,.704,.717])
    p,_=sleeve(a,x,np.array([-.007,-.015,-.023,-.031,-.038,-.040])[:,None])
    grid(p,4,sleeve_weights,.70,sign)
    a,x=mesh(lin(46,-pi,pi),[.691,.692,.6935,.6945])
    p,_=sleeve(a,x,np.array([.0025,.0045,.0045,.0025])[:,None])
    grid(p,0,sleeve_weights,.9,sign)
# Two laps of hand twisted undyed flax tied off to the wearer's left.
def rope(path,r,shade,weights=belt):
    tangent=unit(np.gradient(path,axis=0))
    z=unit(np.cross(tangent,[0.,1.,0.])) if np.ptp(path[:,0])>.21 else unit(np.cross(tangent,[0.,0.,1.]))
    y=unit(np.cross(z,tangent))
    t=np.r_[0,np.cumsum(norm(np.diff(path,axis=0)))]
    u=lin(10,0,pi*2)[None,:]
    twist=3*u+t[:,None]*265
    section=r*(1.+.085*sin(twist))
    p=path[:,None]+col(section)*(z[:,None]*col(cos(u))+y[:,None]*col(sin(u)))
    grid(p,5,weights,shade*(.89+.11*sin(twist)))
for sign in [-1,1]:
    a=lin(242,-pi,pi)
    rope(vec(.185*power(sin(a),.94),1.024+.008*sign+.007*sin(a-.42)*sign+.003*sin(2*a),.015+.133*power(cos(a),.96)),.0086,.86)
t=lin(58,0,pi*4.16)
rope(vec(.054+.016*cos(t),1.024+.015*sin(t),.149+.004*cos(t*.5)-.009*sin(t*1.5)),.0083,.83)
for sign in [-1,1]:
    # The cord follows the near thigh on a lunge and curls back at the cut end.
    def tail(s):
        return vec(.054+sign*(.008+.023*s)+.009*sin(s*4.8)+sign*.003*step(.89,1,s),
                   1.019-s*(.172+sign*.022),.155+.027*sin(s*2)-.004*sign+.008*s)
    def sway(p):
        y=p[...,1]
        spine=.35*step(.91,1.025,y)
        thigh=.71*step(.997,.774,y)
        return {1:1-spine-thigh,2:spine,55:thigh}
    s=lin(68)
    r=.0066*(1+.14*step(.92,.988,s))*(1-.97*step(.982,1,s))
    rope(tail(s),col(r),.82,sway)
    # Compact whipping around the last centimetre prevents frayed cord tips.
    t=lin(45,0,8*pi)
    strand=tail(.898+.067*t/(8*pi))+vec(.00695*cos(t),0,.00695*sin(t))
    rope(strand,.00155,.67,sway)
def build():
    out={k:np.concatenate([p[k] for p in pieces]) for k in pieces[0]}
    for k,a in out.items():
        assert np.isfinite(a).all(),k
    assert abs(norm(out['n'])-1.).max()<1.e-4
    assert abs(out['w'].sum(-1)-1.).max()<1.e-4
    tri=out['t']
    print(len(out['v']),'vertices,',len(tri),'triangles')
    for rarity in range(5):
        print(rarity,np.count_nonzero((out['tier'][tri[:,0]]<=rarity)&(out['max_tier'][tri[:,0]]>=rarity)),'triangles')
    np.savez(sys.argv[2] if len(sys.argv)>2 else Path(__file__).with_name('top.npz'),**out)
if __name__=='__main__':
    build()
