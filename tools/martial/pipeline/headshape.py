"""The head: a rugged wanderer sculpted onto the bare anatomy, and every slider of the character creator as a shape change.
All functions take positions (N,3) in game space and give movements, so they work at any density."""
import numpy as np
EC=np.array([.0339,1.690,.0804]); ER=.01235
def sst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def G(p,c,s,sym=True):
    q=p.copy(); 
    if sym: q[:,0]=np.abs(q[:,0])
    return np.exp(-(((q-np.array(c))/np.array(s))**2).sum(1))
def Z(p): return np.zeros_like(p)
def sg(p): return np.tanh(p[:,0]/.0015)
def yline(x): x=np.abs(x); return 1.6163-.0012*np.clip(x/.027,0,1.5)**2+.0010*np.exp(-((x-.008)/.006)**2)
MC=.0275  # mouth corner
def lowerw(p,low=None):
    """1 = moves with the lower jaw, 0 = stays. `low`: known side (0 upper,1 lower,-1 by height) for points at the lips."""
    ax=np.abs(p[:,0]); out=np.clip((ax-MC*.93)/.012,0,1); h=.0006+.016*out+.010*np.clip((.085-p[:,2])/.05,0,1); w=.5-.5*np.tanh((p[:,1]-yline(p[:,0]))/h)
    if low is not None: w=np.where(low==1,1.,np.where(low==0,0.,w))
    k=1-np.clip(ax/(MC*1.0),0,1)**2.2; k=np.where(ax<MC,.5+.5*np.sqrt(np.clip(k,0,1)),.5); inner=(p[:,2]>.0)
    # at the corners both lips move half way
    near=np.exp(-((p[:,1]-yline(p[:,0]))/.010)**2)*np.exp(-((p[:,2]-.10)/.03)**2)
    w=w*(1-near)+near*(np.where(w>.5,k,1-k) if True else w)
    return w
def neckfade(p): return sst(1.525,1.585,p[:,1]+.25*np.clip(-p[:,2],0,.08))
def under(p): return sst(1.50,1.572,p[:,1])          # below the chin everything eases into the neck
def lidrot(p,which):
    d=Z(p); q=p.copy(); s=np.sign(q[:,0]); q[:,0]=np.abs(q[:,0]); r=np.linalg.norm(q-EC,axis=1); lat=np.clip(1-((q[:,0]-EC[0])/.0150)**2,0,1); up=(q[:,1]-EC[1]); 
    band=np.exp(-(np.clip(r-ER-.0012,0,1)/.0050)**2)*(q[:,2]>EC[2]-.002); a=np.arctan2(q[:,1]-EC[1],q[:,2]-EC[2])
    if which=='up': m=band*lat**.7*sst(-.05,.16,a)*(1-sst(.75,1.35,a))
    else: m=band*lat**.7*sst(.02,-.20,a)*(1-sst(-.7,-1.2,a))
    d[:,1]=(q[:,2]-EC[2])*m; d[:,2]=-(q[:,1]-EC[1])*m; return d
def shapes(p,n,low=None,ear=None):
    """name -> movement at slider value 1. p positions, n normals."""
    x,y,z=p.T; ax=np.abs(x); S=sg(p); nf=neckfade(p); D={}
    def mk(dx=0,dy=0,dz=0): 
        o=Z(p); o[:,0]=dx; o[:,1]=dy; o[:,2]=dz; return o
    fr=sst(-.055,.02,z)
    D['w']=mk(x*nf); D['d']=mk(0,0,(z-.0)*nf); D['crown']=mk(0,(y-1.69)*sst(1.685,1.75,y))
    ln=np.where(y<1.69,-(1.69-np.maximum(y,1.572)),0)*np.where(y<1.572,sst(1.50,1.572,y),1); D['long']=mk(0,ln*fr)
    lo=1-sst(1.60,1.675,y); D['jaw']=mk(x*lo*under(p)*sst(-.075,-.02,z)*sst(1.53,1.57,y))
    k=G(p,(.060,1.664,.058),(.020,.017,.032)); D['cheek']=mk(S*.0085*k,.001*k,.004*k)
    k=G(p,(.068,1.733,.045),(.022,.026,.040)); D['temple']=mk(-S*.0085*k,0,-.002*k)
    k=sst(1.712,1.80,y)*sst(-.02,.055,z); D['slope']=mk(0,-.002*k,-.026*k)
    k=G(p,(.023,1.7085,.098),(.021,.0085,.030))+.55*G(p,(0,1.7075,.103),(.010,.008,.02),False); D['ridge']=mk(S*.0010*k,-.0028*k,.0062*k)
    k=G(p,(.056,1.628,.050),(.026,.034,.048)); k2=G(p,(0,1.574,.050),(.050,.018,.045),False)*under(p); D['fat']=mk(S*.0095*k,-.0035*k-.006*k2,.0045*k+.003*k2)
    k=G(p,(0,1.561,.050),(.046,.016,.034),False); D['dbl']=mk(x*.10*k,-.0085*k,.0065*k)
    k=G(p,(0,1.585,.095),(.034,.020,.040),False); D['chin']=mk(0,.0005*k,.0085*k)
    k=G(p,(.021,1.583,.088),(.016,.015,.030)); D['chinW']=mk(S*.0078*k)
    k=G(p,(0,1.574,.080),(.046,.022,.050),False); D['drop']=mk(0,-.0085*k)
    k=G(p,(0,1.5865,.105),(.0032,.0095,.02),False); D['cleft']=mk(0,0,-.0034*k)
    for nm,cx in (('bIn',.013),('bMid',.029),('bOut',.046)):
        k=G(p,(cx,1.7095,.095),(.011,.010,.035)); D[nm]=mk((-S*.0008*k if nm=='bIn' else 0),.0052*k,0)
    k=np.exp(-(np.abs(x-.030)/.022)**2-((y-1.711)/.012)**2-((z-.095)/.035)**2); D['aB']=mk(0,.0060*k)
    D['lidU']=lidrot(p,'up'); D['lidL']=lidrot(p,'lo')
    lf=(x>0).astype(float); D['aE']=(D['lidU']-.4*D['lidL'])*-lf[:,None]
    e=G(p,EC,(.021,.014,.030)); D['eW']=mk(S*(ax-EC[0])*e); D['eX']=mk(S*.0085*np.maximum(e,G(p,EC,(.017,.013,.03))*1.0)); D['eT']=mk(0,(ax-EC[0])*e)
    k=G(p,(.0335,1.6745,.092),(.0125,.0042,.020)); k2=G(p,(.033,1.669,.092),(.013,.003,.02)); D['bag']=mk(0,-.0010*k,.0026*k-.0012*k2)
    # nose
    t=np.clip((1.695-y)/.045,0,1); nz=np.exp(-(ax/.0175)**2)*sst(.078,.102,z)*sst(1.632,1.643,y+.010*(z>.112)); D['nLen']=mk(0,-.0085*t*nz)
    k=np.exp(-(ax/.0125)**2)*sst(.090,.112,z)*sst(1.638,1.648,y)*sst(1.700,1.662,y); D['nOut']=mk(0,.0010*k,.0090*k)
    k=G(p,(.0150,1.6480,.106),(.0085,.0095,.014)); D['nW']=mk(S*.0075*k)
    k=G(p,(.0078,1.680,.107),(.0065,.018,.016)); D['nB']=mk(S*.0060*k,0,.001*k)
    k=G(p,(0,1.6815,.108),(.0095,.0105,.02),False); D['hump']=mk(0,0,.0058*k)
    k=G(p,(0,1.6565,.118),(.0135,.0105,.014),False); D['tip']=mk(x*.42*k,(y-1.6565)*.30*k,.0032*k)
    k=G(p,(0,1.6545,.122),(.0115,.0095,.013),False); D['nDrop']=mk(0,-.0068*k,.001*k)
    k=G(p,(0,1.676,.110),(.017,.013,.02),False); D['bent']=mk(.0050*k)
    k=G(p,(0,1.6975,.100),(.0085,.0100,.02),False); D['nTop']=mk(0,0,.0055*k)
    # mouth
    m=np.exp(-((y-1.617)/.015)**2-((z-.095)/.035)**2)*np.exp(-(np.clip(ax-MC,0,1)/.012)**2); D['mW']=mk(x*m)
    q=np.clip(ax/MC,0,1.25); D['mC']=mk(-S*.0012*q**2*m*0,.0075*(q**1.6-.12)*m,-.0012*q**2*m); D['mS']=mk(0,.0060*np.clip(x/MC,-1.2,1.2)*m)
    k=G(p,(0,1.6225,.111),(.023,.0042,.012),False)*(1-lowerw(p,low)); D['lU']=mk(0,.0020*k,.0042*k)
    k=G(p,(0,1.6085,.110),(.021,.0048,.012),False)*lowerw(p,low); D['lL']=mk(0,-.0024*k,.0040*k)
    k=G(p,(0,1.6165,.112),(.024,.0085,.016),False); D['lOut']=mk(0,0,.0052*k)
    L=lowerw(p,low)*under(p)*sst(-.03,.045,z); th=.115; D['mO']=mk(0,-(z+.004)*th*L,-(1.652-y)*th*L*.9)+mk(0,0,0)
    # ears
    er=sst(.071,.0765,ax)*sst(-.036,-.028,z)*(1-sst(.020,.027,z))*sst(1.630,1.638,y)*(1-sst(1.704,1.712,y)) if ear is None else ear; c=np.array([.074,1.668,-.004]); D['ear']=mk(S*(ax-c[0])*er,(y-c[1])*er,(z-c[2])*er)
    k=er*sst(.008,-.022,z); D['earOut']=mk(S*.0080*k,0,.002*k); k=er*(x>0)*G(p,(.086,1.690,-.016),(.02,.007,.011),False); D['earBad']=mk(-.004*k,-.0075*k,.0095*k)
    hr=er; D['tuck']=mk(-S*np.clip(ax-.0745,0,1)*.80*hr)+D['crown']*-.03
    return D
def rugged(p,n):
    """The default face: heavier brow, once-broken nose, hollow cheeks, square jaw, weathered folds."""
    D=shapes(p,n); d=1.05*D['ridge']+.055*D['jaw']+.45*D['cheek']+.30*D['temple']+.42*D['chin']+.40*D['chinW']+.45*D['hump']+.32*D['bent']-.20*D['nW']-.075*D['lidU']+.55*D['bag']-.18*D['lU']-.10*D['lL']-.22*D['mC']+.35*D['nTop']-.12*D['tip']+.06*D['mW']
    x,y,z=p.T; ax=np.abs(x); S=sg(p)
    def mk(k,a): return k[:,None]*a
    k=G(p,(.047,1.640,.072),(.014,.018,.03)); d=d-mk(k*.0030,n)                         # hollow cheeks
    # fold from nose wing to mouth corner
    t=np.clip((1.650-y)/.034,0,1); fx=.0205+.0125*t; k=np.exp(-((ax-fx)/.0030)**2)*sst(1.612,1.624,y)*sst(1.655,1.645,y)*(z>.07); d=d-mk(k*.0011,n); k=np.exp(-((ax-fx-.0070)/.0050)**2)*sst(1.612,1.624,y)*sst(1.655,1.645,y)*(z>.07); d=d+mk(k*.0012,n)
    # frown lines and forehead lines
    k=np.exp(-((ax-.0065-.05*(y-1.708))/.0010)**2)*G(p,(.0065,1.7105,.10),(.01,.0075,.03)); d=d-mk(k*.0012,n)
    for y0,a in ((1.7285,.0004),(1.7385,.0005),(1.7485,.0003)): k=np.exp(-((y-y0-.0022*np.cos(ax*95+y0*50))/.0011)**2)*sst(.050,.030,ax)*(z>.05); d=d-mk(k*a,n)
    for i in range(3): yy=1.6905+(i-1)*(.0030+.22*np.clip(ax-.050,0,1)); k=np.exp(-((y-yy)/.0007)**2)*sst(.0485,.0510,ax)*sst(.0630,.0560,ax)*(z>.045); d=d-mk(k*.0006,n)   # crow's feet
    k=G(p,(0,1.5975,.105),(.016,.0024,.02),False); d=d-mk(k*.0012,n)                     # under the lip
    k=G(p,(0,1.6965,.098),(.0125,.0095,.022),False); d=d+mk(k,np.array([0,0,.0046]))      # the root of the nose is not a deep notch
    return d
