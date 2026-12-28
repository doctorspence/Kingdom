"""Real strand hair and eyebrows from MakeHuman's own set (CC0), carried from MakeHuman's head to the Martial's:
the scan model lies on both heads (mhuvmap.npz and scan.py), so every hair goes where its patch of scalp goes and keeps its height above it.
-> m_*.npz and tex/martial_strands<k>.png"""
import numpy as np,sys
from PIL import Image
from scan import *; import mhload, hairgen as H
R='F:/Kingdom-Martial-source/downloads/makehuman_system/set/'
z=np.load('mhuvmap.npz'); FM=z['F']; VM=z['V']; TM=np.unique(z['Ti']); G=face(HERO)[:len(FM)]; nM=vn(VM,z['Ti'])
BV=mhload.load()[0]
def mhclo(p,name):
    """the garment's points, from the base head's points it hangs on"""
    v=BV; sc=[1,1,1]; out=[]; on=False
    for l in open(f'{p}/{name}.mhclo'):
        a=l.split()
        if not a or a[0][0]=='#': continue
        if a[0] in('x_scale','y_scale','z_scale'): i='xyz'.index(a[0][0]); sc[i]=abs(v[int(a[1])][i]-v[int(a[2])][i])/float(a[3])
        elif a[0]=='verts': on=True
        elif on:
            try: f=[float(x) for x in a]
            except ValueError: on=a[0]!='delete_verts'; continue
            if len(f)==1: out.append(v[int(f[0])])
            elif len(f)>=9: out.append(v[int(f[0])]*f[3]+v[int(f[1])]*f[4]+v[int(f[2])]*f[5]+np.array(f[6:9])*sc)
    return np.array(out)*.1
def obj(p,name):
    vt=[];q=[]
    for l in open(f'{p}/{name}.obj'):
        a=l.split()
        if not a: continue
        if a[0]=='vt': vt.append([float(x) for x in a[1:3]])
        elif a[0]=='f': f=[[int(y) for y in x.split('/')[:2]] for x in a[1:]]; q+= [[f[0],f[k],f[k+1]] for k in range(1,len(f)-1)]
    q=np.array(q)-1; key,inv=np.unique(q.reshape(-1,2),axis=0,return_inverse=True); vt=np.array(vt)[key[:,1]]; return key[:,0],np.c_[vt[:,0],1-vt[:,1]],inv.reshape(-1,3)
KF=cKDTree(FM); KM=cKDTree(VM[TM])
def carry(p,k=60,r=.012):
    d,i=KF.query(p,k=k); w=1/(d*d+r*r)**2; w/=w.sum(1,keepdims=True); return p+((G-FM)[i]*w[...,None]).sum(1)
def above(p):
    d,i=KM.query(p,k=6); w=1/(d+2e-4)**2; w/=w.sum(1,keepdims=True); i=TM[i]; return (((p[:,None]-VM[i])*nM[i]).sum(-1)*w).sum(1)
def edge(p,t):
    """the open lower edge at the nape and sides thins out instead of ending in a cut"""
    e=np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); u,c=np.unique(e,axis=0,return_counts=True); b=np.unique(u[c==1]); b=b[(p[b][:,1]<1.70)&(p[b][:,2]<.0)]
    a=np.ones(len(p))
    if len(b): a=np.clip(cKDTree(p[b]).query(p)[0]/.016,0,1); a=np.where((p[:,1]<1.715)&(p[:,2]<.01),a,1.)
    return a
def hair(name,lift=.0006,puff=1.,drop=None):
    p0=mhclo(R+'hair/'+name,name); vi,uv,t=obj(R+'hair/'+name,name); ds=above(p0); p=carry(p0); 
    want=np.maximum(ds*puff,0)+lift; near=np.clip(1-(ds-.030)/.05,0,1); kd=cKDTree(p0); dd,j=kd.query(p0,k=min(20,len(p0))); g=np.exp(-(dd/.007)**2); g/=g.sum(1,keepdims=True)
    for _ in range(5): d,n=H.surf(p); mv=n*((want-d)*near)[:,None]; p=p+(mv[j]*g[...,None]).sum(1)
    tv=vi[t]; B=np.array([[1,0,0],[0,1,0],[0,0,1],[.5,.5,0],[0,.5,.5],[.5,0,.5],[1/3,1/3,1/3]])
    for _ in range(4):   # no strip may dip under the skin between its corners either
        for b in B:
            q=(p[tv]*b[:,None]).sum(1); d,n=H.surf(q); m=np.where((d<.0022)&((ds[tv]*b).sum(1)>-.004))[0]; up=np.zeros(len(p)); N_=np.zeros_like(p)
            for a in range(3):
                if b[a]>0: np.maximum.at(up,tv[m,a],.0022-d[m]); np.add.at(N_,tv[m,a],n[m])
            p+=H.nrm(N_+1e-12)*up[:,None]
    d,_=H.surf(p)
    v=p[vi]; f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); w_=np.zeros_like(p); [np.add.at(w_,vi[t[:,a]],f) for a in range(3)]; n=H.nrm(w_)[vi]; s,sn=H.surf(v); flip=(n*sn).sum(1)<0; n[flip]*=-1; n=H.nrm(n+sn*.6)   # soft light of the whole head, not of each strip
    dv=d[vi]; print(name,len(p),'points',len(t),'triangles; height above the skin mm: made',(np.quantile(ds,[0,.05,.5,.95])*1000).round(1),'here',(np.quantile(d,[0,.05,.5,.95])*1000).round(1)); return dict(v=v,n=n,uv=uv,t=t,c=.72+.28*np.clip(dv/.014,0,1),a=edge(p,tv)[vi],root=v.copy())
def grey(src,dst,N=1024,even=True):
    """the picture without its colour: light and dark of the strands, and how much of each shows"""
    im=Image.open(src).convert('RGBA'); a=np.asarray(im)/255.; al=a[...,3:]; pm=Image.fromarray((np.clip(a[...,:3].mean(2)*al[...,0],0,1)*65535).astype(np.uint16)); r=lambda x:np.asarray(Image.fromarray(x.astype(np.float32),'F').resize((N,N),Image.LANCZOS)); A=np.clip(r(al[...,0]),0,1); L=np.maximum(r(a[...,:3].mean(2)*al[...,0]),0)/np.maximum(A,.02)
    from scipy.ndimage import gaussian_filter as Gf; m=Gf(L*A,40)/np.maximum(Gf(A,40),.02); m=m if even else L[A>.4].mean(); L=np.clip(.5*(L/np.maximum(m,.02))**(1.15 if even else .8),0,1); L=np.where(A>.02,L,.5); Image.fromarray((np.dstack([L,L,L,A])*255).astype(np.uint8),'RGBA').save(dst); print(dst,'mean',L[A>.5].mean().round(2),'covered',(A>.5).mean().round(2))
def brow(k='eyebrow012'):
    p0=mhclo(R+'eyebrows/'+k,k); vi,uv,t=obj(R+'eyebrows/'+k,k); p=carry(p0,24,.004)
    for _ in range(6): d,n=H.surf(p); p+=n*(.0007-d)[:,None]
    v=p[vi]; _,n=H.surf(v); f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); t=np.where(((f*n[t[:,0]]).sum(1)<0)[:,None],t[:,::-1],t); ax=np.abs(v[:,0]); x0,x1=ax.min(),ax.max(); u=(ax-x0)/(x1-x0); s=np.sign(v[:,0]); o=np.argsort(ax); from numpy.polynomial import polynomial as P_; mid=P_.polyval(ax,P_.polyfit(ax,v[:,1],3)); dy=(v[:,1]-mid)[:,None]*[0,1,0]; o0=np.zeros(len(v)); mk=lambda a=0,b=0,c=0:np.stack(np.broadcast_arrays(o0+a,o0+b,o0+c),-1); wi=np.clip(1-u*2.2,0,1); wo=np.clip(u*2.2-1.2,0,1); wm=1-wi-wo
    X={'bIn':mk(0,.0032*wi),'bMid':mk(0,.0032*wm),'bOut':mk(0,.0032*wo),'aB':mk(0,.0030*(s>0)),'bW':dy*(1-.6*u)[:,None]*.9,'bW2':dy*(.6*u)[:,None],'bLen':mk(s*.0080*np.clip(u,0,2)**1.5),'bGap':mk(s*.0085*(1-u)**2),'bT':n*.0008}
    print('brow',len(v),'inner',round(x0*1000,1),'outer',round(x1*1000,1),'height',v[:,1].min().round(4),v[:,1].max().round(4)); return dict(v=v,n=n,uv=uv,t=t,c=np.full(len(v),.92),a=np.ones(len(v)),root=v.copy()),X
LIST=[('hair_14','short02'),('hair_15','short04'),('hair_16','short01'),('hair_17','ponytail01')]
if __name__=='__main__':
    from quick import clay; I=[]; bald=(H.HV,T0); only=sys.argv[1:]
    for k,(a,b) in enumerate(LIST):
        h=hair(b); np.savez(f'm_{a}.npz',tex=k+1,**h)
        if 'tex' in only: grey(R+f'hair/{b}/{b}_diffuse.png',f'tex/martial_strands{k+1}.png')
        v=np.vstack([H.HV,h['v']]); t=np.vstack([T0,h['t']+len(H.HV)]); m=v[t][:,:,1].min(1)>1.45; col=np.vstack([np.full((len(H.HV),3),.75),np.tile([.42,.27,.17],(len(h['v']),1))]); I.append(np.hstack([clay(v,t[m],y,np.array([0,1.68,.0]),1500,W=360,H=420,col=col) for y in(0,40,90,160)]))
    h,X=brow(); np.savez('m_brow.npz',**h,**{'x_'+k:v for k,v in X.items()})
    if 'tex' in only: grey(R+'eyebrows/eyebrow012/eyebrow012.png','tex/martial_brow.png',512,False)
    Image.fromarray(np.vstack(I)).save('r/mfit.png')
