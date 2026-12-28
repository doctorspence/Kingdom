"""plates -> one painted sheet's layout, and the mesh for the shadow bake"""
import numpy as np,pickle,os
D_=os.environ.get('SETDIR','plate')
PL=pickle.load(open(D_+'/pl.pkl','rb')); R=int(os.environ.get('SHEET','2048')); PAD=5
src=[i for i,p in enumerate(PL) if 'mirror' not in p and p['mat']!='mail']; st={}
def key(i): p=PL[i]; return ('stud',p['mat']) if p['tag']=='stud' else i
rects={}
for i in src: k=key(i); rects.setdefault(k,(.032,.032) if isinstance(k,tuple) else PL[i]['size'])
SQ={k:(.5 if w>.62 else 1.) for k,(w,h) in rects.items()}   # long bands are painted at half length
def pack(S):
    it=sorted(((k,int(np.ceil(w*S*SQ[k]))+2*PAD,int(np.ceil(h*S))+2*PAD) for k,(w,h) in rects.items()),key=lambda x:(-min(x[2],x[1]),-max(x[1],x[2]))); out={}; free=[(0,0,R,R)]
    for k,w,h in it:
        best=None
        for f in free:
            for rot in(0,1):
                a,b=(h,w) if rot else (w,h)
                if a<=f[2] and b<=f[3]:
                    sc=min(f[2]-a,f[3]-b)
                    if best is None or sc<best[0]: best=(sc,f[0],f[1],a,b,rot)
        if best is None: return None
        _,x,y,a,b,rot=best; out[k]=(x,y,rot); nf=[]
        for f in free:
            if x>=f[0]+f[2] or x+a<=f[0] or y>=f[1]+f[3] or y+b<=f[1]: nf.append(f); continue
            if x>f[0]: nf.append((f[0],f[1],x-f[0],f[3]))
            if x+a<f[0]+f[2]: nf.append((x+a,f[1],f[0]+f[2]-x-a,f[3]))
            if y>f[1]: nf.append((f[0],f[1],f[2],y-f[1]))
            if y+b<f[1]+f[3]: nf.append((f[0],y+b,f[2],f[1]+f[3]-y-b))
        nf=[f for f in set(nf) if f[2]>8 and f[3]>8]; free=[f for f in nf if not any(g!=f and g[0]<=f[0] and g[1]<=f[1] and g[0]+g[2]>=f[0]+f[2] and g[1]+g[3]>=f[1]+f[3] for g in nf)]
    return out
S=2400.
while (P:=pack(S)) is None: S*=.96
print('texels per metre',round(S),'plates',len(rects))
for i,p in enumerate(PL):
    if p['mat']=='mail': p['tex']=p['uv']/(.064 if D_=='plate' else .092); continue
    k=key(p['of'] if 'mirror' in p else i); x,y,rot=P[k]; q=p['uv']*S*[SQ[k],1]+PAD
    if isinstance(k,tuple): q=(p['uv']/p['size'][0]*.030+.001)*S+PAD
    p['tex']=(np.c_[q[:,1],q[:,0]] if rot else q)+[x,y]; p['tex']=p['tex']/R
pickle.dump(dict(PL=PL,P=P,S=S,rects=rects,src=src,PAD=PAD,R=R,SQ=SQ),open(D_+'/packed.pkl','wb'))
B=np.load('plate/seen_body.npz'); C=np.load('plate/clothes.npz')
def cat(L): 
    o=0;v=[];t=[];u=[]
    for p in L: v.append(p['v']);t.append(p['t']+o);u.append(p['tex']);o+=len(p['v'])
    return np.vstack(v),np.vstack(t),np.vstack(u)
lo=[]; seen=set()
for i in src:
    k=key(i)
    if k not in seen: seen.add(k); lo.append(PL[i])
ids={id(p) for p in lo}; a=cat(lo); b=cat([p for p in PL if id(p) not in ids and p['mat']!='mail']); np.savez(D_+'/bake_in.npz',v=a[0],t=a[1],u=a[2],n=np.vstack([p['n'] for p in lo]),cv=b[0],ct=b[1],bv=B['v'],bt=B['t'],**dict(zip(('mv','mt','mu'),cat([p for p in PL if p['mat']=='mail']))),mn=np.vstack([p['n'] for p in PL if p['mat']=='mail']))
