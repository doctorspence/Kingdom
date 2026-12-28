from sdf import *
B=BodySDF(); th={s:S0('thigh_'+s) for s in 'lr'}; kn={s:S0('calf_'+s) for s in 'lr'}; an={s:S0('foot_'+s) for s in 'lr'}
def f(p):
    y=p[:,1]; hw=np.interp(y,[.86,.95,1.05,1.10],[.196,.188,.172,.166]); hf=np.interp(y,[.86,.95,1.05,1.1],[.142,.140,.132,.128]); q=(np.abs(p[:,0]/hw)**2.5+np.abs((p[:,2]+.006)/hf)**2.5)**(1/2.5)
    d=np.maximum((q-1)*hf,.88-y); d=smin(d,B(p)-.010,.02)
    for s in 'lr':
        a,b,c=th[s],kn[s],an[s]; a=a+np.array([.006*(1 if s=='l' else -1),-.02,-.004])
        u,_=capsule(p,a,b,.112,.088); w,_=capsule(p,b,c,.088,.070); d=smin(d,smin(u,w,.03),.018)
    return np.maximum(d,y-1.12)
v,t=surface(f,[-.36,.22,-.22],[.36,1.14,.20],.0095)
v,t=clean(*cut(v,t,lambda p:(p[:,1]<1.078)&(p[:,1]>.350))); v=smooth_border(v,t,8); v=relax(v,t,4)
y=v[:,1]; c=v.copy(); pin=np.zeros(len(v)); top=y>1.035; bot=y<.405
for m,o in ((top,.007),(bot,.006)):
    for _ in range(10):
        q=c[m]; ax=np.zeros_like(q); 
        if o==.006:
            for s,g in (('l',1),('r',-1)): k=(q[:,0]*g>0); tt=((kn[s][1]-q[:,1])/(kn[s][1]-an[s][1]))[:,None]; ax=np.where(k[:,None],kn[s]+(an[s]-kn[s])*tt,ax)
        n=(q-ax)*[1,0,1]; n/=np.linalg.norm(n,axis=1,keepdims=True); c[m]-=(B(q)-o)[:,None]*n*.8
    pin[m]=1
c[bot,1]+=.030   # pushed up: the cloth bunches over the boot
print(len(v),len(t)); np.savez('trousers0.npz',v=v,t=t,c=c,pin=pin)
