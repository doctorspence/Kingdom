"""Long plain robe fitted to the HD Martial rest skeleton.
Metres, +Y up and +Z forward. The front and rear vents overlap on the bias.
Only a narrow rolled hem is turned up at the ankle."""
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter
from pathlib import Path
sin,cos,pi=np.sin,np.cos,np.pi
def unit(x): return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-12)
def length(x): return np.linalg.norm(x,axis=-1)
def col(*a): return np.stack(np.broadcast_arrays(*a),-1)
def sm(a,b,x):
    q=np.clip((x-a)/(b-a),0,1)
    return q*q*(3-2*q)
def bump(x): return np.exp(-x*x)
def mix(a,b,x):return a+x*(b-a)
def coord(x,r):return np.cumsum(length(np.diff(x,axis=r,prepend=x.take([0],axis=r))),axis=r)
parts=[]
rarity=0
maximum=4
def put(P,W,M,U,C,face):
    rows,cols=P.shape[:2]
    i=np.arange(rows*cols).reshape(rows,cols)[:-1,:-1].ravel()[:,None]
    T=(i+np.array([0,1,cols,1,cols+1,cols])).reshape(-1,3)
    N=unit(np.cross(np.gradient(P,axis=1),np.gradient(P,axis=0)))
    if (N*face).sum()<0: T=T[:,::-1];N=-N
    C=np.broadcast_to(C,P.shape)
    parts.append(dict(v=P.reshape(-1,3),n=N.reshape(-1,3),t=T,uv=U.reshape(-1,2),w=W.reshape(-1,4),
                      tier=np.full(rows*cols,rarity),max_tier=np.full(rows*cols,maximum),
                      mat=np.full(rows*cols,M),c=C.reshape(-1,3).clip(.07,1)))
    return N

# Fitted upper section. The back stays a little longer than the front, with
# extra fullness at the seat. The sides fall outside leather boots.
levels=[.14,.28,.4,.53,.65,.77,.86,.925,.97,1.0,1.025]
cross=PchipInterpolator(levels,np.array([
   [.245,.243,.237,.225,.218,.207,.195,.185,.175,.171,.171],
   [.137,.135,.137,.144,.152,.154,.152,.145,.138,.135,.136],
   [-.220,-.213,-.204,-.190,-.164,-.153,-.152,-.141,-.119,-.107,-.106]
]).T)
def rig(y,th,pants=False):
    front=cos(th)
    # Four influences ordered spine, pelvis, thigh, calf. The vent frees
    # each quarter independently, a softer transition behind the knees.
    s=.35*sm(.913,1.025,y)
    leg=sm(1.00,.747,y)
    # Concentrate the slit opening below the crotch.
    leg*=1-.44*sm(.70,.91,y)*sm(.83,.998,np.abs(front))
    if pants:leg=sm(1.01,.76,y)
    calf=sm(.708-.018*front,.348+.022*front,y)
    drag=.0 if pants else .070*(1+front)*sm(.53,.22,y)
    calf*=1-drag
    return col(s,1-s-leg,leg*(1-calf),leg*calf)
def trouser(side):
    # Two stocking legs, gathered below the knee and joined inside the robe.
    y,a=np.meshgrid(np.linspace(.302,.949,26),np.linspace(0,2*pi,37),indexing='ij')
    a=a+side*.12+.16*sin(y*9)
    inner=sm(.55,1,-sin(a))
    dr=(.003*sin(8*a+11*y)+.0015*sin(15*a-8*y)
          +.004*sin(116*y+3*cos(2*a)+side)*bump((y-.53)/.138)) * sm(.32,.42,y)
    rx,rz,z0=PchipInterpolator([.30,.35,.388,.445,.50,.565,.64,.73,.78,.85,.95],np.array([
        [.053,.055,.060,.066,.061,.064,.074,.078,.083,.083,.079],
        [.061,.066,.066,.070,.064,.075,.083,.090,.087,.097,.103],
        [-.035,-.035,-.031,-.025,-.004,.010,.018,.023,.024,.010,.008]
    ]).T)(y).transpose(2,0,1)
    x0=.089+.012*sm(.54,.32,y)-.011*sm(.61,.8,y)
    # Ease the gathered hose under the boot bindings.
    rx-=.013*sm(.56,.84,y)+.012*sm(.426,.316,y)
    rz-=.022*sm(.445,.315,y)
    z0-=.013*sm(.44,.317,y)
    rz-=.023*sm(.54,.80,y)
    x=x0+(rx+dr)*sin(a)-.026*sm(.69,.82,y)*inner
    z=z0+(rz+dr)*cos(a)
    P=col(x*side,y,z)
    W=rig(y,a,True)
    n=put(P,W,0,col(coord(P,1),y),(.51+.12*sm(.88,.58,y)+dr*9)[...,None],col(side*sin(a),0,cos(a)))

def pattern(side):
    s,u=np.meshgrid(np.linspace(0,1,54),np.linspace(0,1,80),indexing='ij')
    hem=.153+.019*cos(pi*u)+.006*sin(7*pi*u+.91*side)+.003*sin(17*pi*u-.61*side)
    y=mix(1.025,hem,s)
    a=pi*u
    # Raking light catches irregular fluted folds, with diagonal strain
    # around the hip and small gathers just below the belt.
    xw,zf,zb=cross(y).transpose(2,0,1)
    belly=sm(1.00,.906,y)
    full=sm(.965,.235,y)
    k=a+.05*sin(3*a+8*y+side)+.024*sin(8*a+3*y)+side*.051*sin(6*y+3*a)
    k+=side*.08*full+.04*sin(11*y-4*a)*bump((y-.796)/.18)
    long=sin(12*k+side*1.2)+.6*cos(17*k-3*y)+.33*sin(21*k+4*y+side)
    ridge=(.006+.012*full)*long
    ridge-=.014*bump((long+1.5)/.53)*full
    wrinkle=.0037*sin(26*k+4*y)*bump((y-.933)/.076)
    wrinkle+=.0043*sin(55*y+11*a*side+3*sin(4*a))*bump((y-.87)/.14)
    wrinkle+=.002*sin(19*k+19*y+side)*bump((y-.557)/.19)
    dr=(ridge+wrinkle)*belly
    # Bias overlap. A gathered waist eases to full folds below the hip.
    gather=sm(.993,.756,y)
    back=sm(.62,1,u)*gather
    fore=sm(.38,0,u)*gather
    x=side*((xw+dr)*sin(a)-(back+fore)*(.032+.039*sm(.79,.19,y)))
    z=(zf+zb)*.5+((zf-zb)*.5+dr)*cos(a)
    z+=.019*side*gather*(bump(u/.15)-bump((1-u)/.15))
    z+=(fore-back)*.006
    P=col(x,y,z)
    W=rig(y,a)
    colr=(.90+.095*np.tanh(long)+.045*sin(4*a+y*8+side)
        -.10*bump((1.004-y)/.04)-.09*bump((s-.995)/.07))
    wear=sm(.78,1,s)*(.56+.24*sin(a*8+side)+.1*sin(a*24))
    C=col(colr*(1+.23*wear),colr*(1-.075*wear),colr*(1-.13*wear))
    N=put(P,W,0,col(coord(P,1).mean(0),1.025-y),C,col(side*sin(a),0,cos(a)))
    return P,W,N

def tape(P,W,N,M,width,d,lo=0,roll=False,age=1):
    # Bias binding cut directly on the hem. P runs along the rim in axis 0.
    line=P[:,0]
    U=coord(line,0)
    arc=coord(P,1)
    cuts=np.array([0,.22,.59,.86,1.]) if roll else np.array([0,.5,1.])
    offset=lo+cuts*width
    i=np.clip((arc[:,:,None]<offset).sum(axis=1),1,P.shape[1]-1)
    row=np.arange(len(P))[:,None]
    t=((offset-arc[row,i-1])/np.maximum(arc[row,i]-arc[row,i-1],1e-6))[:,:,None]
    def sample(a):return mix(a[row,i-1],a[row,i],t)
    nn=unit(gaussian_filter(sample(N),(.82,.20,0),mode="nearest"))
    D=d+sin(pi*cuts)*(.0016 if roll else .0007)
    R=sample(P)+D[None,:,None]*nn
    L=sample(W)
    C=((.87+.093*sin(53*U[:,None])+.04*sin(117*U[:,None]))*(.8+.2*sin(cuts*pi))*age)[...,None]
    put(R,L,M,col(U[:,None],cuts*(.025 if M==3 else width)),C,nn)
    if roll:
        # The lining turns under the rolled edge, hiding the paper-thin profile.
        y=np.array([0,.0005,.0027])
        wrap=R[:,0:1]-nn[:,0:1]*np.array([0,.0028,.0049])[None,:,None]+unit(R[:,1:2]-R[:,0:1])*y[None,:,None]
        put(wrap,np.repeat(L[:,0:1],3,axis=1),M,col(U[:,None],y),.61,R[:,0:1]-R[:,1:2])

def save():
    off=0
    for p in parts:
        p['t']+=off;off+=len(p['v'])
    data={k:np.concatenate([p[k] for p in parts]) for k in parts[0]}
    assert np.max(abs(data['w'].sum(1)-1))<1e-5
    assert data['w'].min()>=-1e-6
    assert all(np.isfinite(x).all() for x in data.values())
    # Check winding and material boundaries before the packer builds LODs.
    T=data['t']
    A,B,C=data['v'][T].transpose(1,0,2)
    assert ((np.cross(B-A,C-A)*data['n'][T].mean(1)).sum(1)>0).all()
    for attr in ['mat','tier','max_tier']:
        assert not np.ptp(data[attr][T],axis=1).any()
    print('Bottom:',len(data['v']),'vertices,',len(data['t']),'triangles.')
    np.savez(Path(__file__).with_suffix('.npz'),**data)
if __name__=='__main__':
    for side in [-1,1]:
        count=len(parts)
        trouser(side)
        P,W,N=pattern(side)
        tape(*(q[::-1].transpose(1,0,2) for q in (P,W,N)),0,.014,.0009,roll=True)
        for p in parts[count:]:
            p['b']=np.tile([2,1,55 if side>0 else 60,56 if side>0 else 61],(len(p['v']),1))
        # Share the folds nearest the vent between the legs to keep
        # the drape continuous during idle and shorter walking strides.
        for p in parts[count+1:]:
            x,y,z=p['v'].T
            turn=sm(.125,-.037,x*side)*sm(.913,.686,y)*.318
            W=p['w']
            other_t=60 if side>0 else 55
            other_c=other_t+1
            thigh=W[:,2].copy()
            calf=W[:,3].copy()
            p['b'][:,0]=np.where(turn>0,other_t,2)
            W[:,0]=np.where(turn>0,thigh*turn,W[:,0])
            W[:,1]=1-W[:,0]-thigh-calf+thigh*turn
            W[:,2]=thigh*(1-turn)
            p['b'][:,1]=np.where(calf>0,other_c,1)
            W[:,1]=np.where(calf>0,calf*turn,W[:,1])
            W[:,3]=calf*(1-turn)
            W[:]=np.maximum(0,W)
            W[:]/=W.sum(axis=1)[:,None]
    save()
