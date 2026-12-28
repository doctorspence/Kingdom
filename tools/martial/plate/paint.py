"""paints the war plate: worn dark steel, tarnished brass, leather, dirty cloth; and a small tiling mail"""
import numpy as np,pickle,os
from PIL import Image
from scipy.ndimage import gaussian_filter as G, zoom
D_=os.environ.get('SETDIR','plate'); SN=os.environ.get('SHEETNAME','knightplate'); D=pickle.load(open(D_+'/packed.pkl','rb')); PL,P,S,rects,src,PAD,R,SQ=[D[k] for k in('PL','P','S','rects','src','PAD','R','SQ')]
rng=np.random.default_rng(7); ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
def noise(cell,sx=1,sy=1,n=R):
    """soft noise with blobs about `cell` pixels"""
    a=rng.normal(size=(n,n)).astype(np.float32); a=G(a,(cell*sy,cell*sx),mode='wrap'); return a/a.std()
big,mid,small,fine=noise(70),noise(18),noise(5),noise(1.2); streak=noise(1.0,9,1)*.6+noise(1.0,1,9)*.6; dab=noise(7,2.2,.8)
# scratches: short straight strokes
scr=np.zeros((R,R),np.float32); n=2600; x0=rng.uniform(0,R,n); y0=rng.uniform(0,R,n); a=rng.normal(.7,.9,n); L=rng.exponential(16,n)+5; w=rng.uniform(.25,1,n)
for k in range(n):
    t=np.arange(0,L[k],.5); x=(x0[k]+np.cos(a[k])*t+.004*t*t*np.sin(k)).astype(int)%R; y=(y0[k]+np.sin(a[k])*t).astype(int)%R; scr[y,x]=np.maximum(scr[y,x],w[k]*np.clip(np.sin(np.pi*(t+.5)/L[k]),0,1)**.5)
scr=G(scr,.55)*1.7
ao=np.load(D_+'/ao.npy').astype(np.float32); ao=np.clip(ao,0,1)
A=np.zeros((R,R,3),np.float32)+[.17,.16,.15]; H=np.zeros((R,R),np.float32); RO=np.full((R,R),.7,np.float32); ME=np.zeros((R,R),np.float32)
c=lambda *x:np.array(x,np.float32); mix=lambda a,b,k:a*(1-k[...,None])+b*k[...,None]
done=set()
for i in src:
    p=PL[i]; k=('stud',p['mat']) if p['tag']=='stud' else i
    if k in done: continue
    done.add(k); x,y,rot=P[k]; wd,hd=rects[k]; w,h=int(np.ceil(wd*S*SQ[k]))+2*PAD,int(np.ceil(hd*S))+2*PAD; X,Y=np.meshgrid((np.arange(w)+.5-PAD)/S/SQ[k],(np.arange(h)+.5-PAD)/S); X=np.clip(X,0,wd); Y=np.clip(Y,0,hd)
    if rot: X,Y=X.T,Y.T
    sl=(slice(y,y+X.shape[0]),slice(x,x+X.shape[1])); B,M,F,N,K,C,O,DB=[q[sl] for q in(big,mid,small,fine,streak,scr,ao,dab)]
    eds={'u':X,'U':wd-X,'v':Y,'V':hd-Y}; e=np.full(X.shape,9.,np.float32)
    for q in p['edges']: e=np.minimum(e,eds[q])
    t0=p['tag']; closed=t0 in('band','belt','gorget','collar','mail','boss','cup','knee','vam','greave','ghelm','top','brow','skull','spike'); raw=np.minimum(Y,hd-Y) if closed or t0 in ("disc","knee","cap_") else np.minimum.reduce(list(eds.values()))
    tr=p["trim"] if p['edges'] else 0; mat=p['mat']; h_=np.zeros(X.shape,np.float32); O=np.ones_like(O) if isinstance(k,tuple) else .42+.58*O; cav=1-ss(.45,.92,O)       # cav: how deep in shadow
    t=p['tag']
    if t=='band': O=.6+.4*O; cav=cav*.3
    hue=((i*37)%11-5)/5
    if mat in('steel','brass'):
        base=c(.545,.555,.570)*(1+.03*hue); dark=c(.250,.250,.260); lite=c(.88,.89,.90)
        if mat=='brass': base,dark,lite=c(.500,.385,.190),c(.200,.140,.070),c(.88,.74,.44)
        k_=np.clip(.60+.10*B+.07*M+.06*F+.012*K,0,1); col=mix(dark*1.25+base*.25,base*1.13,k_); col=col+lite*.03*np.clip(DB-.7,0,1.5)[...,None]          # broad brush dabs
        sheen=ss(.15,1,Y/hd if hd>.05 else X*0+.5); col=col*(.86+.26*sheen)[...,None]
        ri=e-tr if tr else raw                                              # inside the trim band
        rough=.37-.02*M+.04*F+.006*K+.03*B; metal=np.full(X.shape,.96 if mat=='steel' else .92,np.float32)
        h_+=.00010*M+.00004*F+.00022*B                                               # hammered
        if t=='ghelm':      # breathing holes, both sides of the ridge
            for r_ in range(5):
                for q in range(5):
                    for sg in(-1,1):
                        if q==4 and r_ in(0,4): continue
                        hx=wd*.5+sg*(.036+.0135*q); hy=.052+.0145*r_+.004*q; d_=np.hypot(X-hx,Y-hy); k_=ss(.0034,.0024,d_); col=mix(col,c(.012,.011,.010),k_); metal=metal*(1-k_); col=mix(col,lite,.45*np.exp(-((d_-.0042)/.0009)**2)); h_-=.002*k_
        # grime gathers beside the trim and in deep places
        if tr: gr=np.exp(-np.clip(ri,0,1)/.0055)*np.clip(.75+.25*F,0,1); col=mix(col,c(.075,.060,.050),.72*gr*(ri>0)); rough=rough+.18*gr
        gm=np.clip(cav*.9+.18*B+.12*M-.12,0,1); col=mix(col,c(.115,.088,.064),.62*gm); rough=rough+.22*gm; metal=metal*(1-.45*gm)
        ru=ss(2.9,4.2,M*.7+F*.75+cav*1.3); col=mix(col,c(.330,.155,.070) if mat=='steel' else c(.165,.235,.170),.62*ru); rough=rough+.25*ru; metal=metal*(1-.7*ru)
        sc=np.clip(C*np.clip(.75+.5*B,0,1.4),0,1)*(1-cav); col=mix(col,lite,.26*sc); h_-=.00015*sc
        # bare bright edges
        ed=np.exp(-raw/.0021)*np.clip(.72+.38*F+.18*M,0,1) if not tr else 0*X; col=mix(col,lite,.40*ed); rough=rough-.10*ed
        if tr and mat=='steel':
            m_=ss(.0004,-.0004,e-tr); z=np.clip(e/tr,0,1); col=col*(1-.30*m_*ss(.75,1,z))[...,None]; col=mix(col,lite,m_*.28*np.exp(-((z-.45)/.24)**2)*np.clip(.6+.4*F+.25*M,0,1)*(1-cav)); rough=rough-.06*m_
    elif mat=='leather':
        col=mix(c(.105,.062,.036),c(.235,.140,.078),np.clip(.5+.2*B+.2*F+.1*N,0,1)); ed=np.exp(-raw/.004); col=mix(col,c(.40,.27,.16),.45*ed*np.clip(.6+.4*F,0,1)); st_=np.exp(-((raw-.0085)/.0010)**2)*((X/.008)%1<.62); col=mix(col,c(.42,.33,.21),.7*st_); h_+=.0004*F+.0002*N+.0006*st_; col=mix(col,c(.05,.035,.025),.7*cav); rough=.68+.06*F; metal=0*X
    elif mat=='cloth':
        # undyed linen, stuffed and sewn in upright channels
        wv=np.sin(X*2*np.pi/.0022)*np.sin(Y*2*np.pi/.0022); cw=.026; q_=np.abs(((X/cw)%1)-.5)*2; puff=np.sqrt(np.clip(1-q_**2.4,0,1)); lo=ss(.10,0,Y); seam=np.exp(-((1-q_)*cw/2/.0011)**2)
        col=mix(c(.300,.262,.205),c(.470,.425,.345),np.clip(.5+.16*B+.10*M+.06*K+.25*(puff-.6),0,1)); col=col*(1+.06*wv)[...,None]; col=mix(col,c(.150,.120,.090),.55*seam)
        st_=seam*((Y/.0065)%1<.55); col=mix(col,c(.55,.51,.43),.45*st_); dirt=np.clip(lo*.75+.16*M+.10*F-.10,0,1); col=mix(col,c(.135,.100,.070),.62*dirt); col=mix(col,c(.62,.57,.48),.35*np.exp(-np.minimum(Y,hd-Y)/.0025)*np.clip(.6+.4*F,0,1))
        h_+=.0022*puff+.00016*wv+.0005*M*.3; rough=.94+0*X; metal=0*X; col=mix(col,c(.060,.045,.034),.6*cav)
    else: col=np.zeros(X.shape+(3,),np.float32)+.006; rough=1+0*X; metal=0*X; O=1+0*X
    col=col*(.42+.58*np.clip(O*1.12,0,1)**.8)[...,None]                       # painted shadows
    A[sl]=col; H[sl]=h_; RO[sl]=rough; ME[sl]=metal
def normal(H,px,gain=1.):
    gy,gx=np.gradient(H*px*gain); n=np.stack([-gx,gy,np.ones_like(H)],-1); return n/np.linalg.norm(n,axis=-1,keepdims=True)
os.makedirs(D_+'/ktex',exist_ok=True); sv=lambda a,f:Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8)).save(D_+'/ktex/'+f)
sv(np.clip(A,0,1),SN+'_albedo.png'); sv(normal(H,S)*.5+.5,SN+'_normal.png'); sv(np.stack([.5+.5*ao,np.clip(RO,.25,1),np.clip(ME,0,1)],-1),SN+'_orm.png')
# ---- mail: riveted rings, 8 across the tile of 64 mm
n=512; sup=2; yy,xx=np.mgrid[0:n*sup,0:n*sup]/(n*sup)*8; hh=np.zeros_like(xx)-1.
for row in range(-1,18):
    for off in(0,):
        cy=row*.5; cx=(xx-(row%2)*.5)%1-.5; dy=yy-cy; r=np.hypot(cx,dy*1.05); ring=1-((r-.40)/.115)**2; tilt=.55*(-dy if row%2 else dy); hh=np.maximum(hh,np.where(ring>0,np.sqrt(np.clip(ring,0,1))*.55+tilt*.9,-1))
hh=hh.reshape(n,sup,n,sup).mean((1,3)); hh=(hh+1)/1.6; nn_=noise(6,n=n)*.5+noise(20,n=n)*.5; k=ss(.45,1.,hh); col=mix(np.zeros((n,n,3),np.float32)+c(.085,.080,.077),c(.500,.510,.525)*(1+.10*nn_)[...,None],k); col=mix(col,c(.72,.73,.75),.55*ss(.92,1.12,hh)); col=mix(col,c(.22,.115,.06),.45*ss(1.,2.,nn_)*k)
sv(col,'knightmail_albedo.png'); sv(normal(np.asarray(hh,np.float32),n/64*2.4)*.5+.5,'knightmail_normal.png'); sv(np.stack([.35+.65*k,.52+.1*(1-k),0*k+.55],-1),'knightmail_orm.png')
Image.fromarray((np.clip(A,0,1)**(1)*255).astype(np.uint8)).resize((1024,1024),3).save(f'r/{SN}_albedo.png')
# ---- the bundle for tools/build_knight_plate.gd
import json
names=[str(x) for x in np.load('plate/body.npz')['names']]; out=open(D_+'/set.bin','wb'); J={'bones':names,'items':{}}; off=0
def put(a,ty):
    global off
    b=np.ascontiguousarray(a,dtype={'f':'<f4','i':'<i4'}[ty]).tobytes(); out.write(b); r=[off,len(b)//4,ty]; off+=len(b); return r
ma=np.load(D_+'/ao_mail.npy'); mo=0
for p in PL:
    if p['mat']=='mail': p['ao']=ma[mo:mo+len(p['v'])]; mo+=len(p['v'])
for it in dict.fromkeys(p['item'] for p in PL):
    J['items'][it]={}
    for sn,f in((SN,lambda p:p['mat']!='mail'),('knightmail',lambda p:p['mat']=='mail')):
        q=[p for p in PL if p['item']==it and f(p)]
        if not q: continue
        o=0;t=[]
        for p in q: t.append(p['t']+o); o+=len(p['v'])
        W=np.vstack([p['W'] for p in q]); ix=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,ix,1); w/=w.sum(1,keepdims=True); J['items'][it][sn]=dict(v=put(np.vstack([p['v'] for p in q]),'f'),n=put(np.vstack([p['n'] for p in q]),'f'),uv=put(np.vstack([p['tex'] for p in q]),'f'),t=put(np.vstack(t)[:,::-1],'i'),b=put(ix,'i'),w=put(w,'f'))
        if sn=='knightmail': k_=np.hstack([p['ao'] for p in q]); J['items'][it][sn]['c']=put(np.clip(.45+.65*k_,0,1),'f')
json.dump(J,open(D_+'/set.json','w')); print('painted',off)
