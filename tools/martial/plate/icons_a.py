"""one mesh per bag picture, from the finished armor, its arms lowered"""
import numpy as np,pickle,sys
sys.path[:0]=['.','plate']
B=np.load('plate/body.npz'); BN=[str(x) for x in B['names']]
def lower(v,n,W,s):
    side='_l' if s>0 else '_r'; w=W[:,[i for i,b in enumerate(BN) if b.endswith(side) and any(q in b for q in('upperarm','lowerarm','hand'))]].sum(1); w=np.clip(w,0,1); a=-s*np.radians(66)*w; c=np.array([.205*s,1.435]); C,S=np.cos(a),np.sin(a)
    d=v[:,:2]-c; v=v.copy(); n=n.copy(); v[:,0]=c[0]+C*d[:,0]-S*d[:,1]; v[:,1]=c[1]+S*d[:,0]+C*d[:,1]; x,y=n[:,0].copy(),n[:,1].copy(); n[:,0]=C*x-S*y; n[:,1]=S*x+C*y; return v,n
for d,L in(('plate',{'chest':'knight_breastplate','shoulders':'knight_spaudlers','helm':'knight_great_helm','legs':'knight_leg_plates'}),('mailset',{'chest':'chainmail_body','helm':'norman_helm','legs':'chainmail_legs'})):
    PL=pickle.load(open(d+'/packed.pkl','rb'))['PL']; ma=np.load(d+'/ao_mail.npy'); o=0
    for p in PL:
        if p['mat']=='mail': p['ao']=ma[o:o+len(p['v'])]; o+=len(p['v'])
    for it,name in L.items():
        q=[p for p in PL if p['item']==it and not(it=='helm' and d=='plate' and p['mat']=='mail')]; V,N,T,U,K,M=[],[],[],[],[],[]; o=0
        for p in q:
            v,n=p['v'],p['n']
            for s in(1,-1): v,n=lower(v,n,p['W'],s)
            if it=='shoulders': v=v-np.sign(v[:,:1])*[.095,0,0]
            V.append(v);N.append(n);T.append(p['t']+o);U.append(p['tex']);K.append(p.get('ao',np.ones(len(v))));M.append(np.full(len(p['t']),p['mat']=='mail'));o+=len(v)
        np.savez(f'../icons/{name}.npz',v=np.vstack(V),n=np.vstack(N),t=np.vstack(T),u=np.vstack(U),k=np.hstack(K),m=np.hstack(M),d=d)
