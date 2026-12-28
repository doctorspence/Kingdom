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
    tr=p["trim"] if p['edges'] else 0; mat=p['mat']; h_=np.zeros(X.shape,np.float32); O=np.ones_like(O) if isinstance(k,tuple) else .42+.58*O; O=O if mat!='suede' else np.maximum(O,.62+.30*(ss(hd*.70,hd*.88,Y) if p['tag']=='coat' else 1)); cav=1-ss(.45,.92,O)       # cav: how deep in shadow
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
    elif mat=='suede':
        # brushed brown hide, plates riveted behind it: each row swells between two lines of rivets
        k_=np.clip(.50+.17*B+.13*M+.10*F+.05*N,0,1); col=mix(c(.225,.135,.080),c(.470,.312,.195),k_); h_+=.00010*F+.00007*N+.00022*M; rough=.90+.03*F; metal=0*X
        ed=np.exp(-raw/.0050)*np.clip(.65+.4*F,0,1); col=mix(col,c(.62,.44,.29),.45*ed); fold_=np.exp(-((raw-.012)/.0013)**2)*((X/.0065)%1<.6)
        if 'rows' in p:
            rw=p['rows']+[p['rows'][-1]+.073]
            for a_,b_ in zip(rw[:-1],rw[1:]): z=np.clip((Y-a_)/(b_-a_),0,1); h_+=.0042*np.sin(np.pi*z)**.6; col=col*(1+.10*np.sin(np.pi*z)*(Y>a_)*(Y<b_))[...,None]
            for a_ in rw[:-1]: col=mix(col,c(.120,.066,.038),.42*np.exp(-((Y-a_)/.0045)**2))
            for rx_,ry_ in p['riv']: d_=np.hypot(X-rx_,Y-ry_); col=mix(col,c(.075,.048,.034),.75*ss(.0105,.0045,d_)); h_-=.0012*ss(.013,.004,d_); drip=np.exp(-((X-rx_)/.0028)**2)*np.clip(1-(ry_-Y)/.028,0,1)*(Y<ry_); col=mix(col,c(.150,.080,.045),.35*drip)
            lo=ss(.16,0,Y); dirt=np.clip(lo*.8+.18*M+.12*F-.12,0,1); col=mix(col,c(.115,.080,.055),.55*dirt)
        sc=np.clip(C*np.clip(.8+.5*B,0,1.4),0,1); col=mix(col,c(.60,.43,.29),.30*sc); col=mix(col,c(.060,.038,.026),.65*cav)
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
# ---- mail: riveted rings linked four in one, 8 across the tile of 64 mm; rows lean one way and the other
if SN=='knightplate':     # one mail for both sets
    n=1024; sup=2; yy,xx=(np.mgrid[0:n*sup,0:n*sup]+.5)/(n*sup)*8; hh=np.full_like(xx,-1.); wire=np.zeros_like(xx); rid=np.zeros_like(xx); rr=np.random.default_rng(5); jt=rr.normal(size=(16,8)); top=np.zeros_like(xx)
    for row in range(-1,18):
        cy=row*.5; ci=np.floor(xx-(row%2)*.5).astype(int); cx=(xx-(row%2)*.5)-ci-.5; dy=yy-cy; r=np.hypot(cx,dy*1.16); d=(r-.388)/.115; on=np.abs(d)<1; lean=.62*(dy if row%2 else -dy); z=np.where(on,np.sqrt(np.clip(1-d*d,0,1))*.115,-9)+lean
        ang=np.arctan2(dy,cx*np.where(ci%2,1,-1)); lap=np.exp(-((ang-.45)/.20)**2); z=z+np.where(on,.030*lap+.030*np.exp(-((ang-.45)/.075)**2-(d/.55)**2),0); m=on&(z>hh); hh=np.where(m,z,hh); wire=np.where(m,1-np.abs(d)**3,wire); rid=np.where(m,jt[row%16,ci%8],rid)
    hh=np.where(hh<-.9,-.34,hh); dn=lambda q:q.reshape(n,sup,n,sup).mean((1,3)).astype(np.float32); hh,wire,rid=dn(hh),dn(wire),dn(rid); occ=np.clip(1-(G(hh,9,mode='wrap')-hh)*3.2,.12,1); nn_=noise(9,n=n)*.5+noise(34,n=n)*.5; k=np.clip(wire*1.5,0,1)
    col=c(.560,.565,.575)*(1+.07*rid+.06*nn_)[...,None]*occ[...,None]**.8; col=mix(np.zeros((n,n,3),np.float32)+c(.050,.047,.045),col,k); col=mix(col,c(.80,.81,.83),.45*ss(.10,.26,hh)*k); col=mix(col,c(.250,.150,.090),.38*ss(1.1,2.4,nn_+.5*rid)*k)
    sv(col,'knightmail_albedo.png'); sv(normal(np.asarray(hh,np.float32),n/8*.80)*.5+.5,'knightmail_normal.png'); sv(np.stack([(.30+.70*k)*(.4+.6*occ),.60+.32*(1-k)+.05*np.clip(nn_,-1,2),.10+.52*k],-1),'knightmail_orm.png')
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
        if sn=='knightmail': k_=np.hstack([p['ao'] for p in q]); P_=np.vstack([p['v'] for p in q]); lu=lambda f,s:np.sin(P_[:,0]*f+s)*np.sin(P_[:,1]*f*.83+s*2.1)+np.sin(P_[:,2]*f*1.21+s*.7)*np.sin(P_[:,1]*f*.57+s); wear=.62*lu(21,1.)+.38*lu(47,2.3); J['items'][it][sn]['c']=put(np.clip((.30+.72*k_)*(.93+.17*wear),.12,1),'f')      # patchy: oiled here, dull and rusty there
json.dump(J,open(D_+'/set.json','w')); print('painted',off)
