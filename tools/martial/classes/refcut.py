"""The outline of a real monk's hood, read off photos (cm marks from the eye spacing), as the shape the Mystic's hood is cut to. Used by hood.py (REF=1)."""
import numpy as np
from os import environ as EV
e=lambda k,x:float(EV.get(k,x)); I=lambda x,X,Y:np.interp(x,X,Y); sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
YW=[1.42,1.48,1.50,1.525,1.55,1.575,1.60,1.653,1.71,1.739,1.767,1.796,1.810,1.819,1.8235]; WW=[.10,.130,.148,.152,.147,.140,.133,.119,.108,.103,.095,.076,.058,.034,0]          # widest half width at each height
YE=[1.40,1.485,1.505,1.535,1.565,1.60,1.65,1.70,1.735,1.76,1.777,1.788,1.795,1.799]; XE=[0,0,.045,.074,.080,.077,.070,.064,.058,.050,.040,.028,.014,0]      # half the face opening
YF=[1.43,1.49,1.54,1.60,1.65,1.71,1.76,1.80]; ZF=[.090,.086,.081,.079,.083,.094,.110,.121]                                        # face edge, front to back
YB=[1.50,1.53,1.562,1.618,1.655,1.70,1.73,1.76,1.785,1.80,1.82]; ZB=[-.142,-.169,-.161,-.142,-.133,-.158,-.161,-.153,-.136,-.120,-.09]                            # back seam
def smooth(X,Y): return lambda x:np.mean([np.interp(x+k,X,Y) for k in np.linspace(-.012,.012,7)],0)
fw,fe,ff,fb=(lambda y:I(y,YW,WW)),(lambda y:I(y,YE,XE)),smooth(YF,ZF),smooth(YB,ZB)
def surface(RG,hh,dd,sg):
    wk=e('WK',1.); D0=.42; zc=np.interp(dd,[0,D0,1],[ff(1.795),-.01,-.118]); top=np.interp(zc,[-.13,-.08,-.02,.05,.121],[1.778,1.806,1.820,1.818,1.804])
    ys=np.linspace(1.54,1.8235,400); L=np.r_[0,np.cumsum(np.hypot(np.diff(ys),np.diff(fw(ys))))]; ft=np.interp(np.linspace(0,1,200),L/L[-1],(ys-1.54)/(ys[-1]-1.54)); f=np.interp(hh,np.linspace(0,1,200),ft)
    P=np.zeros((len(hh),len(dd),3))
    for j,d in enumerate(dd):
        y=RG[j,1]+(top[j]-RG[j,1])*f; yn=y+(1.8235-top[j])*sst(1.62,1.79,y); w=fw(yn)*wk; xe=np.minimum(fe(y+(1.795-top[0])*0)*e('EK',1.),w); zf,zb=ff(y),fb(y)
        if d<=D0: t=d/D0; x=xe+(w-xe)*np.sin(np.pi/2*t)**.9; z=zf+(-.01-zf)*t
        else: a=(d-D0)/(1-D0)*np.pi/2; x=w*np.cos(a)**e('BP',1.); z=-.01+(zb+.01)*np.sin(a)
        k=sst(0,.09,hh); x=RG[j,0]*(1-k)+x*k; z=RG[j,2]*(1-k)+z*k; P[:,j]=np.c_[sg*x,y,z]
    P[-1,:,0]=0; P[:,-1,0]=0; return P
