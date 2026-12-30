"""How well does the hood match the photographed ones? score.py <name>...: overlap of the outlines (same / together) from four sides, no scaling allowed, only a sideways shift."""
import sys,numpy as np; from PIL import Image,ImageDraw; from scipy.ndimage import binary_fill_holes
# outlines in photo pixels; px = pixels per metre; (row,height): a row whose height on the model is known; mirrored so all face the same way
R={'front':(0,[(560,122),(540,126),(523,138),(508,160),(499,180),(492,200),(481,240),(468,280),(459,320),(455,345),(658,345),(657,320),(650,280),(643,240),(636,200),(632,180),(630,162),(614,140),(590,126)],700,(207,1.700),1),
'three-quarter':(34,[(600,118),(560,122),(525,138),(500,160),(478,190),(455,228),(444,260),(444,300),(453,335),(454,390),(450,410),(440,425),(727,425),(717,400),(707,340),(708,290),(711,240),(705,200),(695,165),(680,143),(650,128)],1130,(258,1.700),-1),
'side':(90,[(565,183),(520,188),(481,200),(455,220),(441,240),(425,280),(423,300),(429,320),(436,340),(446,360),(436,400),(425,440),(418,460),(410,478),(681,478),(684,420),(688,360),(695,300),(716,250),(727,210),(700,200),(650,192)],1080,(360,1.655),-1),
'back':(180,[(400,161),(365,165),(335,182),(312,205),(303,235),(302,280),(285,325),(270,360),(266,400),(266,424),(520,424),(520,410),(512,375),(497,345),(498,300),(492,255),(480,215),(467,181),(440,165)],940,(161,1.8235),1)}
N=500; S=1000.; Y0=1.86
def mask(polys):
    i=Image.new('L',(N,N)); d=ImageDraw.Draw(i); [d.polygon([tuple(p) for p in q],fill=1) for q in polys]; return np.asarray(i).astype(bool)
H=np.load('head_col.npz')
def views(name):
    Z=np.load(name); v=Z['v']; q=Z['q'] if 'q' in Z.files else Z['t']; out={}
    for n,(yaw,pg,px,(row,hy),mir) in R.items():
        pg=np.array(pg,float); c=(pg[:,0].min()+pg[:,0].max())/2; rx=(pg[:,0]-c)/px*mir; ry=hy+(row-pg[:,1])/px; ref=mask([np.c_[rx*S+N/2,(Y0-ry)*S]]); a=np.radians(yaw); lo=ry.min()
        def pr(V): return np.c_[(V[:,0]*np.cos(a)-V[:,2]*np.sin(a))*S+N/2,(Y0-V[:,1])*S]
        m=mask(pr(v)[q]); 
        if n!='side': m|=mask(pr(H['v'].astype(float))[H['t'][(H['v'][:,1]>1.56)[H['t']].all(1)]])
        cut=int((Y0-lo)*S)-1; m[cut:]=0; w_=np.where(m[cut-1])[0]; m[cut-1,w_.min():w_.max()+1]=1; m=binary_fill_holes(m); ref=ref.copy(); ref[cut:]=0; b=max(((m_&ref).sum()/(m_|ref).sum(),s) for s in range(-24,25,2) for m_ in[np.roll(m,s,1)]); out[n]=(b[0],np.roll(m,b[1],1),ref)
    return out
if __name__=='__main__':
    tiles=[]
    for f in sys.argv[1:]:
        o=views(f'hood_{f}_hi.npz'); print(f,' '.join(f'{k} {100*x[0]:.1f}' for k,x in o.items()),'mean %.1f'%(100*np.mean([x[0] for x in o.values()]))); tiles.append(np.hstack([np.stack([m*255,(m&r)*200,r*255],-1).astype(np.uint8)[:360] for _,m,r in o.values()]))
    Image.fromarray(np.vstack(tiles)).save('r/score.png')
