"""Counts body specks showing through armor in the pictures of tests/armor_poke_shots.gd.
A speck is a small magenta spot whose edge is mostly armor. usage: find_pokes.py folder [folder2 to compare]"""
import sys,glob,os,numpy as np
from PIL import Image
from scipy.ndimage import label,binary_dilation,find_objects
POSES=['Idle','Walk','Jog .15','Jog .6','Sprint','Crouch','Attack .35','Attack .6','Regular_A','Heavy','Roll','Jump']
def scan(f,C=384):
    a=np.asarray(Image.open(f)).astype(int); mag=(a[...,0]>150)&(a[...,1]<90)&(a[...,2]>150); wh=(a.min(2)>150); out=[]
    for r in range(a.shape[0]//C):
        for c in range(4):
            s=(slice(r*C,(r+1)*C),slice(c*C,(c+1)*C)); m=mag[s]; w=wh[s]; L,n=label(m,np.ones((3,3)))
            for i,o in enumerate(find_objects(L)):
                y,x=o; y=slice(max(y.start-1,0),y.stop+1); x=slice(max(x.start-1,0),x.stop+1); q=L[y,x]==i+1; ar=int(q.sum()); ring=binary_dilation(q,np.ones((3,3)))&~q; k=w[y,x][ring].mean()
                if ar<=500 and k>.72: out.append((ar,r,c,(x.start+x.stop)//2,(y.start+y.stop)//2))
    return out
if __name__=='__main__':
    tot=0
    for f in sorted(glob.glob(sys.argv[1]+'/*.png')):
        o=scan(f); px=sum(t[0] for t in o); tot+=px; other=''; g=(sys.argv[2]+'/'+os.path.basename(f)) if len(sys.argv)>2 else ''
        if g and os.path.exists(g): b=scan(g); other=f'   old model: {len(b):3d} specks {sum(t[0] for t in b):5d} px'
        w={}
        for t in o: w[POSES[t[1]]]=w.get(POSES[t[1]],0)+t[0]
        print(f'{os.path.basename(f)[:-4][:60]:60s} {len(o):3d} specks {px:5d} px{other}   ',' '.join(f'{k}:{v}' for k,v in sorted(w.items(),key=lambda z:-z[1])[:3]))
    print('total',tot)
