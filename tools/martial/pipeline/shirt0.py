from sdf import *
B=BodySDF(); sh={s:S0('upperarm_'+s) for s in 'lr'}; el={s:S0('lowerarm_'+s) for s in 'lr'}; ha={s:S0('hand_'+s) for s in 'lr'}
CUT=.80  # sleeves end this far down the upper arm, in a roll
def tor(p):
    y=p[:,1]; Y=[.55,.80,.95,1.05,1.15,1.28,1.38,1.44,1.50,1.56]
    hw=np.interp(y,Y,[.262,.236,.212,.194,.190,.206,.206,.182,.125,.083]); hf=np.interp(y,Y,[.200,.180,.160,.150,.150,.162,.154,.124,.086,.070]); zc=np.interp(y,[.55,.95,1.15,1.35,1.44,1.56],[-.006,-.004,.0,-.012,-.030,-.030])
    q=(np.abs(p[:,0]/hw)**2.4+np.abs((p[:,2]-zc)/hf)**2.4)**(1/2.4); return (q-1)*np.minimum(hw,hf)
def f(p):
    d=tor(p); near=(np.abs(p[:,0])<.23)&(p[:,1]>1.0); d=np.where(near,smin(d,B(p)-.010,.02),d)
    for s in 'lr':
        a,b=sh[s],el[s]; u,_=capsule(p,a,b,.086,.084); d=smin(d,u,.035)
    return np.maximum(d,p[:,1]-1.60)
v,t=surface(f,[-.46,.50,-.28],[.46,1.62,.26],.0092)
def keep(p):
    a=np.arctan2(p[:,0],p[:,2]); k=p[:,1]>.690+rag(a,3,[(1.50,.10,.17),(-1.50,.10,.17),(.42,.07,.075),(-.62,.10,.05),(2.6,.08,.07),(-2.35,.06,.045)],.012)
    for s in 'lr':
        A_,b=sh[s],el[s]; L=np.linalg.norm(b-A_); dirn=(b-A_)/L; k&=~(((p-A_)@dirn>L*CUT)&(np.abs(p[:,0])>.235)&(p[:,1]>1.14))
    r=np.hypot(p[:,0],p[:,2]+.028); lim=1.516-.33*np.clip(p[:,2]+.03,0,.2); k&=~((p[:,1]>lim)&(r<.12)); k&=p[:,1]<1.556
    vee=np.interp(p[:,1],[1.36,1.385,1.45,1.52],[0,.006,.024,.042]); return k&~((p[:,2]>0)&(np.abs(p[:,0])<vee)&(p[:,1]>1.36))
v,t=clean(*cut(v,t,keep)); v=smooth_border(v,t,10); v=relax(v,t,4)
tr=np.load('trousers1.npz')['v']; v=radial_out(v,t,.55,1.075,tr,.016); v=relax(v,t,3)
y=v[:,1]; c=v.copy(); pin=np.zeros(len(v))
band=np.abs(y-1.035)<.020; band&=np.abs(v[:,0])<.225
for _ in range(8): dd=B(c[band])-.011; n=c[band]*[1,0,1]-np.array([0,0,-.005])*[1,0,1]; n/=np.linalg.norm(n,axis=1,keepdims=True); c[band]-=dd[:,None]*n*.8
k=radial_out(c,t,.55,1.075,tr,.006); c[band]=np.where((np.hypot(k[:,0],k[:,2])>np.hypot(c[:,0],c[:,2]))[:,None],k,c)[band]; pin[band]=1
for s in 'lr':
    A_,b=sh[s],el[s]; L=np.linalg.norm(b-A_); dirn=(b-A_)/L; w=(v-A_)@dirn; m=(w>L*CUT-.022)&(np.abs(v[:,0])>.23)&(v[:,1]>1.14)
    for _ in range(8): dd=B(c[m])-.012; q=c[m]-A_; n=q-(q@dirn)[:,None]*dirn; n/=np.linalg.norm(n,axis=1,keepdims=True); c[m]-=dd[:,None]*n*.8
    c[m]-=dirn*.012; pin[m]=1
pin[(y>1.475)&(np.abs(v[:,0])<.09)]=.7
print(len(v),len(t)); np.savez('shirt0.npz',v=v,t=t,c=c,pin=pin)
