"""The body's skin to match the new head: hands get the room the old head had; colour, relief and shine painted anew.
-> body2.pkl (bare pieces with new picture places, the neck cut to meet the head) + tex/martial_skin_*.png"""
import os,sys; os.chdir('../work'); sys.path.insert(0,'.')
import numpy as np,json,pickle,cv2; from PIL import Image
import contextlib,io
with contextlib.redirect_stdout(io.StringIO()): from final import *
from rigdef import UJ as JO
from headshape import sst
nrm=lambda x:x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-12)
from concurrent.futures import ThreadPoolExecutor
from numba import njit
H_='../human_dec29/'; J=json.load(open('bundle.json')); B=open('bundle.bin','rb').read(); g=lambda r:np.frombuffer(B,{'f':'<f4','i':'<i4'}[r[2]],r[1],r[0])
YCc=lambda p:1.519-.15*(p[:,2]-.04); R=2048
R4=lambda r:g(r).reshape(-1,4)
PC={}
for p in J['pieces']:
    if p['piece'].startswith('bare_') and p['set']=='skin': PC[p['piece']]=dict(v=g(p['v']).reshape(-1,3).astype(float),n=g(p['n']).reshape(-1,3).astype(float),uv=g(p['uv']).reshape(-1,2).astype(float),t=g(p['t']).reshape(-1,3)[:,::-1].copy(),b=R4(p['b']).copy(),w=R4(p['w']).astype(float))
on=PC['bare_neck']; print('neck moved by the style pass mm',cKDTree(vr1).query(on['v'])[0].max()*1000)
# ---- the neck: up to the tilted cut, a little overlap tucked under the head's rim
s=HVs[:,1]-YCc(HVs); m=((sec=='neck')|((sec=='head')&(s[T].min(1)<.0015)))&(s[T].min(1)<.0015); u,inv=np.unique(T[m],return_inverse=True); push=.0009*sst(0,.004,s[u]); i4=np.argsort(-Wb[u],1)[:,:4]; w4=np.take_along_axis(Wb[u],i4,1); w4/=w4.sum(1,keepdims=True); nr_=rotn(Nb0:=normals(HVs,T0)[u],Wb[u],BM,True)
PC['bare_neck']=dict(v=vr1[u]-nr_*push[:,None],n=nr_,t=inv.reshape(-1,3),b=i4,w=w4,uv=np.c_[(np.arctan2(HVs[u][:,0],HVs[u][:,2]+.03)/(2*np.pi)+.5),(HVs[u][:,1]-1.44)/.12],s=HVs[u]); q=PC['bare_neck']; print('neck triangles',m.sum())
# the wrap at the nape: split where a triangle spans it
tu=q['uv'][q['t']]; bad=np.ptp(tu[...,0],1)>.5; q['t']=q['t'].copy()
new={}; ex={k:[q[k]] for k in('v','n','b','w','uv','s')}
for f in np.where(bad)[0]:
    for c in range(3):
        k=int(q['t'][f,c])
        if q['uv'][k,0]<.5:
            if k not in new: new[k]=len(q['v'])+len(new); [ex[a].append(q[a][k:k+1]+(np.array([[1.,0]]) if a=='uv' else 0)) for a in ex]
            q['t'][f,c]=new[k]
for a in ex: q[a]=np.vstack(ex[a])
# ---- where things go in the picture (pixels of 2048, y down)
x0,y0=0,0
def place(uv):   # old place -> new place
    o=uv*R; n=o.copy(); hit=np.zeros(len(o),bool)
    for (cx,cy,sz),(nx,ny,ns) in OLD: k=(o[:,0]>=cx-1)&(o[:,0]<=cx+sz+1)&(o[:,1]>=cy-1)&(o[:,1]<=cy+sz+1)&~hit; n[k]=(o[k]-[cx,cy])/sz*ns+[nx,ny]; hit|=k
    return n/R
# tiles in the bundle are flipped in y: (x, 2048-y-size, size)
hands=PC['bare_hands']; lo,hi=hands['uv'].min(0)*R,hands['uv'].max(0)*R; tl=[(TILE[k][0],R-TILE[k][1]-TILE[k][2],TILE[k][2]) for k in TILE]; use={}
for k,p in PC.items():
    if k=='bare_neck': continue
    c=p['uv'][p['t']].mean(1)*R; use[k]=sorted({i for i,(x,y,z) in enumerate(tl) if ((c[:,0]>x)&(c[:,0]<x+z)&(c[:,1]>y)&(c[:,1]<y+z)).sum()>5})
print(use); print([tl[i] for i in use['bare_hands']])
import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
for k,p in PC.items(): p['old']=p['uv'].copy()
P_=hands; ku,iu=np.unique(np.round(P_['uv']*20000),axis=0,return_inverse=True); iu=iu.ravel(); tt=iu[P_['t']]; nc,l=cc(sp.coo_matrix((np.ones(tt.size),(tt.ravel(),np.roll(tt,1,1).ravel())),(len(ku),)*2),False); l=l[iu]; sizes=[(np.ptp(P_['uv'][l==i],0).prod(),i) for i in range(nc)]; sizes.sort(reverse=True); print('hand islands',[(round(float(x),4),i) for x,i in sizes]); X0=[0,840]
for k,(_,i) in enumerate(sizes[:2]):
    m_=l==i; lo=P_['uv'][m_].min(0); z_=np.ptp(P_['uv'][m_],0)*R; f=min(820/z_[0],1004/z_[1]); print('hand grows',f); P_['uv'][m_]=((P_['uv'][m_]-lo)*R*f+[X0[k]+10,1034])/R
q['old']=None; q['uv']=np.c_[1690+np.clip(q['uv'][:,0],0,1.2)/1.2*350,2038-np.clip(q['uv'][:,1],0,1.05)/1.05*1000]/R
hw_=PC['bare_wrists']; print('wrist tiles share the hand tile:',set(use['bare_wrists'])&set(use['bare_hands']))
# ---- rounder hands: every triangle becomes four, new points bulge out along the normals; old points stay (grips, cuffs)
def rounder(p,k=.72):
    v,n,t=p['v'],nrm(p['n']),p['t']; e=np.sort(np.vstack([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1); ue,ie=np.unique(e,axis=0,return_inverse=True); ie=ie.ravel(); a,b=ue.T
    m=(v[a]+v[b])/2; d=(((v[a]-m)*n[a]).sum(1,keepdims=True)*n[a]+((v[b]-m)*n[b]).sum(1,keepdims=True)*n[b])/2
    key=np.unique(np.round(v*1e5),axis=0,return_inverse=True)[1].ravel(); ek=np.sort(np.c_[key[a],key[b]],1); full=np.sort(np.vstack([key[t[:,[0,1]]],key[t[:,[1,2]]],key[t[:,[2,0]]]]),1); uk,cn=np.unique(full,axis=0,return_counts=True); from_={tuple(x):c for x,c in zip(uk,cn)}; inner=np.array([from_[tuple(x)]>1 for x in ek])
    q=dict(p); L=len(v); M=ie.reshape(3,-1)+L; q['v']=np.vstack([v,m+d*k*inner[:,None]]); q['n']=np.vstack([n,nrm(n[a]+n[b])])
    for c in('uv','old'): q[c]=np.vstack([p[c],(p[c][a]+p[c][b])/2])
    W=np.zeros((L,max(p['b'].max()+1,1))); np.add.at(W,(np.arange(L)[:,None],p['b']),p['w']); W=(W[a]+W[b])/2; i=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,i,1); q['b']=np.vstack([p['b'],i]).astype(np.int32); q['w']=np.vstack([p['w'],w/w.sum(1,keepdims=True)])
    A,B_,C=M; q['t']=np.vstack([np.c_[t[:,0],A,C],np.c_[t[:,1],B_,A],np.c_[t[:,2],C,B_],np.c_[A,B_,C]]); return q
PC['bare_hands']=rounder(PC['bare_hands']); print('hands now',len(PC['bare_hands']['t']))
pickle.dump(PC,open(H_+'body2.pkl','wb'))
# ---- picture
@njit(cache=True)
def rast(P,A,out,ok):
    for i in range(len(P)):
        a,b,c=P[i,0],P[i,1],P[i,2]; d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(d)<1e-9: continue
        for y in range(max(int(min(a[1],b[1],c[1]))-1,0),min(int(max(a[1],b[1],c[1]))+2,out.shape[0])):
            for x in range(max(int(min(a[0],b[0],c[0]))-1,0),min(int(max(a[0],b[0],c[0]))+2,out.shape[1])):
                X=x+.5;Y=y+.5; w1=((X-a[0])*(c[1]-a[1])-(Y-a[1])*(c[0]-a[0]))/d; w2=((b[0]-a[0])*(Y-a[1])-(b[1]-a[1])*(X-a[0]))/d; w0=1-w1-w2
                if w0>=-.01 and w1>=-.01 and w2>=-.01:
                    ok[y,x]=1
                    for k in range(out.shape[2]): out[y,x,k]=w0*A[i,0,k]+w1*A[i,1,k]+w2*A[i,2,k]
O=np.zeros((R,R,13)); ok=np.zeros((R,R),np.uint8)
KV=cKDTree(vr1); 
for k,p in PC.items():
    vs=p['s'] if 's' in p else (p['v'] if k=='bare_hands' else HVs[KV.query(p['v'])[1]]); old=p['old'] if p['old'] is not None else np.full((len(vs),2),-1.); t=p['t']; P=p['uv'][t]*R; e1,e2=P[:,1]-P[:,0],P[:,2]-P[:,0]; V=p['v'][t]; d1,d2=V[:,1]-V[:,0],V[:,2]-V[:,0]; de=e1[:,0]*e2[:,1]-e1[:,1]*e2[:,0]; de=np.where(np.abs(de)<1e-9,1e-9,de); mm=np.sqrt(np.linalg.norm(np.cross(d1,d2),axis=1)/np.abs(de))*1000
    side=np.sign(vs[t][:,:,0].mean(1)); keep=(side>0)|(k=='bare_neck')|(k in('bare_chest',)); A=np.concatenate([vs[t],p['n'][t],old[t],np.repeat(mm[:,None,None],3,1),np.full((len(t),3,1),k=='bare_hands')*1.,np.full((len(t),3,1),k=='bare_neck')*1.,np.zeros((len(t),3,2))],2)
    rast(P[keep],A[keep],O,ok); rest=~keep
    if rest.any(): 
        o2=np.zeros_like(O); k2=np.zeros_like(ok); rast(P[rest],A[rest],o2,k2); f=(k2>0)&(ok==0); O[f]=o2[f]; O[f,0]*=-1; ok[f]=1
from scipy.ndimage import distance_transform_edt as edt
i=edt(ok==0,return_distances=False,return_indices=True); O=O[i[0],i[1]].astype(np.float32); p=O[...,:3]; N3=O[...,3:6]; old=O[...,6:8]; mm=np.clip(O[...,8],.05,3); hand=O[...,9]; neck=O[...,10]
G=lambda a,s_:cv2.GaussianBlur(a.astype(np.float32),(0,0),s_)
nm=(np.load('bk_skin_n.npy').astype(np.float32)); a0=np.load('bk_skin_a.npy').astype(np.float32); a0=a0[...,0] if a0.ndim>2 else a0
mx,my=(old[...,0]*R-.5).astype(np.float32),(old[...,1]*R-.5).astype(np.float32); base=cv2.remap(G(nm,.6),mx,my,cv2.INTER_CUBIC)*2-1; ao=cv2.remap(G(a0,.7),mx,my,cv2.INTER_CUBIC); no=old[...,0]<0; base[no]=[0,0,1]; ao[no]=1.; ao=np.clip(ao,0,1)
def nz(f,seed):   # noise in space, f per metre
    r=np.random.default_rng(seed); L=r.random((32,32,32)).astype(np.float32); from scipy.ndimage import map_coordinates as mc; return mc(L,((p.reshape(-1,3)*f+seed*3.7)%32).T,order=1,mode='grid-wrap').reshape(R,R)*2-1
with ThreadPoolExecutor(6) as exr: n6,n20,n60,n180,n500,v1=list(exr.map(lambda a:nz(*a),[(9,1),(28,2),(75,3),(210,4),(620,5),(42,6)]))
AVG=np.array([.585,.318,.226],np.float32); c=np.broadcast_to(AVG,(R,R,3)).copy(); 
def tone(w,mul):
    global c
    c=c*(1+(np.array(mul,np.float32)-1)*np.clip(w,0,1.5)[...,None])
nearn=np.where(neck>0,np.clip((p[...,1]-1.47)/.04,0,1),0); live=1-nearn
tone(np.abs(n6*.6+n20*.4)*live,(1.02,.90,.88)); tone(np.clip(n60*.6+n180*.4,0,1)*live,(.95,.90,.88)); tone(np.clip(n20*n60*1.8-.35,0,1)*.6*live,(1.05,.80,.78)); tone(np.clip(n180*n500-.35,0,1)*live,(.80,.66,.58)); tone(1-ao,(.80,.52,.46))
ax=np.abs(p[...,0]); h=np.zeros((R,R),np.float32); arm=(ax>.27)&(p[...,1]>.7)&(p[...,1]<1.2)
pp=p.copy(); pp[...,0]=ax; hi_=(hand>0)
# hand axes: the back of the hand
bones={n:JO[n] for n in JO if n.endswith('_l')}; mc_=np.array([bones[f'{f}_01_l'] for f in('index','middle','ring','pinky')]); wr=bones['hand_l']; along=(mc_.mean(0)-wr); along/=np.linalg.norm(along); across=mc_[3]-mc_[0]; across/=np.linalg.norm(across); back=np.cross(along,across); back/=np.linalg.norm(back)
yy,xx=np.where(hi_); ph=pp[yy,xx]; nh=nrm(N3[yy,xx]).astype(float); 
# which way is the back: nails' side = away from where the thumb and palm bulge; test by the thumb tip
back=back if back[1]>0 else -back
db=np.clip(nh@back,-1,1); red=np.zeros(len(ph)); hh=np.zeros(len(ph)); nail=np.zeros(len(ph)); pal=sst(.1,-.5,db)
for f in('thumb','index','middle','ring','pinky'):
    js=[bones[f'{f}_0{k}_l'] for k in(1,2,3)]+[bones[f'{f}_04_leaf_l']]
    if f!='thumb': fb=back-0
    else: fb=None
    d3=js[3]-js[2]; L3=np.linalg.norm(d3); d3/=L3; segd=np.linalg.norm(np.cross(ph-js[2],d3),axis=1); al=(ph-js[2])@d3
    if fb is None: tp=pp[1602,58].astype(float); fb=nrm(N3[1602,58].astype(float)); fb[0]*=np.sign(p[1602,58,0]); print('thumb nail at',((tp-js[2])@d3)/L3,np.linalg.norm(tp-js[2]-((tp-js[2])@d3)*d3))
    fb=fb-(fb@d3)*d3; fb/=np.linalg.norm(fb); sd=np.cross(d3,fb); rad=segd<.013; dor=nh@fb; X=(ph-js[2])@sd-(0 if f!='thumb' else (tp-js[2])@sd)
    zf=(al-(L3*.72 if f!='thumb' else (tp-js[2])@d3))/(L3*.42); wn=.0052 if f!='pinky' else .0042; wn=.0066 if f=='thumb' else wn; e=np.maximum(np.abs(X)/wn,np.abs(zf)); nl=sst(1.08,.94,(np.abs(X/wn)**3.2+np.abs(zf)**3.2)**(1/3.2))*(dor>.15)*rad; nail=np.maximum(nail,nl); rim=np.exp(-(((np.abs(X/wn)**3.2+np.abs(zf)**3.2)**(1/3.2)-1.06)/.07)**2)*(dor>.1)*rad; hh+=.16*nl-.14*rim; red+=.35*rim
    for k,amp,w_ in((0,.9,.011),(1,1.,.0075),(2,.8,.0055)):
        if f=='thumb' and k==0: continue
        dj=nrm((js[k+1]-js[max(k-1,0)] if k else js[1]-js[0])[None])[0]; r_=np.linalg.norm(ph-js[k],axis=1); al=(ph-js[k])@dj; kk=np.exp(-(r_/(w_*1.45))**2)*np.clip(nh@fb*1.3,0,1); red+=amp*kk; lines=np.cos(al/ (.0011 if k else .0016)*np.pi+np.sin((ph@np.cross(dj,fb))*700)*1.1); hh+=(-.055*(lines>.35)*(np.abs(lines)))*np.exp(-(al/(w_*.62))**2)*(r_<w_*2)*np.clip(nh@fb*1.5,0,1)
        # creases on the inside
        if k: hh-=.13*np.exp(-((al)/.0006)**2)*(r_<.014)*np.clip(-(nh@fb)*1.5,0,1)+.08*np.exp(-((al-.0022)/.0005)**2)*(r_<.014)*np.clip(-(nh@fb)*1.5,0,1)
print('back',back,'nail px',(nail>.5).sum(),'red',red.max())
# tendons and veins on the back of the hand
for k,f in enumerate(('index','middle','ring','pinky')):
    a_,b_=wr+(mc_[k]-mc_.mean(0))*.35,mc_[k]; ab=b_-a_; t=np.clip(((ph-a_)@ab)/(ab@ab),0,1); dq=np.linalg.norm((ph-a_-t[:,None]*ab)-((ph-a_-t[:,None]*ab)@back)[:,None]*back,axis=1); hh+=.22*np.exp(-(dq/.0019)**2)*sst(.15,.5,t)*sst(1,.85,t)*np.clip(db*1.4,0,1)
q2=np.stack([ph@across,ph@along],1); vn_=np.abs(np.sin(q2[:,0]*150+1.5*np.sin(q2[:,1]*55+1)+1.1*np.sin(q2[:,1]*95+q2[:,0]*170)+.6*np.sin(q2[:,1]*230))); vein=np.exp(-(vn_/.15)**2)*(.35+.65*(np.sin(q2[:,1]*110+q2[:,0]*140)>-.2))*np.clip(db*1.5-.2,0,1)*sst(.0,.02,(ph-wr)@along)*sst(.085,.06,(ph-wr)@along); hh+=.15*vein
F_=np.zeros((R,R),np.float32); H2=F_.copy(); Rd=F_.copy(); Nl=F_.copy(); Vn=F_.copy(); Pl=F_.copy(); H2[yy,xx]=hh; Rd[yy,xx]=red; Nl[yy,xx]=nail; Vn[yy,xx]=vein; Pl[yy,xx]=pal
fade_=np.zeros((R,R),np.float32); fade_[yy,xx]=sst(-.004,.040,(ph-wr)@along); fade_=fade_[i[0],i[1]]*hand
def ext(a): return a[i[0],i[1]]
H2,Rd,Nl,Vn,Pl=[ext(a) for a in(H2,Rd,Nl,Vn,Pl)]
tone(Rd*1.25,(1.0,.80,.79)); tone(G(Vn,1.5)*.6,(.86,.96,1.0)); tone(Pl*.8,(1.06,.90,.92)); nc=np.array([.60,.375,.305],np.float32); c=c*(1-Nl[...,None]*.75)+nc*Nl[...,None]*.75
va=np.exp(-(np.abs(np.sin(p[...,1]*34+2.2*np.sin(ax*60)+3*v1))/.13)**2)*arm*0.5; tone(va,(.88,.97,1.0)); h+=va*.10
tone(fade_,(.93,.89,.87)); tone(np.clip(-H2*7,0,1),(.80,.62,.58)); h+=1.5*G(H2,.8)
# the fine net of lines all over the back of a hand, and its uneven colour
wx=p@np.array([900.,300,500])+2.2*n180+1.5*n60; wy=p@np.array([-350.,250,1000])+2.2*n180-1.5*n60; net=np.minimum(np.abs(np.sin(wx*1.6)),np.abs(np.sin(wy*1.6))); h-=.050*np.exp(-(net/.20)**2)*fade_*(1-Nl)*(1-.5*Pl); tone(np.clip(n60*.7+n180*.6,0,1)*fade_,(.96,.82,.80)); tone(np.clip(-n60*.7-n20*.4,0,1)*fade_,(.93,.95,.93)); h+=.018*n500+.010*n180
hx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)/8/mm; hy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)/8/mm; k_=np.where(ok>0,1,0); nn=np.stack([base[...,0]*.85-hx,base[...,1]*.85+hy,np.maximum(base[...,2],.3)],-1); nn/=np.linalg.norm(nn,axis=2,keepdims=True)
ro=.60+.05*n60+.04*n180-.03*Rd+.04*nearn; ro=ro*(1-Nl)+.34*Nl; ro+=.04*Pl; thin=np.clip(hand*.18+Nl*.2,0,1)
srgb=lambda c:np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-6)**(1/2.4)-.055); P8=lambda a:(np.clip(a,0,1)*255+.5).astype(np.uint8)
Image.fromarray(P8(srgb(c))).save(H_+'tex/martial_skin_albedo.png'); Image.fromarray(P8(nn*.5+.5)).save(H_+'tex/martial_skin_normal.png'); Image.fromarray(np.dstack([P8(ao),P8(ro),P8(thin)])).save(H_+'tex/martial_skin_orm.png')
Image.fromarray(np.hstack([P8(srgb(c))[1024:,::1],P8(nn*.5+.5)[1024:]])[::2,::2]).save(H_+'shots/hands_tex.png')
