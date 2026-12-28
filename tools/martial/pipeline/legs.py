"""Boots, leg wraps and bracers, built round the body in its rest pose so they line up with the game's armor."""
from geo import *
from sdf import *
from scipy.ndimage import distance_transform_edt, gaussian_filter
b=np.load('body0.npz'); vr=b['vr'].astype(float); T0=tris(b['li'],b['ls'],b['lt']); W=b['W']
parts=[]
def add(pc,m,p,w): parts.append((pc,m,p,w))
def mir(p): return dict(p,v=p['v']*[-1,1,1],q=p['q'][:,::-1]) if 'q' in p else dict(p,v=p['v']*[-1,1,1],t=p['t'][:,::-1])
def both(pc,m,p,w):
    add(pc,m,p,w+'_l'); add(pc,m,mir(p),w+'_r')
L=vr[:,0]>0
# ---- boot: the foot closed over (toes joined), leather offset, creases at the ankle, thick turned sole
class M(MeshSDF): pass
tl=T0[L[T0].all(1)]; S=M(vr,tl); h=.0032; lo=np.array([.02,-.02,-.13]); hi=np.array([.215,.235,.245]); p,shp=grid(lo,hi,h); d=S(p).reshape(shp)
r1=.020; out=distance_transform_edt(d>r1)*h; ins=distance_transform_edt(d<=r1)*h; g=out-ins   # dilate ...
f=-(distance_transform_edt(g<=-r1)*h-distance_transform_edt(g>-r1)*h)                          # ... then erode: closes the toes
f=np.where(True,np.minimum(f,d),f); f=gaussian_filter(f,1.6)
P3=p.reshape(shp+(3,)); y=P3[...,1]; z=P3[...,2]; x=P3[...,0]
zb=.113
crease=.0028*np.sin((y-.10)*300+(z*70))*np.exp(-((y-.112)/.035)**2-((z-.035)/.075)**2)+.0016*np.sin((z-.10)*330+y*160)*np.exp(-((z-.125)/.030)**2)*sst(.03,.06,y)
up=f-(.0085+.004*sst(.13,.20,y)*0)+crease
up=np.maximum(up,-(y-.004)); up=np.maximum(up,y-.178)
# toe cap seam and side seam: raised welts
sole=np.maximum(f-.0145,np.maximum(y-.0125,-(y+.0135))); hl=np.maximum(f-.0135,np.maximum(np.maximum(y-.0125,-(y+.0215)),z+.012))
v,t,_,_=marching_cubes(up,0,spacing=(h,)*3); v+=lo; boot=dict(v=relax(v,t,2,.3),t=t); v,t,_,_=marching_cubes(gaussian_filter(np.minimum(sole,hl),1.0),0,spacing=(h,)*3); v+=lo; sol=dict(v=v,t=t)
print('boot',boot['v'].min(0).round(3),boot['v'].max(0).round(3),len(boot['t']),'sole',sol['v'].min(0).round(3),len(sol['t']))
np.savez('boot1.npz',**boot); np.savez('sole1.npz',**sol)
# ---- shin tube helper: section outline by height
calf=np.array([.089,.532,0]); ank=np.array([.089,.104,0]); 
lg=(L)&(vr[:,1]<.55)&(vr[:,1]>.05)&(vr[:,0]<.2)
def section(v,ys,na=48,cx=None,cz=None):
    C=[];R=[]
    for yy in ys:
        m=np.abs(v[:,1]-yy)<.014; q=v[m]; c=np.array([(q[:,0].max()+q[:,0].min())/2,(q[:,2].max()+q[:,2].min())/2]); H_=Hull(q-[0,0,0],0,c[0],c[1],na); C.append(c); R.append(H_.r)
    return np.array(C),np.array(R)
ys=np.linspace(.145,.43,40); sk=vr[lg&~((vr[:,1]<.13)&(vr[:,2]>.05))]; C,R=section(sk,ys)
C=gaussian_filter(C,(2,0)); from scipy.ndimage import maximum_filter
R=gaussian_filter(maximum_filter(R,(5,3),mode=('nearest','wrap')),(1.5,1.2),mode=('nearest','wrap'))+.0008
na=48; a=np.linspace(0,2*np.pi,na,endpoint=False)
def shin(a_,y_,off): 
    fy=np.interp(y_,ys,np.arange(len(ys))); i=np.clip(np.floor(fy).astype(int),0,len(ys)-2); u=fy-i; fa=np.mod(a_,2*np.pi)/(2*np.pi)*na; j=np.floor(fa).astype(int)%na; w=fa-np.floor(fa); g=lambda i_:R[i_,j]*(1-w)+R[i_,(j+1)%na]*w
    r=g(i)*(1-u)+g(i+1)*u+off; c=C[i]*(1-u)[...,None]+C[i+1]*u[...,None]; return np.stack([c[...,0]+np.sin(a_)*r,y_,c[...,1]+np.cos(a_)*r],-1)
# leg wraps: wool strips wound upwards, each turn lying over the last
def wraps(NA,NY,y0,y1,pitch,step,seed=2):
    A,Y=np.meshgrid(np.linspace(0,2*np.pi,NA+1),np.linspace(y0,y1,NY)); ph=(Y-y0-pitch*A/(2*np.pi)+.004*np.sin(A*2+Y*40)+.003*np.sin(A*3+1))/pitch; s=ph-np.floor(ph); k=np.floor(ph)+A/(2*np.pi)   # the strip number runs on across the seam
    o=.0035+step*(1-s)**.7*0+step*np.where(s<.06,s/.06,1-.75*(s-.06)/.94)+.0010*np.sin(A*7+k*2.1+Y*90)*np.exp(-((s-.25)/.25)**2)+.0007*np.sin(A*17+k*5+Y*240)
    o=o*np.clip((Y-y0)/.004,0.2,1)*np.clip((y1-Y)/.004,0.2,1); return A,Y,o
A,Y,o=wraps(160,170,.150,.412,.050,.0052); P=shin(A,Y,o); wrap=dict(v=P.reshape(-1,3),q=gridq(161,170,False,False),g=np.c_[(A*.055).ravel()+0*Y.ravel(),(Y-.05*A/6.283).ravel()])
def outw(p):
    v,q=p['v'],p['q']; n=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]]); c=v[q].mean(1)-[v[:,0].mean(),0,v[:,2].mean()]; c[:,1]=0; return p if (n*c).sum()>0 else flip(p)
wrap=outw(wrap); A2,Y2,o2=wraps(30,30,.150,.412,.050,.0052); lowwrap=outw(dict(v=shin(A2,Y2,o2).reshape(-1,3),q=gridq(31,30,False,False),g=np.c_[(A2*.055).ravel(),(Y2-.05*A2/6.283).ravel()]))
both('boots','wrap',lowwrap,'calf')
np.savez('wrap_hi.npz',v=wrap['v'],t=np.vstack([wrap['q'][:,[0,1,2]],wrap['q'][:,[0,2,3]]]))
# thongs criss-crossed over the wraps, tied below the knee
def thong(sg,off,turns=2.0,y0=.190,y1=.392,ph=0,w=.0085,n=50):
    s=np.linspace(0,1,n); a_=ph+sg*turns*2*np.pi*s; y_=y0+(y1-y0)*s; p=shin(a_,y_,off); e=nrm(np.c_[np.sin(a_),0*s,np.cos(a_)]); o_,u_=frames(p,e); return sweep(p,o_,u_,rrect(w,.0030,.0010,1))
both('boots','leather',thong(1,.0076,ph=.0),'calf'); both('boots','leather',thong(-1,.0092,ph=.0),'calf')
def cuffring(y_,w,th,off,n=32,wob=.002):
    a_=np.linspace(0,2*np.pi,n,endpoint=False); yy=y_+wob*np.sin(a_*2+1); p=shin(a_,yy,off); return sweep(p,nrm(np.c_[np.sin(a_),0*a_,np.cos(a_)]),np.tile([0,1.,0],(n,1)),rrect(w,th,.0016),True)
both('boots','leather',cuffring(.392,.017,.0038,.0072),'calf')
e=shin(np.array([1.25]),np.array([.392]),.0112)[0]; oo=nrm(np.array([np.sin(1.25),0,np.cos(1.25)])); X=np.cross([0,1,0],oo)
from kit import buckle
both('boots','iron',place(buckle(.020,.025,.0020),e,X,[0,1,0],oo),'calf')
# turned-over boot top and an ankle strap with buckle
for y_,w,th,off,wob in ((.166,.040,.0050,.0085,.004),): both('boots','leather2',cuffring(y_,w,th,off,56,wob),'calf')
BV=boot['v']
def anklepath(n=40):
    # taut loop: over the instep, round the heel
    c=np.array([.089,.080,.010]); ax=nrm(np.array([0,.88,-.47])); u=nrm(np.cross(ax,[0,0,1.])); w=np.cross(ax,u); rel=BV-c; m=np.abs(rel@ax)<.010; q=np.c_[rel[m]@u,0*rel[m][:,0],rel[m]@w]; H_=Hull(q,.0004,q[:,0].mean(),q[:,2].mean(),120); a_=np.linspace(0,2*np.pi,n,endpoint=False); p=H_.P(a_); nn=H_.N(a_); f=lambda k:k[:,:1]*u+k[:,2:]*w; return c+f(p),f(nn),np.tile(ax,(n,1))
p,o_,u_=anklepath(); both('boots','leather',sweep(p,o_,u_,rrect(.018,.0040),True),'foot')
k=np.argmax(p[:,0]+p[:,2]*.5); t_=nrm(p[(k+1)%40]-p[k-1]); up_=u_[k]; both('boots','bronze',place(buckle(.022,.027,.0022),p[k]+o_[k]*.0062,t_,up_,o_[k]*1.0 if np.dot(np.cross(t_,up_),o_[k])>0 else -o_[k]*-1),'foot')
# ---- bracers, along the T-pose forearm (x axis)
fa=L&(vr[:,0]>.45)&(vr[:,0]<.76)&(vr[:,1]>1.3); q=vr[fa]; xs=np.linspace(.49,.705,30); C2=[];R2=[]
for xx in xs:
    m=np.abs(q[:,0]-xx)<.012; s_=q[m][:,[2,1]]; c=(s_.max(0)+s_.min(0))/2; H_=Hull(np.c_[s_[:,0],0*s_[:,0],s_[:,1]],0,c[0],c[1],48); C2.append(c); R2.append(H_.r)
C2=gaussian_filter(np.array(C2),(2,0)); R2=gaussian_filter(np.array(R2),(2,1.5),mode=('nearest','wrap'))
def arm(a_,x_,off):
    fx=np.interp(x_,xs,np.arange(30)); i=np.clip(np.floor(fx).astype(int),0,28); u=fx-i; f=np.mod(a_,2*np.pi)/(2*np.pi)*48; j=np.floor(f).astype(int)%48; w=f-np.floor(f); g=lambda i_:R2[i_,j]*(1-w)+R2[i_,(j+1)%48]*w; r=g(i)*(1-u)+g(i+1)*u+off; c=C2[i]*(1-u)[...,None]+C2[i+1]*u[...,None]
    return np.stack([x_,c[...,1]+np.cos(a_)*r,c[...,0]+np.sin(a_)*r],-1)
def edir(a_): return np.stack([0*a_,np.cos(a_),np.sin(a_)],-1)
# linen under-wrap showing at both ends
def armwrap(NA,NX):
    A_,X_=np.meshgrid(np.linspace(0,2*np.pi,NA+1),np.linspace(.500,.704,NX)); pitch=.030; ph=(X_+pitch*A_/6.283+.002*np.sin(A_*2))/pitch; s=ph-np.floor(ph); o=.0012+.0024*np.where(s<.08,s/.08,1-.7*(s-.08)/.92); o*=np.clip((X_-.5)/.003,.2,1)*np.clip((.704-X_)/.003,.2,1); return outarm(dict(v=arm(A_,X_,o).reshape(-1,3),q=gridq(NA+1,NX,False,False),g=np.c_[(A_*.035).ravel(),X_.ravel()]))
def outarm(p):
    v,q=p['v'],p['q']; n=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]]); c=v[q].mean(1)-[0,1.44,v[:,2].mean()]; c[:,0]=0; return p if (n*c).sum()>0 else flip(p)
both('bracers','linen',armwrap(24,16),'forearm')
# leather plate: wraps most of the way, open along the underside where it laces
gap=.20; a0=np.pi  # underside = -y
NU=26; prof_x=np.linspace(.520,.680,9); rows=[]
al=np.linspace(a0+gap,a0+2*np.pi-gap,NU)
def shell(off): 
    A_,X_=np.meshgrid(al,prof_x); X_=X_+.010*np.cos(A_)*np.where(X_>.6,.8,-1.0)*np.abs((X_-.6)/.08)**2; fl=.0030*np.abs((X_-.60)/.08)**3; return arm(A_,X_,off+fl)
o1=shell(.0082); o0=shell(.0040); n1=len(prof_x)
top=dict(v=o1.reshape(-1,3),q=gridq(NU,n1,False,False),g=np.stack(np.meshgrid(al*.036,prof_x),-1).reshape(-1,2)); top=outarm(top); 
def rim(A_,B_): v=np.concatenate([A_,B_]); m=len(A_); return dict(v=v,q=gridq(m,2,False,False),g=np.c_[np.tile(np.arange(m)*.005,2),np.repeat([0,.004],m)])
def fixrim(p,c): v,q=p['v'],p['q']; n=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]]); return p if (n@c).sum()>0 else flip(p)
rims=[fixrim(rim(o1[0],o0[0]),np.array([-1.,0,0])),fixrim(rim(o1[-1],o0[-1]),np.array([1.,0,0])),fixrim(rim(o1[:,0],o0[:,0]),np.array([0,0,-np.sign(edir(np.array([al[0]+.3]))[0][2])*1.])),fixrim(rim(o1[:,-1],o0[:,-1]),np.array([0,0,np.sign(edir(np.array([al[0]+.3]))[0][2])*1.]))]
both('bracers','leather2',join(top,*rims),'forearm')
# rolled edge cords and two straps with buckles
def aring(x_,w,th,off,mat,part=(0,2*np.pi),closed=True,n=30):
    a_=np.linspace(part[0],part[1],n,endpoint=not closed); fl=.0030*np.abs((x_-.60)/.08)**3; p=arm(a_,np.full(n,x_)+.010*np.cos(a_)*(.8 if x_>.6 else -1.)*np.abs((x_-.6)/.08)**2,off+fl); both('bracers',mat,sweep(p,edir(a_),np.tile([1.,0,0],(n,1)),rrect(w,th,.0012),closed),'forearm')
for x_ in (.5215,.6785): aring(x_,.0060,.0050,.0066,'leather',(a0+gap,a0+2*np.pi-gap),False,26)
for x_ in (.553,.645):
    aring(x_,.0150,.0034,.0080,'leather'); ab=.95; e=arm(np.array([ab]),np.array([x_]),.0132)[0]; o_=edir(np.array([ab]))[0]; both('bracers','bronze',place(buckle(.017,.021,.0018),e,np.cross([1.,0,0],o_),[1.,0,0],None) if np.dot(np.cross(np.cross([1.,0,0],o_),[1.,0,0]),o_)>0 else place(buckle(.017,.021,.0018),e,-np.cross([1.,0,0],o_),[1.,0,0],None),'forearm')
# lacing zigzag across the gap
kx=np.linspace(.534,.668,8); z_=[]
for i in range(8): z_.append((a0+(gap+.10)*(1 if i%2 else -1),kx[i]))
for sg in (1,-1):
    pts=np.array([(a0+(x-a0)*sg,y) for x,y in z_]); s=np.linspace(0,7,29); aa=np.interp(s,np.arange(8),pts[:,0]); xx=np.interp(s,np.arange(8),pts[:,1]); p=arm(aa,xx,.0092+(.0016 if sg>0 else 0)); both('bracers','rope',tube(p,.0019,4),'forearm')
if __name__=='__main__':
    # smooth outline of trousers cuffs stays below; save
    out={}
    for i,(pc,mt,p,w) in enumerate(parts):
        for k in 'vqg': out[f'{i}|{pc}|{mt}|{w}|{k}']=p[k]
        if 'top' in p: out[f'{i}|{pc}|{mt}|{w}|top']=p['top']
    np.savez('kit2.npz',**out); T={}
    for pc,mt,p,w in parts: T[pc]=T.get(pc,0)+2*len(p['q'])
    print(T,len(parts)); cat={}
    for pc,mt,p,w in parts: cat.setdefault(mt,[]).append(p)
    for mt,ps in cat.items():
        j=join(*ps); q=j['q']; np.savez(f'rv_{mt}.npz',v=j['v'],t=np.vstack([q[:,[0,1,2]],q[:,[0,2,3]]]))
    m=lambda f:np.savez('rv_'+f+'.npz',v=np.vstack([np.load(f+'1.npz')['v'],np.load(f+'1.npz')['v']*[-1,1,1]]),t=np.vstack([np.load(f+'1.npz')['t'],np.load(f+'1.npz')['t'][:,::-1]+len(np.load(f+'1.npz')['v'])]))
    m('boot'); m('sole'); np.savez('bodyrest.npz',vs=vr,li=b['li'],ls=b['ls'],lt=b['lt'])
