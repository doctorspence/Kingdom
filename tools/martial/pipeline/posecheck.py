"""Every pose of the game: how far the body (or one layer) pokes through the layer above it, in mm."""
import pickle,sys
from rigdef import *; from sdf import *; from head0 import normals
P=pickle.load(open('rig_parts.pkl','rb')); b=np.load('body0.npz'); T0=tris(b['li'],b['ls'],b['lt']); W0=b['W']; vr=b['vr'].astype(float); names=I['poses'] if isinstance(I['poses'][0],str) else [str(x) for x in I['poses']]
def grp(f): 
    v=[];t=[];W=[];o=0
    for p in P:
        if f(p): v.append(p['vr']);t.append(p['t']+o);W.append(p['W']);o+=len(p['vr'])
    return np.vstack(v),np.vstack(t),np.vstack(W)
G={'shirt':grp(lambda p:p['piece']=='shirt'),'trousers':grp(lambda p:p['piece']=='trousers'),'cowl':grp(lambda p:p['mat']=='cowl'),'cloak':grp(lambda p:p['mat']=='cloak'),'wrap':grp(lambda p:p['mat']=='wrap'),'boot':grp(lambda p:p['mat']=='boot'),'bracer':grp(lambda p:p['piece']=='bracers' and p['mat']=='leather2'),'belt':grp(lambda p:p['mat']=='leather' and p['piece']=='belt')}
# body zones each layer must cover (rest pose)
x,y,z=vr.T; Z={'shirt':(y>.80)&(y<1.42)&(np.abs(x)<.15),'trousers':(y>.42)&(y<.95),'wrap':(y>.17)&(y<.39),'boot':(y<.15)&(y>.02),'bracer':(np.abs(x)>.53)&(np.abs(x)<.67)}
pairs=[('shirt','trousers'),('wrap','body'),('boot','body'),('bracer','body'),('cowl','shirt'),('cloak','trousers'),('cloak','shirt'),('cloak','boot'),('cloak','wrap')]
if __name__=='__main__':
    print(f"{'pose':22s}",*[f'{a[:5]}<{b_[:5]}' for a,b_ in pairs]); worst={}
    for k in range(len(POSES)):
        M=game_mats(k); B=skin(vr,W0,M); C={n:(skin(v,w,M),t) for n,(v,t,w) in G.items()}; row=[]
        for a,b_ in pairs:
            v,t=C[a]; S=MeshSDF(v,t); q=B[Z[a]] if b_=='body' else C[b_][0]; 
            if b_=='shirt' and a=='cowl': q=q[(G['shirt'][0][:,1]>1.36)]
            d,i=S.kd.query(q); s=S(q); m=(d<.09)&(s>0); 
            # only count points really passing the sheet, not beyond its edge
            off=q-S.v[i]; tang=np.linalg.norm(off-(off*S.n[i]).sum(1,keepdims=True)*S.n[i],axis=1); m&=tang<.016; row.append((s[m].max()*1000 if m.any() else 0,m.mean()*100))
        print(f"{str(names[k])[:22]:22s}",*[f'{r[0]:4.0f}/{r[1]:4.1f}%' for r in row])
