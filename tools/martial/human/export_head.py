"""Bundle for tools/build_martial_head.gd: head, eyes, brows, hair, beards, kept parts, bare skin. -> game/head.json, head.bin, tex/"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np,json,pickle; from scan import *; from headshape import sst; from rigdef import BN
import scipy.sparse as sp_; from scipy.sparse.csgraph import connected_components as cc
D_='../human_dec29/'; os.makedirs(D_+'game',exist_ok=True); L=lambda n:pickle.load(open(D_+n,'rb')); P=L('head2.pkl'); E=L('eyes2.pkl'); HR=L('hair2.pkl'); BD=L('body2.pkl')
out=open(D_+'game/head.bin','wb'); off=0; J=dict(face=[],pieces=[],bones=BN)
def put(a,ty):
    global off
    a=np.ascontiguousarray(a,dtype={'f':'<f4','i':'<i4'}[ty]); b=a.tobytes(); out.write(b); r=[off,a.size,ty]; off+=len(b); return r
def top(W): i=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,i,1); return i,w/w.sum(1,keepdims=True)
hb,nb_,sb=[BN.index(x) for x in('Head','neck_01','spine_03')]
def hw(v,long=False):
    W=np.zeros((len(v),len(BN))); W[:,hb]=1
    if long: k=.45*sst(1.61,1.52,v[:,1]); s=.85*sst(1.52,1.46,v[:,1])*(v[:,2]>.02); k=k*(1-s); W[:,nb_]=k; W[:,sb]=s; W[:,hb]=1-k-s
    return W
sp=lambda dv:(lambda m:[put(np.where(m)[0],'i'),put(dv[m],'f')])(np.abs(dv).max(1)>1e-4)
def part(name,mat,v,n,uv,t,W,c=None,tan=None,sh=None,fol=None,lod=None,**k):
    i,w=top(W); d=dict(name=name,mat=mat,v=put(v,'f'),n=put(n,'f'),uv=put(uv,'f'),t=put(np.asarray(t)[:,::-1],'i'),b=put(i,'i'),w=put(w,'f'),shapes={a:sp(b) for a,b in (sh or {}).items() if np.abs(b).max()>1e-4},**k)
    if c is not None: d['c']=put(c,'f')
    if tan is not None: d['tan']=put(tan,'f')
    if fol is not None: d['follow']=[put(fol[0],'i'),put(fol[1],'f')]
    if lod is not None:
        lod=np.asarray(lod); _,l=cc(sp_.coo_matrix((np.ones(lod.size),(lod.ravel(),np.roll(lod,1,1).ravel())),(len(v),)*2),False); r=np.unique(l[lod[:,0]],return_inverse=True)[1]; d['lods']=[[.0045,put(lod[:,::-1],'i')],[.013,put(lod[r%2==0][:,::-1],'i')]]
    J['face'].append(d)
F_=lambda u:np.c_[u[:,0],1-u[:,1]]; h=P['head']; z=0*h['neck']
part('head','skin',h['v'],h['n'],F_(h['uv']),h['t'],h['W'],np.c_[h['neck'],h['inside'],z,z+1],sh=h['shapes'],weld=put(np.unique(h['weld'],return_inverse=True)[1],'i'))
first=np.full(h['weld'].max()+1,-1); w_=h['weld']; first[w_[::-1]]=np.arange(len(w_))[::-1]; X=P['X']; NEv=len(X); have=np.where(first[:NEv]>=0)[0]; K=cKDTree(X[have])
def fol(p,k=4,e=.002): d,i=K.query(p,k=k); w=1/(d+e)**1.5; return first[have[i]],w/w.sum(1,keepdims=True)
for n,e in E.items():
    f=None
    if 'follow' in e: f=(first[e['follow'][0]],np.where(first[e['follow'][0]]<0,0,e['follow'][1])); f=(np.maximum(f[0],0),f[1]/f[1].sum(1,keepdims=True))
    uv=F_(e['uv']) if e['mat'] not in('eye','lashes') else e['uv']; part(n,e['mat'],e['v'],e['n'],uv,e['t'],hw(e['v']),e.get('c'),e.get('tan'),e.get('shapes'),f)
for n,e in HR.items():
    # a whole lock moves with the skin under its middle
    per=e['per']; mid=e['v'].reshape(-1,per,3).mean(1); part(n,'fine' if e.get('fine') else 'strands',e['v'],e['n'],e['uv'],e['t'],hw(e['v'],n in('hair_6','beard_4')),e['c'],e['tan'],None,fol(mid,4,.004),e['lod'],per=per)
# kept from before: cloth headwear, teeth, eyepatch, wart
J0=json.load(open('bundle.json')); B=open('bundle.bin','rb').read(); g=lambda r:np.frombuffer(B,{'f':'<f4','i':'<i4'}[r[2]],r[1],r[0])
for p in J0['face']:
    if p['name'] in('hair_11','hair_12','teeth','teeth_gap','patch','wart'):
        v=g(p['v']).reshape(-1,3); W=np.zeros((len(v),len(BN))); np.put_along_axis(W,g(p['b']).reshape(-1,4),g(p['w']).reshape(-1,4),1); sh={}
        for k,(a,b) in p['shapes'].items(): q=np.zeros((len(v),3)); q[g(a)]=g(b).reshape(-1,3); sh[k]=q
        part(p['name'],p['mat'],v,g(p['n']).reshape(-1,3),g(p['uv']).reshape(-1,2),g(p['t']).reshape(-1,3)[:,::-1],W,g(p['c']).reshape(-1,4) if 'c' in p else None,None,sh,fol(v) if 'follow' in p else None)
for k,p in BD.items(): J['pieces'].append(dict(piece=k,v=put(p['v'],'f'),n=put(p['n'],'f'),uv=put(p['uv'],'f'),t=put(p['t'][:,::-1],'i'),b=put(p['b'],'i'),w=put(p['w'],'f')))
import shutil; os.makedirs(D_+'game/tex',exist_ok=True)
for f in os.listdir(D_+'tex'):
    if 'bust' not in f: shutil.copyfile(D_+'tex/'+f,D_+'game/tex/'+f)
json.dump(J,open(D_+'game/head.json','w')); out.close(); print(off//1024,'KB',[(f['name'],f['t'][1]//3) for f in J['face']])
