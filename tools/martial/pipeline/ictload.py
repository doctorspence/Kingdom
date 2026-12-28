"""USC ICT-FaceKit (MIT): the mean of many scanned faces and 100 ways they differ -> ict.npz"""
import numpy as np
from multiprocessing import Pool
P='F:/Kingdom-Martial-source/downloads/ict_facekit/'
def verts(n): return np.array([l.split()[1:4] for l in open(P+n+'.obj') if l.startswith('v ')],float)
if __name__=='__main__':
    q=[];uv=[];qt=[]
    for l in open(P+'generic_neutral_mesh.obj'):
        if l.startswith('f '): c=[x.split('/') for x in l.split()[1:]]; c=c+[c[-1]]*(4-len(c)); q.append([int(x[0])-1 for x in c]); qt.append([int(x[1])-1 for x in c])
        elif l.startswith('vt '): uv.append([float(x) for x in l.split()[1:3]])
    with Pool(6) as p: V=p.map(verts,['generic_neutral_mesh']+['identity%03d'%i for i in range(100)])
    n=V[0]; D=np.stack([v-n for v in V[1:]]).astype(np.float32); np.savez('ict.npz',n=n,D=D,q=np.array(q),qt=np.array(qt),uv=np.array(uv))
    print(n.min(0),n.max(0),len(q),[round(float(np.linalg.norm(d[:9409],axis=1).mean()),3) for d in D[:40]])
