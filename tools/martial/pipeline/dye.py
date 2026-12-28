"""Which texel is which cloth, for the outfit colours of the character creator. -> tex/martial_cloth_dye.png (cloak, shirt, sash, trousers) and tex/martial_gear_dye.png (leather)"""
import pickle,numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt
from paint import raster,R
GROUPS={'cloth':[('cowl','cloak'),('shirt','linen'),('red',),('trousers',)],'gear':[('leather','leather2','leather3','boot')]}
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
if __name__=='__main__':
    A=pickle.load(open('final.pkl','rb'))
    for ST,G in GROUPS.items():
        F=[f for f in A if f['set']==ST and not f['mirror'] and f['mat']!='braies']; O,pid=raster(F,{'w':[f['uv'] for f in F]}); M=pid>=0; mt=np.array([f['mat'] if not(f['mat']=='linen' and f['piece']!='shirt') else 'none' for f in F]+['none'])[pid]
        i=distance_transform_edt(~M,return_distances=False,return_indices=True); mt=mt[i[0],i[1]]; alb=lin(np.asarray(Image.open(f'tex/martial_{ST}_albedo.png').convert('RGB'))/255.); out=np.zeros((R,R,4 if ST=='cloth' else 3),np.uint8)
        for k,names in enumerate(G):
            q=np.isin(mt,names); out[...,k]=q*255; c=alb[q&M]; print(ST,names,'linear mean',c.mean(0).round(4),'lum',(c@[.30,.59,.11]).mean().round(4))
        Image.merge('RGBA' if ST=='cloth' else 'RGB',[Image.fromarray(out[...,c]).resize((1024,1024),Image.BOX) for c in range(out.shape[2])]).save(f'tex/martial_{ST}_dye.png')   # channel by channel: the fourth is not see-through
