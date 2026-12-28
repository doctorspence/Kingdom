"""Paints the textures: colour, roughness, metal and fine relief for every texel, from its place on the character. -> tex/martial_<set>_*.png"""
import numpy as np,pickle,sys,os
from PIL import Image
from scipy.ndimage import map_coordinates,gaussian_filter,uniform_filter,distance_transform_edt
R=2048; rs=np.random.RandomState(11); LAT=[rs.rand(32,32,32).astype(np.float32) for _ in range(6)]
def noise(p,f,k=0): return map_coordinates(LAT[k%6],((p*f+k*7.31)%32).T,order=1,mode='grid-wrap')*2-1
def fbm(p,f,o=4,k=0): return sum(noise(p,f*2.03**i,k+i)*.55**i for i in range(o))/1.9
def sst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def lerp(a,b,t): return a+(b-a)*np.asarray(t)[...,None]
C=lambda *c: np.array(c,np.float32)
def raster(fs,attrs):
    """texel -> triangle attributes. attrs: name -> list of per-vertex arrays"""
    out={k:np.zeros((R,R,a[0].shape[1]),np.float32) for k,a in attrs.items()}; pid=np.full((R,R),-1,np.int16)
    for n,f in enumerate(fs):
        uv=f['uv']*[R,-R]+[0,R]; T=f['t']; A={k:a[n] for k,a in attrs.items()}
        for t in T:
            a,b,c=uv[t]; x0=max(int(np.floor(min(a[0],b[0],c[0])))-1,0); x1=min(int(np.ceil(max(a[0],b[0],c[0])))+1,R-1); y0=max(int(np.floor(min(a[1],b[1],c[1])))-1,0); y1=min(int(np.ceil(max(a[1],b[1],c[1])))+1,R-1); d=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
            if abs(d)<1e-9 or x1<=x0 or y1<=y0: continue
            X=np.arange(x0,x1+1)+.5; Y=(np.arange(y0,y1+1)+.5)[:,None]; w1=((X-a[0])*(c[1]-a[1])-(Y-a[1])*(c[0]-a[0]))/d; w2=((b[0]-a[0])*(Y-a[1])-(b[1]-a[1])*(X-a[0]))/d; w0=1-w1-w2; e=-.02; m=(w0>=e)&(w1>=e)&(w2>=e)
            if not m.any(): continue
            pid[y0:y1+1,x0:x1+1][m]=n
            for k in A: out[k][y0:y1+1,x0:x1+1][m]=(w0[...,None]*A[k][t[0]]+w1[...,None]*A[k][t[1]]+w2[...,None]*A[k][t[2]])[m]
    return out,pid
def fill(img,mask,it=1):
    """colours run on past the seams"""
    i=distance_transform_edt(~mask,return_distances=False,return_indices=True); return img[i[0],i[1]]
def kuwahara(im,r):
    k=r+1; best=None
    def box(a,dy,dx): return uniform_filter(np.roll(a,(dy,dx),(0,1)),(k,k))
    L=im.mean(2); out=np.zeros_like(im); bv=np.full(L.shape,9e9,np.float32); h=r//2+r%2
    for dy in(-h,h):
        for dx in(-h,h):
            m=uniform_filter(np.roll(L,(dy,dx),(0,1)),(k,k)); s=uniform_filter(np.roll(L*L,(dy,dx),(0,1)),(k,k))-m*m; q=s<bv; bv=np.where(q,s,bv)
            for c in range(im.shape[2]): out[...,c]=np.where(q,uniform_filter(np.roll(im[...,c],(dy,dx),(0,1)),(k,k)),out[...,c])
    return out
ROT=[np.linalg.qr(np.random.RandomState(40+i).randn(3,3))[0].astype(np.float32) for i in range(3)]
def stitch(c,h,d,al,col,per=.011,w=.0014,gap=.62):
    q=(np.abs(d)<w)&dash(al,per,gap); c[q]=col; h[q]+=.0006
def patch(c,h,p,at,half,col,thread):
    """a sewn-on piece of other cloth: frayed edge, shadow round it, big stitches across the edge"""
    a=.16; x=(p[:,0]-at[0])*np.cos(a)+(p[:,1]-at[1])*np.sin(a); y=-(p[:,0]-at[0])*np.sin(a)+(p[:,1]-at[1])*np.cos(a); wob=.0035*fbm(p,60,3,1); dx=np.abs(x)-half[0]+wob; dy=np.abs(y)-half[1]+wob*.8; d=np.maximum(dx,dy)
    out=np.exp(-(np.clip(d,0,1)/.006)**2)*(d>0); c*=(1-.55*out)[:,None]; i=d<0; t=fbm(p,30,4,2); c[i]=(col*(1+.35*t[i])[:,None]*(1+.16*np.sin(p[i][:,0]*1500)*np.sin(p[i][:,1]*1500))[:,None]).astype(np.float32); rim=i&(d>-.004); c[rim]*=1.35; h[i]+=.0010
    al=np.where(dx>dy,y,x); th=(np.abs(d+.004)<.0075)&(((al/.0145)%1.0)<.20); c[th]=thread; h[th]+=.0007
def mend(c,h,p,a,b,dark):
    """a slash sewn shut with crossing stitches"""
    a=np.array(a);b=np.array(b); ab=b-a; n=np.linalg.norm(ab); q=(p[:,:2]-a); t=q@ab/n; d=(q@np.array([-ab[1],ab[0]]))/n+.002*np.sin(t*170); on=(t>-.004)&(t<n+.004)&(p[:,2]>0); cut=on&(np.abs(d)<.0016); c[cut]=dark*.55; h[cut]-=.0007
    st=on&(np.abs(d)<.0085)&(((t/.0125)%1.0)<.17); c[st]=dark; h[st]+=.0006; pu=on&(np.abs(d)<.016); c[pu]*=(1-.22*np.exp(-(d[pu]/.007)**2))[:,None]
def dash(u,period,duty): return ((u/period)%1.0)<duty
def main(ST):
    F=[f for f in pickle.load(open('final.pkl','rb')) if f['set']==ST and not f['mirror'] and f['mat']!='braies']; b0=np.load('body0.npz')
    at=dict(p=[f['vr'] for f in F],s=[f['vs'] for f in F],g=[f['g'] for f in F],n=[f['n'] for f in F],w=[f['uv'] for f in F])
    if ST=='skin': at['o']=[b0['vs'][f['src']] for f in F]
    # where every texel lies does not change while only the paint does: keep it
    ck=f'raster_{ST}.npz'
    if os.path.exists(ck) and os.path.getmtime(ck)>os.path.getmtime('final.pkl'): z_=np.load(ck); pid=z_['pid']; O={k:z_[k] for k in z_.files if k!='pid'}
    else: O,pid=raster(F,at); np.savez(ck,pid=pid,**O)
    M=pid>=0; nm=np.load(f'bk_{ST}_n.npy').astype(np.float32)*2-1; ao=np.load(f'bk_{ST}_a.npy').astype(np.float32)[...,0]; ao=np.clip(gaussian_filter(ao,.8),0,1)
    bad=nm[...,2]<.30; nm[bad]=np.stack([nm[bad][:,0]*.45,nm[bad][:,1]*.45,np.full(bad.sum(),.85,np.float32)],-1)
    flat=np.abs(nm).sum(2)<.02; hole=M&(flat|bad)      # the bake missed: take the nearest good spot
    if ST!='gear': nm=np.where(hole[...,None],fill(nm,M&~hole),nm); ao=np.where(hole,fill(ao,M&~hole),ao)
    flat=np.abs(nm).sum(2)<.02; nm[flat]=[0,0,1]; nm/=np.maximum(np.linalg.norm(nm,axis=2,keepdims=True),1e-6)
    if ST=='cloth':
        mt_=np.array([f['mat'] for f in F]+['none'])[pid]
        for names,sg,k_ in((('cowl',),10,.90),(('cloak',),8,.60),(('shirt','linen'),4,.35),(('red',),4,.45),(('trousers',),4,.40)):
            q=np.isin(mt_,names); w_=gaussian_filter(q.astype(np.float32),sg)+1e-6; bl=np.stack([gaussian_filter(nm[...,i]*q,sg)/w_ for i in range(3)],-1); nm=np.where(q[...,None],nm*(1-k_)+bl*k_*[1.25,1.25,1],nm).astype(np.float32); ab_=gaussian_filter(ao*q,sg*1.3)/(gaussian_filter(q.astype(np.float32),sg*1.3)+1e-6); ao=np.where(q,ao*(1-k_)+ab_*k_,ao).astype(np.float32)
        nm/=np.maximum(np.linalg.norm(nm,axis=2,keepdims=True),1e-6)
    def curv(s): x=gaussian_filter(nm[...,0],s); y=gaussian_filter(nm[...,1],s); return (np.gradient(x,axis=1)-np.gradient(y,axis=0))*s
    c1=np.clip(curv(1.6)*3.2,-1,1); c2=np.clip(curv(5)*3.0,-1,1); col=np.zeros((R,R,3),np.float32); ro=np.full((R,R),.9,np.float32); me=np.zeros((R,R),np.float32); hh=np.zeros((R,R),np.float32); scale=np.full((R,R),.0008,np.float32); masks=None; mats=np.array([f['mat'] for f in F]); 
    for n,f in enumerate(F):
        m=pid==n
        if not m.any(): continue
        # metres per texel here
        t=f['t']; a3=np.linalg.norm(np.cross(f['vs'][t[:,1]]-f['vs'][t[:,0]],f['vs'][t[:,2]]-f['vs'][t[:,0]]),axis=1).sum(); q=f['uv'][t]*R; a2=np.abs((q[:,1,0]-q[:,0,0])*(q[:,2,1]-q[:,0,1])-(q[:,1,1]-q[:,0,1])*(q[:,2,0]-q[:,0,0])).sum(); scale[m]=np.sqrt(a3/max(a2,1e-9))
        p=O['p'][m]; s=O['s'][m]; g=O['g'][m]; k1=c1[m]; k2=c2[m]; A=ao[m]; mt=f['mat']; y=p[:,1]; N=len(p); part=n*3.7
        L=fbm(p+part,9,4,1); Mm=fbm(p+part,34,4,2); S=fbm(p,140,3,3); grime=np.clip(.5+.9*fbm(p,5,3,4),0,1)
        if mt in('shirt','linen'):
            c=lerp(C(.640,.580,.455),C(.700,.645,.525),.5+.6*L); c=lerp(c,C(.560,.480,.350),.22*grime); low=sst(.92,.72,s[:,1])*(1 if mt=='shirt' else 0); c=lerp(c,C(.400,.325,.225),np.clip(low*(.40+.22*Mm),0,.60)); c*=(1+.07*S+.05*Mm)[:,None]; weave=np.sin(s[:,0]*5200+s[:,2]*5200)*np.sin(s[:,1]*5200); hh[m]=.00010*S+.00003*weave; r_=.90
            if mt=='shirt':
                c=lerp(c,C(.330,.245,.155),np.clip(sst(.12,.62,fbm(p,7,4,5))*.55+sst(.80,.66,s[:,1])*(.35+.5*Mm),0,.72)); blood=sst(.42,.72,fbm(p+9.3,11,3,2))*sst(1.02,.80,s[:,1]); c=lerp(c,C(.270,.090,.060),.45*blood)
                if f['piece']=='shirt': mend(c,hh_m:=np.zeros(N,np.float32),p,(-.085,.800),(-.035,.735),C(.250,.175,.110)); hh[m]+=hh_m
                sweat=np.exp(-((s[:,1]-1.30)/.06)**2)*np.exp(-((np.abs(s[:,0])-.17)/.05)**2); c=lerp(c,C(.55,.47,.33),.35*sweat)
            if mt=='linen': rl=np.abs(((g[:,1]/.013+.35*np.sin(g[:,0]*26+n))%1)-.5)*2; ln=np.exp(-(rl/.16)**2); pk=np.sin(g[:,0]*210+3*L)*.5+.5*np.sin(g[:,0]*97+g[:,1]*160+n); c*=(.90-.34*ln+.07*pk)[:,None]; hh[m]+=-.0011*ln+.00042*pk
        elif mt in('cowl','cloak'):
            base=C(.232,.240,.138) if mt=='cowl' else C(.300,.310,.180); c=lerp(base*.88,base*1.16,.5+.8*L); c=lerp(c,C(.300,.285,.180),np.clip(.26*grime+.16*Mm,0,.4)); u,v=O['w'][m].T; 
            gu=f['uv']; e=(gu[:,1].min(),gu[:,1].max()); 
            # garment coordinates: which way is down is found from height
            hem=sst(.76,.46,s[:,1]) if mt=='cloak' else .0; c=lerp(c,C(.375,.350,.225),np.clip(k2*.42+.06*L,0,.32)); c=lerp(c,C(.140,.138,.085),np.clip(-k2*.42,0,.32 if mt=='cowl' else .20)); c=lerp(c,C(.175,.130,.080),np.clip(hem*(.95+.9*Mm),0,.93)); c=lerp(c,C(.165,.138,.090),.42*sst(.10,.72,fbm(p+4.1,6,4,3)))
            sc_=float(scale[m][0])*R
            if mt=='cowl':
                d_=np.minimum(v-e[0],e[1]-v)*sc_; hm=np.zeros(N,np.float32); c*=(1-.50*np.exp(-(d_/.0022)**2))[:,None]; hm-=.0008*np.exp(-(d_/.0018)**2); st=(np.abs(d_-.0068)<.0011)&dash(u*sc_,.012,.55); c[st]=C(.470,.420,.270); hm[st]+=.0005; hh[m]+=hm
            if mt=='cloak':
                q=np.c_[(v-(e[0]+e[1])/2)*sc_,(u-gu[:,0].min())*sc_]
                for at,half,cl in (((.120,.640),(.060,.070),C(.430,.300,.175)),((-.150,.330),(.042,.052),C(.330,.290,.230)),((-.060,.770),(.036,.034),C(.400,.345,.230))): hm=np.zeros(N,np.float32); patch(c,hm,np.c_[q,np.zeros(N)].astype(np.float32),at,half,cl,C(.520,.440,.280)); hh[m]+=hm
            fz=fbm(p,420,2,5); c*=(1+.08*S+.06*fz)[:,None]; hh[m]+=.00016*S+.00010*fz; r_=.92
        elif mt=='trousers':
            c=lerp(C(.205,.158,.118),C(.285,.225,.165),.5+.8*L); kn=np.exp(-((y-.53)/.06)**2)*(p[:,2]>0); c=lerp(c,C(.370,.300,.220),.45*kn*(.7+.6*Mm)); c=lerp(c,C(.240,.180,.115),.75*sst(.60,.40,y)*(.6+.7*Mm)); c=lerp(c,C(.400,.320,.225),np.clip(k2*.5,0,.35)); c*=(1+.10*S)[:,None]; hh[m]=.00018*S; r_=.90
            if f['piece']=='trousers': fr_=p[:,2]>0; cc=c[fr_]; h2=np.zeros(fr_.sum(),np.float32); patch(cc,h2,p[fr_],(-.105,.560),(.047,.052),C(.330,.205,.120),C(.560,.460,.290)); c[fr_]=cc; hh_m=np.zeros(N,np.float32); hh_m[fr_]=h2; hh[m]+=hh_m
        elif mt=='red':
            c=lerp(C(.330,.082,.062),C(.455,.138,.092),.5+.8*L); c=lerp(c,C(.500,.245,.165),.35*grime); c=lerp(c,C(.200,.075,.050),np.clip(sst(.86,.62,s[:,1])*(.7+.6*Mm)+.35*np.clip(-k2,0,1),0,.85)); c=lerp(c,C(.540,.215,.145),np.clip(k2*.45,0,.30)); c*=(1+.09*S)[:,None]; hh[m]=.00012*S; r_=.93
        elif mt=='wrap':
            c=lerp(C(.500,.425,.300),C(.610,.535,.395),.5+.8*L); c=lerp(c,C(.360,.285,.190),np.clip(sst(.40,.15,y)*(.85+.8*Mm)+.30*sst(.2,.7,fbm(p,12,3,4)),0,.90)); c=lerp(c,C(.215,.155,.095),.8*sst(.40,.54,fbm(p+8.1,70,2,1))*sst(.36,.18,y)); ph=(g[:,1]/.050)%1.0; edge=np.exp(-(np.minimum(ph,1-ph)/.055)**2); c*=(1-.42*edge)[:,None]; w=np.sin(g[:,0]*3900)*np.sin(g[:,1]*3900); c*=(1+.10*S+.035*w)[:,None]; hh[m]=.00016*S+.00008*w-.00055*edge; r_=.96
        elif mt in('leather','leather2','leather3','boot','sole'):
            base={'leather':C(.250,.142,.078),'leather2':C(.355,.205,.112),'leather3':C(.430,.265,.150),'boot':C(.300,.180,.105),'sole':C(.165,.115,.080)}[mt]; c=lerp(base*.80,base*1.22,.5+.75*L); crack=np.abs(fbm(p,75,3,2)); cr=np.exp(-(crack/.045)**2); c*=(1-.16*cr)[:,None]; c=lerp(c,base*.42,np.clip(.55*sst(.05,.75,fbm(p+2.7,13,4,4))+np.clip(-k1*.8,0,.5),0,.75)); c=lerp(c,base*1.75+.05,np.clip(k1*.95,0,.80)); sc=np.zeros(N,np.float32)
            for q_ in range(3): u_=fbm(p@ROT[q_]*[1,.09,1],150,2,q_); sc=np.maximum(sc,np.exp(-(np.abs(u_-.34)/.030)**2)*sst(-.02,.30,fbm(p,17,2,q_+2)))
            c=lerp(c,base*2.0+.08,.70*sc); c=lerp(c,base*1.45+.05,.55*sst(.22,.60,fbm(p+5.5,20,4,5))); hh_s=-.00016*sc; hh[m]=.00013*S-.00010*cr+.00008*Mm+hh_s; r_=.56+.16*Mm+.10*S-.10*np.clip(k1,0,1)
            if f.get('top') is not None:
                a_,b_=f['top']; v=g[:,1]; de=np.minimum(v-a_,b_-v); wd=b_-a_; on=(v>a_)&(v<b_); c=lerp(c,base*1.62+.035,np.where(on,np.exp(-(np.clip(de,0,1)/.0016)**2),.55)*(.55+.45*Mm))
                if wd>.0125: st=on&(np.abs(de-.0036)<.00062)&dash(g[:,0],.0056,.62); gr=on&(np.abs(de-.0036)<.0011); c[gr]*=.72; c[st]=C(.520,.420,.270); hh[m]+=np.where(st,.0004,np.where(gr,-.0004,0))
                if wd>.030: mid=on&(np.abs(v-(a_+b_)/2)<.0006); c[mid]*=.80
            if mt=='boot':
                z=p[:,2]; ax=np.abs(p[:,0]); mud=sst(.105,.012,y)*(.80+.9*Mm); c=lerp(c,C(.150,.108,.068),np.clip(mud,0,.90)); dry=sst(.150,.020,y)*sst(-.10,.42,fbm(p+3.3,26,4,2)); c=lerp(c,C(.400,.325,.225),np.clip(dry*.85,0,.8)); sp=sst(.44,.56,fbm(p+8.1,95,2,1))*sst(.20,.05,y); c=lerp(c,C(.420,.345,.240),.75*sp); toe=sst(.135,.175,z); c=lerp(c,C(.430,.300,.190),.45*toe*np.clip(.6+Mm,0,1)); 
                def seam(d,al): 
                    q=np.abs(d)<.0011; c[q]*=.55; hh_[q]-=.0006
                    for o_ in(-.0034,.0034): w=(np.abs(d-o_)<.00065)&dash(al,.0058,.6); c[w]=C(.500,.400,.255); hh_[w]+=.0004
                hh_=np.zeros(N,np.float32); seam(z-(.052+.35*(y-.05)),y); seam(np.where(z<-.03,p[:,0]*np.sign(p[:,0])-.0895,9),y); hh[m]+=hh_; r_=r_+.12*np.clip(mud,0,1)
        elif mt=='iron': c=lerp(C(.300,.298,.300),C(.445,.440,.435),.5+.8*Mm); ru=sst(.18,.55,fbm(p,46,3,4)); c=lerp(c,C(.300,.150,.075),.80*ru); c*=(1-.45*np.clip(-k1,0,1))[:,None]; c=lerp(c,C(.78,.77,.74),np.clip(k1*1.3,0,.75)); me[m]=.75*(1-ru); r_=.48+.3*ru+.1*S
        elif mt=='bronze': c=lerp(C(.455,.305,.130),C(.690,.500,.235),.5+.8*Mm); ve=sst(.25,.6,fbm(p,60,3,5)); c=lerp(c,C(.200,.270,.185),.65*ve); c*=(1-.45*np.clip(-k1,0,1))[:,None]; c=lerp(c,C(.92,.74,.40),np.clip(k1*1.1,0,.65)); me[m]=.80*(1-.6*ve); r_=.42+.25*ve
        elif mt=='wood': gr=fbm(p*[9,1,9],26,4,1); c=lerp(C(.215,.128,.070),C(.375,.235,.130),.5+.9*gr); hh[m]=.00012*gr; r_=.70
        elif mt=='rope': tw=np.sin(g[:,0]*1100+g[:,1]*620); c=lerp(C(.400,.300,.180),C(.625,.505,.325),.5+.38*tw+.3*S); hh[m]=.0007*tw; r_=.95
        elif mt=='skin':
            o=O['o'][m]; x,yy,z=o.T; ax=np.abs(x); base=C(.625,.450,.320); c=np.repeat(base[None],N,0)*(1+.05*L+.045*Mm+.03*S)[:,None]; G=lambda cx,cy,cz,sx,sy,sz:np.exp(-((ax-cx)/sx)**2-((yy-cy)/sy)**2-((z-cz)/sz)**2); red=C(.640,.345,.250)
            hd=yy>1.50; c=lerp(c,red,np.clip(.44*G(.042,1.656,.08,.030,.024,.04)+.46*G(0,1.655,.118,.018,.013,.03)+.22*G(.030,1.700,.09,.03,.02,.04)+.45*sst(.074,.086,ax)*(yy>1.63)*hd+.25*G(0,1.588,.1,.022,.012,.03),0,.7)); c=lerp(c,C(.660,.500,.350),.35*G(0,1.745,.08,.05,.03,.06)); c=lerp(c,C(.430,.285,.225),np.clip(.34*G(.034,1.6905,.09,.019,.0110,.03)+.16*G(.033,1.672,.092,.015,.0055,.03),0,.75))
            from headshape import yline; dl=yy-yline(x); wl=1-np.clip(ax/.0275,0,1)**2; up=(dl>0)&(dl<.0078*wl**.6)&(z>.088); lo=(dl<=0)&(dl>-.0098*wl**.6)&(z>.088); lip=gaussian_filter(np.where(False,0,0.),1) if False else (up*.62+lo*.55); c=lerp(c,C(.500,.225,.165),lip*(ax<.0278)); c*=(1-.55*np.exp(-(dl/.0011)**2)*(ax<.0285)*(z>.085))[:,None]
            de=np.linalg.norm(np.c_[ax,yy,z]-[.0339,1.690,.0804],axis=1)-.01235; near=np.exp(-(np.clip(np.abs(de),0,1)/.0016)**2)*(z>.078); c=lerp(c,C(.115,.070,.055),near*.80*sst(1.684,1.692,yy)); c=lerp(c,C(.42,.20,.17),near*.55*sst(1.692,1.684,yy)); fsv=np.isin(b0['fs'],[7,8])
            # weathered: warm middle, yellow brow, cold grey jaw, blotches, small veins, sun spots, pores
            H1=sst(1.500,1.560,yy).astype(np.float32); front=sst(-.02,.06,z)
            c=lerp(c,C(.660,.480,.300),H1*np.clip(.40*G(0,1.745,.08,.060,.030,.07),0,.5)); c=lerp(c,C(.455,.385,.330),H1*np.clip(.24*sst(1.645,1.600,yy)*front*sst(.080,.055,ax)*sst(1.545,1.575,yy),0,.24)); c=lerp(c,C(.420,.330,.290),H1*.12*G(.066,1.725,.05,.020,.034,.05))
            bl=fbm(p+2.3,38,4,2); bl2=fbm(p+5.7,95,3,4); c=lerp(c,C(.660,.300,.205),H1*np.clip(sst(.0,.60,bl)*.20+sst(.10,.60,bl2)*.12,0,.30)*(.40+.60*front)); c=lerp(c,C(.560,.440,.300),H1*sst(.05,.60,-bl)*.16)
            ve=np.exp(-(np.abs(fbm(p,130,3,1))/.035)**2)*np.clip(G(.040,1.660,.085,.022,.014,.04)+1.2*G(.010,1.652,.115,.014,.012,.03),0,1); c=lerp(c,C(.560,.170,.140),.10*ve*H1)
            sp=sst(.52,.66,fbm(p+9.4,210,2,5)); c=lerp(c,C(.380,.235,.150),.20*sp*H1*sst(1.60,1.66,yy)); po=fbm(p,820,2,3); c*=(1-H1*.20*np.clip(po,0,1)*(.35+.65*np.clip(G(.030,1.660,.09,.034,.026,.05)+G(0,1.74,.09,.05,.03,.05),0,1)))[:,None]
            # painted light: planes of the face laid in with a brush
            st=1+.35*fbm(p*[1,.45,1],60,3,0); hi=np.clip(.40*G(.0235,1.7135,.10,.020,.0065,.03)+.26*G(.0480,1.6680,.075,.020,.0100,.03)+.75*G(0,1.679,.112,.0034,.018,.02)+.62*G(0,1.6590,.121,.0052,.0050,.012)+.42*G(0,1.5890,.106,.012,.0060,.02)+.36*G(0,1.7480,.09,.030,.012,.05)+.30*G(.0065,1.6265,.111,.0050,.0022,.02),0,1)*st; c=lerp(c,C(.830,.650,.480),np.clip(hi*.50,0,.50)*H1)
            lo_=np.clip(.16*G(.0500,1.6360,.070,.022,.0200,.04)+.40*G(.0150,1.6900,.095,.0065,.0120,.03)+.30*G(.0180,1.6660,.10,.0055,.0150,.03)+.52*G(0,1.6005,.10,.016,.0032,.03)+.14*G(.0700,1.7280,.045,.014,.028,.04)+.34*G(.030,1.702,.09,.019,.0050,.03),0,1)*st; c=lerp(c,C(.310,.180,.130),np.clip(lo_*.50,0,.50)*H1)
            c*=(1-.34*H1*sst(1.592,1.560,yy)*front)[:,None]; cr=np.clip(np.abs(np.sin(x*1500+7*fbm(p,160,3,1)))-.86,0,.14)/.14*sst(-.1,.5,fbm(p,90,2,2)); c*=(1-.34*cr*lip)[:,None]
            grime=sst(.10,.60,fbm(p+3.9,26,4,0))*np.clip(.9*sst(1.735,1.775,yy)+.6*G(.060,1.615,.05,.03,.03,.06)+.35,0,1); c=lerp(c,C(.300,.215,.150),H1*.14*grime)
            # the front of the head: a real man's skin, evened out to the same average colour, a little paint left on top
            wp=(sst(1.535,1.565,yy)*sst(-.055,-.025,z)*(1-sst(1.742,1.760,yy+.35*np.clip(.055-z,0,.1)))).astype(np.float32); on=wp>.002
            if on.any():
                from scan import photo; P_,S_2,hp_,ho_=photo(o[on]); ck=(np.abs(ax[on]-.040)<.012)&(np.abs(yy[on]-1.662)<.010)&(z[on]>.06); fo=(np.abs(yy[on]-1.735)<.008)&(ax[on]<.03); ref=.5*P_[ck].mean(0)+.5*P_[fo].mean(0); rs=.5*S_2[ck].mean(0)+.5*S_2[fo].mean(0); S_2=S_2*(ref/rs)
                bz=sst(1.646,1.630,yy[on])+0*z[on]; bz=np.maximum(bz,sst(.050,.066,ax[on])*sst(1.70,1.66,yy[on])); lp=np.exp(-((yy[on]-1.6155)/.011)**4-(ax[on]/.031)**4); ph=lerp(P_,S_2,np.clip(.34+.50*bz*(1-lp),0,1)); print('photo mean',ref.round(3),on.sum())
                ph=base*(np.clip(ph/ref,.02,3))**np.array([1.10,1.22,1.20])*[1.015,.985,1.0]; ph=lerp(ph,ph*[1.06,.83,.80],np.clip(.75*G(.042,1.658,.08,.024,.020,.04)+.85*G(0,1.652,.118,.017,.012,.03)+.8*sst(.074,.084,ax)*(yy>1.63)+.45*G(0,1.588,.1,.022,.012,.03)+.40*lip,0,1)[on]*(.75+.5*Mm[on])); c0=c[on]; ph=ph*(1+.05*L[on]+.05*Mm[on])[:,None]; ph=lerp(ph,ph*np.clip(c0/np.maximum(c0.mean(0),.01),.5,1.5),.16)
                nr_=near[on]; ph=lerp(ph,C(.115,.070,.055),np.clip(nr_*.55*sst(1.684,1.692,yy[on]),0,1)); ph*=(1-.28*np.exp(-(dl[on]/.0009)**2)*(ax[on]<.0275)*(z[on]>.085))[:,None]; ph*=(1-.10*np.clip(po[on],0,1)-.05*S[on])[:,None]; 
                # a hard life: tired eyes, sunken cheeks, weather in the skin, dirt that never quite washes off
                gg=lambda *a:G(*a)[on]; ti=np.clip(.62*gg(.0300,1.6795,.09,.0135,.0040,.03)+.40*gg(.0190,1.6860,.09,.0055,.0085,.03)+.34*gg(.0340,1.7005,.09,.0150,.0050,.03),0,.75); ph=lerp(ph,ph*[.66,.53,.56],ti)
                ph=lerp(ph,ph*[.80,.72,.68],np.clip(.45*gg(.0520,1.6390,.06,.015,.018,.04)+.30*gg(.0540,1.7250,.06,.012,.016,.04)+.40*np.exp(-((ax[on]-.0200-.42*np.clip(1.650-yy[on],0,.04))/.0022)**2)*sst(1.612,1.622,yy[on])*sst(1.656,1.646,yy[on])*(z[on]>.07),0,.6))
                bl_=np.clip(fbm(p[on]+4.4,55,3,6),-1,1); ph*=(1+.09*bl_*sst(1.60,1.63,yy[on]))[:,None]; gr=sst(-.05,.55,fbm(p[on]+3.9,30,4,0))*np.clip(.55*sst(1.735,1.775,yy[on])+.9*gg(.062,1.62,.045,.022,.040,.05)+.5*gg(.045,1.668,.08,.022,.012,.04)+.7*sst(1.600,1.570,yy[on])+.18,0,1); ph=lerp(ph,ph*[.50,.43,.37],.55*gr); q_=ph.mean(1,keepdims=True); ph=(q_+(ph-q_)*.90)*.95
                c[on]=lerp(c0,ph,wp[on]); hh_p=np.zeros(N,np.float32); hh_p[on]=(np.clip(hp_,-.05,.05)*.0030*(1-.7*bz)+np.clip(ho_,-.10,.10)*.0013*(1-lp)*(1-bz))*sst(.066,.050,ax[on])*sst(1.575,1.600,yy[on]); OLD=1-.75*wp
            else: hh_p=0; OLD=1
            # hands: redder knuckles, pale nails, dirt in the creases
            hx=np.abs(p[:,0]); hand=hx>.735; c=lerp(c,red,np.where(hand,.22+.25*np.clip(k2,0,1)+.2*Mm,0)*.8); c=lerp(c,red,.35*np.exp(-((hx-.466)/.035)**2)*(p[:,1]>1.3)); c=lerp(c,C(.300,.205,.150),np.where(hand,np.clip(-k1*.9,0,.55),np.clip(-k1*.35,0,.3)))
            dirt=sst(.15,.70,fbm(p+6.1,14,4,3)); c=lerp(c,C(.330,.225,.150),dirt*np.where((hx>.35)&(p[:,1]>1.3),.55,.16)); inner=(o[:,2]<.100)&(np.abs(dl)<.03)&(ax<.040)&(z>.012)&hd&inside(o,b0); c[inner]=C(.300,.110,.095); vein=np.exp(-(np.abs(fbm(p*[.5,1.6,1.6],24,2,3))/.05)**2)*((hx>.50)&(p[:,1]>1.3)); c=lerp(c,C(.520,.430,.350),.16*vein); hh[m]=hh_p+.00006*S-.00004*np.abs(fbm(p,700,2,5))-H1*OLD*(.00011*np.clip(po,0,1)+.00010*np.clip(-bl2,0,1)+.00008*cr*lip)+.00025*vein*(hx<.75); r_=.60+.10*Mm-.10*lip-.13*G(0,1.655,.118,.02,.02,.03)-.09*G(0,1.74,.08,.05,.03,.06)-.07*G(.045,1.668,.08,.02,.012,.03)+.06*np.clip(po,0,1)*H1
        col[m]=c; ro[m]=r_
    # relief of the fine pattern into the normal map
    gx=np.gradient(hh,axis=1)/scale; gy=np.gradient(hh,axis=0)/scale; er=~M; er=gaussian_filter(er.astype(np.float32),1)>.02; gx[er]=0; gy[er]=0; diff=np.zeros((R,R),bool); diff[:,1:]|=pid[:,1:]!=pid[:,:-1]; diff[1:]|=pid[1:]!=pid[:-1]; diff=gaussian_filter(diff.astype(np.float32),.8)>.05; gx[diff]=0; gy[diff]=0
    n2=np.stack([nm[...,0]-np.clip(gx,-1,1)*1.1,nm[...,1]+np.clip(gy,-1,1)*1.1,nm[...,2]],-1); n2/=np.linalg.norm(n2,axis=2,keepdims=True)
    # painter's light: dark in the folds, light on the ridges, soft shadow under things
    k=1+.34*np.clip(c1,-.8,.8)+.26*np.clip(c2,-.8,.8); k_={'skin':.60,'cloth':.52,'gear':.72}[ST]; shade=(1-k_)+k_*np.clip(ao,0,1)**(.85 if ST!='cloth' else .75); warm=None; amp={'skin':.42,'cloth':.80,'gear':1.20}[ST]; amp=np.where(O['o'][...,1]>1.56,.62,.55) if ST=='skin' else amp; ny=gaussian_filter(np.where(M,O['n'][...,1],0),1.5); top=1+{'skin':.10,'cloth':.30,'gear':.30}[ST]*np.clip(ny,-.9,.9); fall=1-{'skin':0,'cloth':.24,'gear':.20}[ST]*sst(1.25,.15,O['p'][...,1]); shade=np.where(np.isin(np.array([f['mat'] for f in F]+['none'])[pid],['cloak']),1-.68*(1-shade),shade); shade=shade*top*fall; warm=np.stack([shade**.82,shade**1.0,shade**1.10],-1); col=col*(1+(k-1)*amp)[...,None]*warm; col=np.clip(fill(col,M),0,1); 
    pt=kuwahara(col.astype(np.float32),{'skin':3,'cloth':6,'gear':3}[ST]); w_=.12 if ST=='skin' else .72; col=np.clip(pt*w_+col*(1-w_),0,1); blur=np.stack([gaussian_filter(col[...,i],2.2) for i in range(3)],-1); col=np.clip(col+{'skin':.35,'cloth':.60,'gear':.55}[ST]*(col-blur),0,1); g_=col.mean(2,keepdims=True); col=np.clip(g_+(col-g_)*{'skin':1.0,'cloth':1.02,'gear':1.05}[ST],0,1)
    n2=fill(n2,M); ro=fill(np.clip(ro-.05*np.clip(c1,0,1),.25,1),M); me=fill(me,M); aof=fill(np.clip(ao,0,1),M); os.makedirs('tex',exist_ok=True)
    sv=lambda a,n:Image.fromarray((np.clip(a,0,1)*255+.5).astype(np.uint8)).save(f'tex/martial_{ST}_{n}.png'); sv(col,'albedo'); sv(n2*.5+.5,'normal'); sv(np.dstack([.35+.65*aof,ro,me]),'orm')
    if ST=='skin':
        o=O['o']; x,yy,z=np.moveaxis(o,2,0); ax=np.abs(x); H=2048-1024; G=lambda cx,cy,cz,sx,sy,sz,s=0:np.exp(-(((x if s else ax)-cx)/sx)**2-((yy-cy)/sy)**2-((z-cz)/sz)**2); q=o.reshape(-1,3); nz=(.5+.5*fbm(q,260,3,2)).reshape(R,R); nb=(.5+.6*fbm(q,30,3,1)).reshape(R,R); th=np.degrees(np.arctan2(ax,z+.004)); head=(yy>1.545)&M
        rud=np.clip(G(.045,1.662,.08,.028,.022,.05)+.8*G(0,1.655,.118,.02,.014,.03)+.6*G(0,1.59,.1,.03,.014,.04)+.35*G(0,1.735,.09,.05,.02,.05),0,1); nr=np.clip(G(0,1.655,.118,.018,.016,.03)*1.3,0,1)
        from headshape import yline; dl=yy-yline(x); lipz=(ax<.029)&(np.abs(dl)<.0085*(1-np.clip(ax/.029,0,1)**2)**.5+.0005); up=np.interp(th,[0,25,50,75,95],[1.6395,1.632,1.640,1.668,1.700]); from scipy.spatial import cKDTree; near=(yy>1.53)&(yy<1.74)&M; dz=np.full(yy.shape,1.); dz[near]=cKDTree(np.load('beardzone.npy')).query(o[near])[0]; stub=np.maximum(np.clip(1.15-dz/.015+.10*(nb-.5),0,1),np.clip((up+.004-yy)/.014,0,1)*np.clip((yy-1.545)/.02,0,1)*sst(-.012,.008,z)*(z>-.01))*(~lipz); stub=sst(0,1,stub)*(.80+.40*((.5+.5*fbm(q,900,2,4)).reshape(R,R)-.5)*1.6)
        d=lambda y0,a: np.exp(-((yy-y0-.0022*np.cos(ax*95))/.0014)**2)*sst(.050,.030,ax)*(z>.05)*a; t=np.clip((1.650-yy)/.034,0,1); nl=np.exp(-((ax-.0205-.0125*t)/.0014)**2)*sst(1.612,1.620,yy)*sst(1.655,1.648,yy)*(z>.07); cf=sum(np.exp(-((yy-1.6905-(i-1)*(.003+.22*np.clip(ax-.05,0,1)))/.0008)**2) for i in range(3))*sst(.048,.0505,ax)*sst(.064,.056,ax)*(z>.045); wr=np.clip(d(1.7285,1)+d(1.7385,1)+d(1.7485,.8)+nl+cf,0,1)
        def seg(a,b_,w): a=np.array(a);b_=np.array(b_); ab=b_-a; pp=np.stack([x,yy],-1)-a; tt=np.clip((pp@ab)/(ab@ab),0,1); return np.exp(-((np.linalg.norm(pp-tt[...,None]*ab,axis=2)+.0006*(nz-.5))/w)**2)*(z>.03)
        s1=np.clip(seg((-.0370,1.7340),(-.0325,1.7045),.0017)+seg((-.0300,1.6765),(-.0255,1.6460),.0017),0,1); s2=np.clip(seg((.0225,1.6330),(.0420,1.6590),.0016)+seg((.0245,1.6440),(.0330,1.6350),.0008)+seg((.0315,1.6530),(.0400,1.6440),.0008),0,1)
        fr=sum(np.exp(-(((np.abs(x)-a)**2+(yy-b_)**2)/.0011**2)) for a,b_ in zip(np.random.RandomState(3).uniform(.006,.055,60),np.random.RandomState(4).normal(1.664,.011,60)))*(z>.04)+sst(.62,.75,nz)*G(.03,1.665,.1,.03,.016,.05)*.5; so=np.clip(sst(.45,.8,nb)*1.0+.2*nz,0,1)
        half=lambda a:np.asarray(Image.fromarray((np.clip(fill(a.astype(np.float32),M),0,1)*255).astype(np.uint8)[1024:]).resize((1024,512),Image.LANCZOS))
        Image.fromarray(np.dstack([half(rud),half(nr),half(stub),half(wr)]),'RGBA').save('tex/martial_face_marks_a.png'); Image.fromarray(np.dstack([half(s1),half(s2),half(np.clip(fr,0,1)),half(so)]),'RGBA').save('tex/martial_face_marks_b.png')
    print(ST,'ok',col[M].mean(0).round(3))
def inside(o,b0):
    from scipy.spatial import cKDTree
    u=np.unique(b0['li'][np.isin(b0['fs'][np.repeat(np.arange(len(b0['lt'])),b0['lt'])],[7,8])]); allk=cKDTree(b0['vs']); i=allk.query(o)[1]; f=np.zeros(len(b0['vs']),bool); f[u]=1; ed=np.unique(b0['li'][~np.isin(b0['fs'][np.repeat(np.arange(len(b0['lt'])),b0['lt'])],[7,8])]); f[ed]=0; return f[i]
if __name__=='__main__':
    for s in sys.argv[1:]: main(s)
