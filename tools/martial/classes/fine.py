"""A draped hood (hood.py) resampled along its own pattern to an even, finer cloth: fine.py <in> <up|down> <NH> <ND> <smooth>"""
import sys,numpy as np; from scipy.interpolate import RectBivariateSpline
a,out,NH,ND,sm=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),float(sys.argv[5]); Z=np.load(f'hood_{a}_hi.npz'); v,hd=Z['v'],Z['v0']; H=np.unique(hd[:,0]); D=np.unique(hd[:,1]); key={(round(h,6),round(d,6),int(s)):i for i,(h,d,s) in enumerate(hd)}
nh=np.linspace(0,1,NH); nd=np.linspace(0,1,ND); G=[]; J=max(h for h in H if (round(h,6),0.,-1) not in key and h<.5); print('front closed up to',J)
nh[np.argmin(abs(nh-J))]=J
for s in(1,-1):
    g=np.array([[v[key.get((round(h,6),round(d,6),s),key.get((round(h,6),round(d,6),1)))] for d in D] for h in H]); G.append(np.stack([RectBivariateSpline(H,D,g[...,k],s=sm*g[...,0].size)(nh,nd) for k in range(3)],-1))
# the face edge runs as one even curve through the closing under the chin; the cloth behind it follows, less and less
if len(sys.argv)>6:
    j0=int(np.argmin(abs(nh-J))); lp=np.vstack([G[0][j0:-1,0],((G[0][-1,0]+G[1][-1,0])/2)[None],G[1][j0+1:-1,0][::-1]]); lp[0]=(G[0][j0,0]+G[1][j0,0])/2; s0=lp.copy(); nn=len(lp)
    w=np.minimum(np.arange(nn),nn-np.arange(nn)); w=np.where(w<14,1.,.35)[:,None]
    for _ in range(int(sys.argv[6])): lp=lp+w*.5*((np.roll(lp,1,0)+np.roll(lp,-1,0))/2-lp)
    dl=lp-s0; f=np.clip(1-nd/.22,0,1); f=f*f*(3-2*f); m=NH-1-j0
    D0=np.vstack([dl[:m+1]]); D1=np.vstack([dl[:1],dl[m:][::-1]])
    for g,dd_ in((G[0],D0),(G[1],D1)):
        full=np.zeros((NH,3)); full[j0:]=dd_; k=np.arange(j0); full[:j0]=dl[0]*np.clip(1-(j0-k)/7,0,1)[:,None]**2
        g+=f[None,:,None]*full[:,None]
idx=np.zeros((2,NH,ND),int); P=[]; X=[]
for s in(0,1):
    for i in range(NH):
        for j in range(ND):
            sh=i==NH-1 or j==ND-1 or (j==0 and nh[i]<=J+1e-9)
            if s and sh: idx[1,i,j]=idx[0,i,j]; continue
            idx[s,i,j]=len(P); P.append((G[0][i,j]+G[1][i,j])/2 if sh else G[s][i,j]); X.append((nh[i],nd[j],0 if sh else 1-2*s))
P=np.array(P); q=np.vstack([np.stack([idx[s][:-1,:-1],idx[s][:-1,1:],idx[s][1:,1:],idx[s][1:,:-1]],-1).reshape(-1,4)[:,::1-2*s] for s in(0,1)]); qs=np.repeat([1,-1],(NH-1)*(ND-1))
e=np.sort(np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]),1); u,c=np.unique(e,axis=0,return_counts=True); 
if len(sys.argv)>6:      # and no ridge where the two sides meet at the throat: ironed out, the open edge only along itself
    XA=np.array(X); B_=u[c==1]; isB=np.zeros(len(P),bool); isB[B_]=1; w=np.clip(1-XA[:,1]/.24,0,1)*np.clip((.40-XA[:,0])/.12,0,1)*np.clip(XA[:,0]/.08,0,1); st_=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); w=np.maximum(w,st_(.70,.90,XA[:,0])*st_(.42,.20,XA[:,1])) if out=='up' else w; w[isB&(XA[:,0]<1e-6)]=0
    ed=np.vstack([u[~(isB[u[:,0]]|isB[u[:,1]])],B_]); inn=u[isB[u[:,0]]!=isB[u[:,1]]]
    for _ in range(int(sys.argv[6])*2):
        a_=np.zeros_like(P); n_=np.zeros(len(P))
        for x_,y_ in((ed[:,0],ed[:,1]),(ed[:,1],ed[:,0])): np.add.at(a_,x_,P[y_]); np.add.at(n_,x_,1)
        for x_,y_ in((inn[:,0],inn[:,1]),(inn[:,1],inn[:,0])): k=~isB[x_]; np.add.at(a_,x_[k],P[y_[k]]); np.add.at(n_,x_[k],1)
        P=P+(.5*w)[:,None]*(a_/np.maximum(n_,1)[:,None]-P)
if out=='up':      # the corner where the crown seam meets the back seam is worn round, not a spike
    c0,g0,g1=idx[0,-1,-1],idx[0],idx[1]
    for _ in range(4):
        P[c0]=(P[g0[-2,-2]]+P[g1[-2,-2]]+P[g0[-1,-2]]+P[g0[-2,-1]])/4+[0,.001,-.001]
        for i_,j_ in((-1,-2),(-2,-1),(-1,-3),(-3,-1)): c=g0[i_,j_]; k=[(i_,j_-1),(i_,j_+1)] if i_==-1 else [(i_-1,j_),(i_+1,j_)]; P[c]=.4*P[c]+.6*(P[g0[k[0]]]+P[g0[k[1]]]+P[g0[min(i_,-2),min(j_,-2)]]+P[g1[min(i_,-2),min(j_,-2)]])/4
np.savez(f'hood_{out}_hi.npz',v=P,q=q,v0=np.array(X),qs=qs,bd=u[c==1]); print(out,len(P),'points',2*len(q),'triangles')
