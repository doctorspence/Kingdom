"""A draped hood (hood.py) resampled along its own pattern to an even, finer cloth: fine.py <in> <up|down> <NH> <ND> <smooth>"""
import sys,numpy as np; from scipy.interpolate import RectBivariateSpline
a,out,NH,ND,sm=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),float(sys.argv[5]); Z=np.load(f'hood_{a}_hi.npz'); v,hd=Z['v'],Z['v0']; H=np.unique(hd[:,0]); D=np.unique(hd[:,1]); key={(round(h,6),round(d,6),int(s)):i for i,(h,d,s) in enumerate(hd)}
nh=np.linspace(0,1,NH); nd=np.linspace(0,1,ND); G=[]; J=max(h for h in H if (round(h,6),0.,-1) not in key and h<.5); print('front closed up to',J)
nh[np.argmin(abs(nh-J))]=J
for s in(1,-1):
    g=np.array([[v[key.get((round(h,6),round(d,6),s),key.get((round(h,6),round(d,6),1)))] for d in D] for h in H]); G.append(np.stack([RectBivariateSpline(H,D,g[...,k],s=sm*g[...,0].size)(nh,nd) for k in range(3)],-1))
idx=np.zeros((2,NH,ND),int); P=[]; X=[]
for s in(0,1):
    for i in range(NH):
        for j in range(ND):
            sh=i==NH-1 or j==ND-1 or (j==0 and nh[i]<=J+1e-9)
            if s and sh: idx[1,i,j]=idx[0,i,j]; continue
            idx[s,i,j]=len(P); P.append((G[0][i,j]+G[1][i,j])/2 if sh else G[s][i,j]); X.append((nh[i],nd[j],0 if sh else 1-2*s))
P=np.array(P); q=np.vstack([np.stack([idx[s][:-1,:-1],idx[s][:-1,1:],idx[s][1:,1:],idx[s][1:,:-1]],-1).reshape(-1,4)[:,::1-2*s] for s in(0,1)]); qs=np.repeat([1,-1],(NH-1)*(ND-1))
e=np.sort(np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]),1); u,c=np.unique(e,axis=0,return_counts=True); np.savez(f'hood_{out}_hi.npz',v=P,q=q,v0=np.array(X),qs=qs,bd=u[c==1]); print(out,len(P),'points',2*len(q),'triangles')
