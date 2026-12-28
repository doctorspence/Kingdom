import numpy as np
M='F:/Kingdom-Martial-source/downloads/'
def load():
    v=[];vt=[];g=None;G={}
    for l in open(M+'makehuman_base/base.obj'):
        a=l.split()
        if not a: continue
        if a[0]=='v': v.append([float(x) for x in a[1:4]])
        elif a[0]=='vt': vt.append([float(x) for x in a[1:3]])
        elif a[0]=='g': g=a[1]
        elif a[0]=='f': G.setdefault(g,[]).append([[int(y) for y in x.split('/')[:2]] for x in a[1:]])
    q=np.array([f+[f[-1]]*(4-len(f)) for f in G['body']])-1; J={k[6:]:np.array(v)[np.unique(np.array([[x[0] for x in f] for f in fs])-1)].mean(0) for k,fs in G.items() if k.startswith('joint')}; return np.array(v),np.array(vt),q[...,0],q[...,1],J
if __name__=='__main__':
    from PIL import Image; from quick import *; v,vt,q,qt,J=load(); print({k:x.round(3).tolist() for k,x in J.items() if any(s in k for s in('eye','mouth','jaw','head','neck','lid'))}); h=q[(v[q][:,:,1].min(1)>5.9)&(np.abs(v[q][:,:,0]).max(1)<1.2)]; t=tri(h); print('head',v[np.unique(h)].min(0),v[np.unique(h)].max(0),len(h)); c=v[np.unique(h)]; c=(c.min(0)+c.max(0))/2
    w=(v[q][:,:,1].min(1)>6.3)&(v[q][:,:,2].min(1)>.2)&(np.abs(v[q][:,:,0]).max(1)<1); u=vt[qt[w]].reshape(-1,2); lo,hi=np.percentile(u,1,axis=0),np.percentile(u,99,axis=0); print('face uv',lo,hi); np.save('mhuv.npy',np.r_[lo,hi])
    import glob; I=[np.asarray(Image.fromarray(clay(v,t,y,c,200,W=420,H=520))) for y in(0,35)]
    for f in ['mindfront_aksel_skin/Aksel_Skin_diffuse.png','toigo_light_skin_male_ginger/young_lightskinned_male_diffuse_Ginger.png','toigo_light_skin_male_freckles/young_lightskinned_male_diffuse_Freckles.png','jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png']:
        im=Image.open(M+'makehuman_skins02/pack/skins/'+f).convert('RGB'); W,H=im.size; print(f,W,H); cr=im.crop((int(lo[0]*W),int((1-hi[1])*H),int(hi[0]*W),int((1-lo[1])*H))); print(cr.size); I.append(np.asarray(cr.resize((520,520))))
    Image.fromarray(np.hstack(I)).save('r/mh.png')
