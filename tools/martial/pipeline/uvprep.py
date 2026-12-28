import pickle,numpy as np
from scipy.spatial import cKDTree
P=pickle.load(open('rig_parts.pkl','rb')); out={}; n=0
done={}
for i,p in enumerate(P):
    st=p['set']; v=p['vs']; t=p['t']; mode='smart'; sh=v
    if p.get('mirror'): continue                      # the other side uses the same paint
    if 'whole' in p:
        mat,wv,wt,sel=p['whole']
        if mat in done: continue
        done[mat]=1; v,t=wv,wt; hi=np.load(p['hi']); sh=hi['v0'][cKDTree(hi['v']).query(v)[1]]
    if 'uv' in p:
        mode='grid'; u=p['uv']; W={'cowl':1.75,'cloak':.95,'red':.17}[p['mat']]; H={'cowl':.52,'cloak':.95,'red':.38}[p['mat']]; out[f'{i}|uv']=u*[W,H]
    elif p['mat'] in('wrap','linen','red') and 'g' in p: mode='grid'; out[f'{i}|uv']=p['g']
    elif 'g' in p and p['mat'] in('leather','leather2','leather3','rope') and p['g'].min()>-1e-6:
        mode='grid'; g=p['g']; f=g[t]; seg=.42; k=np.floor((f[:,:,0].min(1)+1e-6)/seg).astype(int) if g[:,0].max()>.60 else np.zeros(len(t),int); H=g[:,1].max()-g[:,1].min()+.004; out[f'{i}|cuv']=np.stack([f[:,:,0]-k[:,None]*seg,f[:,:,1]+k[:,None]*H],-1); out[f'{i}|uv']=g
    out[f'{i}|v']=sh; out[f'{i}|t']=t; out[f'{i}|m']=np.array([st,mode,p['mat']])
np.savez('uv_in.npz',**out); print(len(done),'whole')
