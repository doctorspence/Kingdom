"""Last fitting of a draped raised hood to the photographed outlines: fit.py <in> <out>. The pucker behind the crown is ironed, then widths and depths are
taken in or let out by a few millimetres, smoothly by height (never at the sewn seam). Maximises the worst of the four views (score.py)."""
import sys,numpy as np,score; from scipy.interpolate import PchipInterpolator as PC
a,b=sys.argv[1:3]; Z=dict(np.load(f'hood_{a}_hi.npz')); v,q,hd=Z['v'].copy(),Z['q'],Z['v0']; sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
ed=np.unique(np.sort(np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]),1),axis=0); w=sst(.60,.80,hd[:,0])*sst(.40,.70,hd[:,1])*.5
y0=v.copy()
for _ in range(int(sys.argv[3]) if len(sys.argv)>3 else 10):
    s=np.zeros_like(v); n=np.zeros(len(v)); np.add.at(s,ed[:,0],v[ed[:,1]]); np.add.at(s,ed[:,1],v[ed[:,0]]); np.add.at(n,ed.ravel(),1); v+=w[:,None]*(s/n[:,None]-v)
if len(sys.argv)<4: v[:,1]+=w*.004; v[:,2]-=w*.004
KY=np.array([1.50,1.56,1.62,1.68,1.74,1.79,1.83]); K=len(KY); hold=sst(.03,.16,hd[:,0])
def warp(p):
    p=p.reshape(4,K); y=np.clip(v[:,1],KY[0],KY[-1]); f=[PC(KY,c)(y) for c in p]; o=v.copy(); sx=v[:,0]/.12; o[:,0]+=hold*np.where(sx>0,f[0],f[1])*sx; o[:,2]+=hold*(sst(0,.10,v[:,2])*f[2]-sst(-.02,-.12,v[:,2])*f[3]); return o
def cost(p):
    np.savez(TF,v=warp(p),q=q); s=np.array([x[0] for x in score.views(TF).values()]); return s.min()*2+s.mean()-20*np.abs(p).mean()**1.0*.15,s
TF='tmp_fit_'+b+'.npz'; p=np.zeros(4*K); c,s=cost(p); print('start',(100*s).round(1)); import time; t=time.time()
for st in((.004,.002) if len(sys.argv)<4 else (.0015,.0025,.001)):
    for r in range(3):
        for i in range(len(p)):
            for d in(st,-st):
                n=p.copy(); n[i]=np.clip(n[i]+d,-.010,.010); cn,sn=cost(n)
                if cn>c+1e-5: p,c,s=n,cn,sn; break
        if time.time()-t>45: break
print('end',(100*s).round(1),'largest nudge mm',(1000*np.abs(p).max()).round(1)); Z['v']=warp(p); np.savez(f'hood_{b}_hi.npz',**Z)
