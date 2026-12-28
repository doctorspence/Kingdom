"""The last millimetre of the match, then: for every point of our head, its place on the scanned faces -> scan.npz"""
from reg import *
from headshape import EC
def smoothmv(p,mv,w,sig,k=32):
    d,i=cKDTree(p).query(p,k=k); g=np.exp(-(d/sig)**2)*w[i]+1e-9; return (mv[i]*g[...,None]).sum(1)/g.sum(1,keepdims=True)
def refine():
    z=np.load('reg0.npz'); F=z['F'][:NE].copy(); LO=z['LO']; inn=np.setdiff1d(np.arange(len(V0)),[]); Ti=T0[SEEN[T0].all(1)&(V0[T0][:,:,1].min(1)>1.45)]; KV=cKDTree(V0[Ti].mean(1))
    full=lambda F:np.vstack([F,np.zeros((26719-NE,3))])
    for it in range(4):   # the marks first, spread softly
        L=marks(full(F)); r=np.r_[np.full(53,.007),np.full(6,.012)]; d=np.linalg.norm(F[:,None]-L[None],axis=2); g=np.exp(-(d/r)**2); m=(LO-L); m[55:56]*=.3; F=F+np.einsum('ij,jk->ik',g/np.maximum(g.sum(1,keepdims=True),.6),m)*.8
    keep=lambda F:np.exp(-(np.linalg.norm(F[:,None]-marks(full(F))[None,48:53],axis=2).min(1)/.004)**2)
    for sig in(.014,.010,.007,.005,.004,.003,.003):
        n=vn(F,TE); f,b,d=closest(F,V0,Ti,KV,12); c=(V0[Ti[f]]*b[...,None]).sum(1); nn=nrm((N0[Ti[f]]*b[...,None]).sum(1)); ok=((nn*n).sum(1)>.5)&(d<.012)&(F[:,1]>1.47); mv=nn*(((c-F)*nn).sum(1)*(1-.85*np.exp(-(np.linalg.norm(F[:,None]-F[None,[LM[31],LM[35]]],axis=2).min(1)/.010)**4)))[:,None]; F=F+smoothmv(F,mv,ok*1.,sig); L=marks(full(F))[48:53]; dd=np.linalg.norm(F[:,None]-L[None],axis=2); g=np.exp(-(dd/.006)**2); F=F+np.einsum('ij,jk->ik',g/np.maximum(g.sum(1,keepdims=True),.7),(LO[48:53]-L)*[1,1,.3])
    f,b,d=closest(F,V0,Ti,KV,12); print('refined mm',d[F[:,1]>1.55].mean()*1000,'marks',np.linalg.norm(marks(full(F))-LO,axis=1).mean()*1000); return F
def place(p,n,F,skip=None):
    """points -> weights on the scan mesh (4 places each for the inner ones, spread from their neighbours)"""
    KDt=cKDTree(F[TE].mean(1)); f,b,d=closest(p,F,TE,KDt,16); fn=vn(F,TE); nn=nrm((fn[TE[f]]*b[...,None]).sum(1)); ok=(d<.0035)&((nn*n).sum(1)>.25)
    if skip is not None: ok&=~skip
    return f,b,ok
if __name__=='__main__':
    F=refine(); z=np.load('reg0.npz'); np.savez('reg.npz',F=F,s=z['s'],R=z['R'],t=z['t'],w=z['w'])
    from PIL import Image; from quick import clay
    f0=T0[(V0[T0][:,:,1].min(1)>1.5)&(np.abs(V0[T0][:,:,0]).max(1)<.2)]; f1=TE[F[TE][:,:,1].min(1)>1.5]; c=np.array([0,1.676,0])
    Image.fromarray(np.vstack([np.hstack([clay(V0,f0,y,c,2100,W=420,H=520) for y in(0,35)]+[clay(F,f1,y,c,2100,W=420,H=520) for y in(0,35)])])).save('r/reg.png')
