"""The Martial's belt gear, cuffs and brooch, built as solid shapes on top of the draped clothes (shaping pose)."""
from geo import *
from sdf import *
sh=np.load('shirt1.npz')['v']; co=np.load('cowl1.npz'); tr=np.load('trousers1.npz')['v']; bd=np.load('body1.npz')['vs']; tors=np.vstack([sh[np.abs(sh[:,0])<.23],bd[np.abs(bd[:,0])<.2]])
parts=[]   # (piece, material, part, weight rule)
def add(piece,mat,p,w): parts.append((piece,mat,p,w))
def band(y0,y1): return tors[(tors[:,1]>y0)&(tors[:,1]<y1)]
rnd=np.random.RandomState(3)
UPV=np.array([0,1.,0])
def ring(h,y,w,th,off=0,n=60,r=.0016,tilt=None):
    a=np.linspace(0,2*np.pi,n,endpoint=False); p=h.P(a,0,off); p[:,1]=y+(tilt(a) if tilt else 0); return orient(sweep(p,h.N(a),np.broadcast_to(UPV,p.shape),rrect(w,th,r),True))
# ---- red sash wound under the belt: soft horizontal pleats that wander
hs=Hull(band(1.005,1.085),.003); n=84; a=np.linspace(0,2*np.pi,n,endpoint=False); m=15; t=np.linspace(0,1,m); prof=np.zeros((n,m+2,2))
for i,x in enumerate(a):
    c=1.044+.004*np.sin(x*2+1); w=.086+.010*np.sin(x*3+2)+.006*np.sin(x*7); ph=1.1*np.sin(x*1+.4)+.6*np.sin(x*3+1.7); y=(t-.5)*w
    o=.0035+.0062*np.sin(np.pi*t)**.5+.0034*np.sin(t*2*np.pi*3.5+ph)*np.sin(np.pi*t)**.3+.0014*np.sin(t*2*np.pi*8+ph*2.3)
    prof[i,:m]=np.c_[y[::-1],o[::-1]]; prof[i,m:]=[(y[0]+.004,-.001),(y[-1]-.004,-.001)]
p=hs.P(a,1.046); sash=sweep(p,hs.N(a),np.broadcast_to(UPV,p.shape),prof,True); add('belt','red',sash,'pelvis')
# ---- belt
hb=Hull(sash['v'],.0005); by=1.046; belt=ring(hb,by,.046,.0052); add('belt','leather',belt,'pelvis')
def at(h,x,y,off=0): return h.P(x,y,off),h.N(x)
def frame(h,x,y,off,tilt=0):
    c,o=at(h,x,y,off); s=np.cross(UPV,o); ct,st=np.cos(tilt),np.sin(tilt); return c,s*ct+UPV*st,UPV*ct-s*st,o
def put(p,f): c,s,u,o=f; return dict(p,v=c+p['v']@np.stack([s,u,o]))
# buckle: heavy iron frame, tongue, and a leather keeper loop
def buckle(w,h_,r):
    k=20; t=np.linspace(0,2*np.pi,k,endpoint=False); e=.55; path=np.c_[np.sign(np.cos(t))*np.abs(np.cos(t))**e*w/2,np.sign(np.sin(t))*np.abs(np.sin(t))**e*h_/2,.0018*np.cos(2*t)]
    o,u=frames(path,np.array([0,0,1.]),True); fr=sweep(path,o,u,circ(r*1.25,6,r*.85),True)
    tg=np.c_[np.linspace(-w/2-.001,w/2+.004,9),np.zeros(9),r*1.1+.0022*np.sin(np.linspace(0,np.pi,9))]; return join(fr,tube(tg,r*.62,6),tube(np.c_[np.full(5,-w/2),np.linspace(-.004,.004,5),np.full(5,.0004)],r*1.7,8))
add('belt','iron',put(buckle(.052,.064,.0042),frame(hb,.05,by,.0085)),'pelvis')
# belt tongue: runs on past the buckle, is tucked behind the belt and hangs down
c=[]; o_=[]; 
for x in np.linspace(.10,.42,10): c.append(hb.P(x,by,.0055+.001*np.sin((x-.1)/.32*np.pi))); o_.append(hb.N(x))
s_=[]; c0=hb.P(.42,by,.0115); N0=hb.N(.42)
add('belt','leather',(lambda P,O:sweep(P,O,np.broadcast_to(UPV,P.shape),rrect(.040,.0045)))(np.array(c),np.array(o_)),'pelvis')
ys=np.linspace(by+.020,by-.215,20); sk=np.vstack([sh,tr]); lay=[]
def front(x,y,dx=.02,dy=.012):
    m=(np.abs(sk[:,0]-x)<dx)&(np.abs(sk[:,1]-y)<dy)&(sk[:,2]>-.02); return sk[m,2].max() if m.any() else .1
xt=c0[0]-.004; P=[]; zm=0
for k,y in enumerate(ys):
    z=max(c0[2]+.002-.006*k/20,front(xt,y)+.004) if y>by-.03 else front(xt,y)+.006; zm=z; P.append((xt+.012*(k/20)**1.4,y,z))
P=np.array(P); 
for _ in range(8): P[1:-1,2]=np.maximum((P[:-2,2]+2*P[1:-1,2]+P[2:,2])/4,P[1:-1,2]-.0008)
O=np.tile([.22,0,.97],(len(P),1)); oo,uu=frames(P,nrm(O)); wd=np.ones(len(P)); prof=np.stack([rrect(.036*(1 if k<len(P)-3 else [.86,.62,.25][k-len(P)+3]),.0042) for k in range(len(P))]); tail=sweep(P,oo,uu,prof); add('belt','leather',tail,'skirt_front')
for k in (13,15): add('belt','iron',dict(dome(.0035,.0022),v=dome(.0035,.0022)['v']@np.stack([uu[k],nrm(np.cross(oo[k],uu[k])),oo[k]])+P[k]+oo[k]*.0042),'skirt_front')
loopk=ring(hb,by,.012,.0085,0,72); 
def arc(h,x0,x1,y,w,th,off=0,n=10,r=.0014): x=np.linspace(x0,x1,n); return sweep(h.P(x,y,off),h.N(x),np.tile(UPV,(n,1)),rrect(w,th,r))
add('belt','leather',(lambda f: put(rbox((.013,.056,.013),.003,3),f))(frame(hb,.30,by,.0065)),'pelvis')
# studs along the belt
for x in np.r_[np.linspace(-.35,-2.6,9),np.linspace(.62,2.6,8)]:
    add('belt','iron',put(dome(.0062,.0034,8,2),frame(hb,x,by,.0050)),'pelvis')
# ---- pouches: bulging box, flap with a rounded lip, strap and toggle, two belt loops
def pouch(w,h_,d,seed):
    r=np.random.RandomState(seed); 
    def sag(v):
        t=(v[:,1]/h_+.5); s=1+.13*(1-t)-.06*t; v=v*np.c_[s,np.ones(len(v)),1+.35*(1-t)-.28*t]; v[:,2]+=.0022*np.sin(v[:,0]*160+r.rand()*6)*(1-t); v[:,1]-=.004*np.cos(v[:,0]/w*np.pi)*(1-t); return v
    body=rbox((w,h_,d),.010,6,.006,sag); body['v'][:,2]+=d/2
    # flap: a thick sheet from the back top, over, and down the front
    path=[(0,h_*.46,-.001),(0,h_*.53,d*.25),(0,h_*.52,d*.62),(0,h_*.42,d*.98),(0,h_*.22,d*1.22),(0,h_*.0,d*1.33),(0,-h_*.12,d*1.36)]; P=np.array(path); T=np.linspace(0,1,15); s=np.linspace(0,1,len(P)); P=np.stack([np.interp(T,s,P[:,k]) for k in range(3)],1)
    for _ in range(2): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
    o,u=frames(P,np.tile([0,.6,.8],(len(P),1))); wd=w*1.10*np.where(T>.72,np.sqrt(np.clip(1-((T-.72)/.30)**2,.04,1)),1); pr=np.stack([rrect(x,.0036) for x in wd]); fl=sweep(P,o,u,pr)
    st=sweep(np.vstack([P[7:],P[-1]+[0,-.012,.0],P[-1]+[0,-.030,-.002]])+[0,0,.0036],np.vstack([o[7:],o[-1],o[-1]]),np.tile(u[0],(len(P)-7+2,1)),rrect(.013,.0026,.001)); return body,fl,st,P[-1]+[0,-.006,.0065]
def hang(piece,x,y,off,size,seed,rule,tilt=0,mat='leather2'):
    b,fl,st,tg=pouch(*size,seed); f=frame(hb,x,y,off,tilt)
    for p,m in ((b,mat),(fl,mat),(st,'leather')): add(piece,m,put(p,f),rule)
    add(piece,'bronze',put(dict(dome(.0065,.0045,8,2),v=dome(.0065,.0045,8,2)['v']+tg),f),rule)
    for sx in (-.27,.27): add(piece,'leather',put(rbox((.014,.062,.020),.003,3),frame(hb,x+sx*size[0]/.2,by,.004)),'pelvis')
hang('belt',-.60,by-.062,.004,(.088,.094,.036),4,'hip_r')
hang('belt',-1.13,by-.050,.004,(.058,.070,.030),9,'hip_r')
# ---- knife in a sheath on the right hip
f=frame(hb,-1.62,by-.045,.013,.10)
bl=np.linspace(0,1,14); P=np.c_[np.zeros(14),-.010-.175*bl,.002*np.sin(bl*3)]; w=np.interp(bl,[0,.6,.85,1],[.034,.031,.022,.008]); o=np.tile([0,0,1.],(14,1)); u=np.tile([1.,0,0],(14,1)); t_=np.linspace(0,2*np.pi,10,endpoint=False)
sheath=sweep(P,o,u,np.stack([np.c_[np.cos(t_)*x/2,np.sin(t_)*np.interp(b,[0,1],[.0085,.0045])] for x,b in zip(w,bl)])); add('belt','leather2',put(sheath,f),'hip_r')
for yy,hh in ((-.012,.016),(-.172,.020)):
    k=5; P=np.c_[np.zeros(k),yy+np.linspace(hh/2,-hh/2,k),np.zeros(k)]; ww=np.interp((-.010-P[:,1])/.175,[0,.6,.85,1],[.036,.033,.0245,.010]); add('belt','bronze',put(sweep(P,o[:k],u[:k],np.stack([np.c_[np.cos(t_)*x/2,np.sin(t_)*np.interp(-yy,[0,.18],[.0100,.0062])] for x in ww])),f),'hip_r')
hd=np.linspace(0,1,12); P=np.c_[np.zeros(12),.004+.100*hd,np.zeros(12)]; w=.0105+.0020*np.sin(hd*np.pi*2.2+.4)+np.where(hd>.9,.0025,0); add('belt','wood',put(sweep(P,o[:12],u[:12],np.stack([np.c_[np.cos(t_)*x,np.sin(t_)*x*.78] for x in w])),f),'hip_r')
add('belt','bronze',put(place(rbox((.028,.007,.020),.003,3),(0,.002,0),(1,0,0),(0,1,0)),f),'hip_r'); add('belt','bronze',put(place(dome(.0125,.006,12,3),(0,.103,0),(1,0,0),(0,0,-1)),f),'hip_r')
for yy in (-.030,): add('belt','leather',put(place(rbox((.040,.013,.024),.003,3),(0,yy,0),(1,0,0),(0,1,0)),f),'hip_r')
add('belt','leather',put(rbox((.022,.085,.020),.004,3),frame(hb,-1.62,by-.012,.006)),'pelvis')
# ---- coil of rope behind it
f=frame(hb,-2.12,by-.095,.016,.12); lo=[]
for k in range(4):
    t=np.linspace(0,2*np.pi,22,endpoint=False); rx=.040+.0035*k%.007+.003*rnd.rand(); ry=.068+.006*rnd.rand(); path=np.c_[np.cos(t)*rx+.004*rnd.randn(),np.sin(t)*ry+.004*rnd.randn(),.0085*((k%2)*1.0)+.0085*(k//2)+.0025*np.sin(t*2+k)]; lo.append(tube(path,.0056,6,closed=True))
add('belt','rope',put(join(*lo),f),'hip_r')
t=np.linspace(-.6,.6,8); 
for k in range(4): 
    a_=np.linspace(0,2*np.pi,14,endpoint=False); path=np.c_[np.cos(a_)*.030-.002,.010*k-.020+.004*np.sin(a_),np.sin(a_)*.0190+.008]; add('belt','rope',put(tube(path,.0050,6,closed=True),f),'hip_r')
add('belt','leather',put(place(rbox((.012,.060,.030),.003,3),(0,.070,.004),(1,0,0),(0,1,0)),f),'hip_r')
# ---- satchel on the left hip, strap from the right shoulder
f=frame(hb,1.72,.905,.020,-.05); b,fl,st,tg=pouch(.200,.170,.052,12)
for p,m in ((b,'leather3'),(fl,'leather3')): add('satchel',m,put(p,f),'hip_l')
for sx in (-.055,.055):
    q=dict(st,v=st['v']+[sx,0,0]); add('satchel','leather',put(q,f),'hip_l'); add('satchel','iron',put(dict(buckle(.017,.021,.0016),v=buckle(.017,.021,.0016)['v']+tg+[sx,.004,.0]),f),'hip_l')
import json; pickle_=dict(f=[x.tolist() for x in f])
# strap: a taut loop round the trunk on a tilted plane (right shoulder -> left hip)
allp=np.vstack([sh[(np.abs(sh[:,0])<.25)&(sh[:,1]>.93)],bd[(np.abs(bd[:,0])<.21)&(bd[:,1]>.93)&(bd[:,1]<1.55)],hb.P(np.linspace(0,6.28,90),by,.007)])
A=f[0]+f[2]*.075+f[3]*.02; B_=np.array([-.118,1.490,-.062])   # bag, right shoulder top
ax=nrm(B_-A); sd=nrm(np.cross([0,0,1.],ax)); nz=nrm(np.cross(ax,sd))  # strap plane holds ax and nz (roughly front/back)
rel=allp-A; near=np.abs(rel@sd)<.022; pl=np.c_[rel[near]@ax,rel[near]@nz]; L_=np.linalg.norm(B_-A)
from scipy.spatial import ConvexHull
def side(sg):
    q=pl[(pl[:,1]*sg>-.02)&(pl[:,0]>-.0)&(pl[:,0]<L_+.03)]; q=np.vstack([q,[0,0],[L_,0]]); h=q[ConvexHull(q).vertices]; s=np.linspace(0,L_,40); 
    out=[]
    for x in s:
        z=[]
        for i in range(len(h)):
            a_,b_=h[i],h[(i+1)%len(h)]
            if (a_[0]-x)*(b_[0]-x)<=0 and abs(a_[0]-b_[0])>1e-9: z.append(a_[1]+(b_[1]-a_[1])*(x-a_[0])/(b_[0]-a_[0]))
        out.append(max(np.array(z)*sg)*sg if z else 0)
    return s,np.array(out)
s,zb=side(-1)
allq=co['v'][np.abs(co['v'][:,0])<.23]; rq=allq-A; nq=(np.abs(rq@sd)<.022)&(rq@nz>.0); pl=np.vstack([pl,np.c_[rq[nq]@ax,rq[nq]@nz]]); s,zf=side(1)
cl=np.vstack([np.c_[s,zf+.004],np.c_[s[::-1],zb[::-1]-.004]])
d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.vstack([cl,cl[:1]]),axis=0),axis=1))]; t=np.linspace(0,d[-1],80,endpoint=False); cl2=np.vstack([cl,cl[:1]]); C=np.c_[np.interp(t,d,cl2[:,0]),np.interp(t,d,cl2[:,1])]
for _ in range(2): C=(np.roll(C,1,0)+2*C+np.roll(C,-1,0))/4
T_=nrm(np.roll(C,-1,0)-np.roll(C,1,0)); on=np.c_[T_[:,1],-T_[:,0]]; on*=np.sign((on*(C-C.mean(0))).sum(1))[:,None]
W3=A+C[:,:1]*ax+C[:,1:]*nz; O3=on[:,:1]*ax+on[:,1:]*nz; add('satchel','leather',sweep(W3,O3,np.broadcast_to(sd,W3.shape),rrect(.034,.0042),True),'strap')
k=np.argmin(np.linalg.norm(W3-[-.02,1.30,.15],axis=1)); tt=nrm(W3[(k+1)%80]-W3[k-1]); bk=place(buckle(.040,.046,.0032),W3[k]+O3[k]*.0065,tt,sd,O3[k]*np.sign(np.dot(np.cross(tt,sd),O3[k])) ) ; add('satchel','iron',bk,'strap')
# ---- brooch on the cowl
cv,cq=co['v'],co['q']; cc=cv[cq].mean(1); cn=nrm(np.cross(cv[cq[:,2]]-cv[cq[:,0]],cv[cq[:,3]]-cv[cq[:,1]])); k=np.argmin(np.linalg.norm((cc-[.052,1.415,.12])*[1,1,.15],axis=1)); nr=np.linalg.norm(cc-cc[k],axis=1)<.03; o=nrm(cn[nr].mean(0)); o=o if o[2]>0 else -o; top=((cc[nr]-cc[k])@o).max()
c=cc[k]+o*(top+.001); X=nrm(np.cross(UPV,o)); Y=np.cross(o,X); t=np.linspace(0,2*np.pi,30,endpoint=False); path=np.c_[np.cos(t)*.024,np.sin(t)*.024,.002+0*t]; oo,uu=frames(path,np.array([0,0,1.]),True); br=[sweep(path,oo,uu,circ(.0058,8,.0036),True)]
br.append(tube(np.c_[np.linspace(-.034,.034,9),np.linspace(.016,-.016,9),.006+.003*np.sin(np.linspace(0,np.pi,9))],.0020,6)); br.append(dict(dome(.0052,.0042),v=dome(.0052,.0042)['v']+[.0235*np.cos(-.45),.0235*np.sin(-.45),.004])); br.append(dict(dome(.0052,.0042),v=dome(.0052,.0042)['v']+[-.0235*np.cos(-.45),-.0235*np.sin(-.45),.004]))
for z in (1.2,2.0,4.3,5.1): br.append(dict(dome(.0030,.0026,8,2),v=dome(.0030,.0026,8,2)['v']+[.024*np.cos(z),.024*np.sin(z),.0052]))
brooch=join(*br); add('cloak','bronze',dict(brooch,v=c+brooch['v']@np.stack([X,Y,o])),'spine_03')
# ---- rolled sleeves: a thick roll of linen round each upper arm at the shirt's sleeve end
for sg in (1,-1):
    E=np.array([.32,1.198,-.057])*[sg,1,1]; S=np.array([.192,1.441,-.065])*[sg,1,1]; ax=nrm(E-S); m=(sh[:,0]*sg>.235)&(sh[:,1]>1.16); v=sh[m]; tt=(v-S)@ax; tend=np.percentile(tt,99.5); X=nrm(np.cross(ax,[0,0,1.])); Y=np.cross(ax,X); n=40; a=np.linspace(0,2*np.pi,n,endpoint=False)
    near=(tt>tend-.045); w=v[near]-S-tt[near][:,None]*ax; ang=np.arctan2(w@Y,w@X); rr=np.linalg.norm(w,axis=1); ad=lambda x:np.abs((ang-x+np.pi)%(2*np.pi)-np.pi); R=np.array([np.percentile(rr[ad(x)<=max(.25,np.sort(ad(x))[4])],92) for x in a]); 
    for _ in range(4): R=(np.roll(R,1)+2*R+np.roll(R,-1))/4
    d=np.cos(a)[:,None]*X+np.sin(a)[:,None]*Y; tc=tend-.012; path=S+ax*(tc+.004*np.sin(a*2+1))[:,None]+d*(R+.0005)[:,None]
    m_=12; t=np.linspace(0,2*np.pi,m_,endpoint=False); prof=np.zeros((n,m_,2))
    for i,x in enumerate(a):
        b=1+.10*np.sin(x*5+1.3)+.07*np.sin(x*9+.2); rip=1+.06*np.sin(t*4+3*np.sin(x*2)+x*2)*(np.sin(t)>-.2); prof[i]=np.c_[np.cos(t)*.024*rip*(1+.08*np.sin(x*3)),(np.sin(t)*.0105*b*rip+.0045)]
    add('shirt','linen',sweep(path,d,np.broadcast_to(ax,path.shape),prof,True),'arm'); print('sleeve end',round(tend,3),'r',R.min().round(3),R.max().round(3))
if __name__=='__main__':
    out={}; 
    for i,(pc,mt,p,w) in enumerate(parts): out[f'{i}|{pc}|{mt}|{w}|v']=p['v']; out[f'{i}|{pc}|{mt}|{w}|q']=p['q']; out[f'{i}|{pc}|{mt}|{w}|g']=p['g']; out.update({f'{i}|{pc}|{mt}|{w}|top':p['top']} if 'top' in p else {})
    np.savez('kit1.npz',**out); T={}
    for pc,mt,p,w in parts: T[pc]=T.get(pc,0)+2*len(p['q'])
    print(T,len(parts))
    cat={}
    for pc,mt,p,w in parts: cat.setdefault(mt,[]).append(p)
    for mt,ps in cat.items():
        j=join(*ps); q=j['q']; np.savez(f'kv_{mt}.npz',v=j['v'],t=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]))
