import re,subprocess,glob,os
from PIL import Image,ImageDraw,ImageFont
src=open('F:/Kingdom-Martial-Human/game/characters/faces/face_parts.gd',encoding='utf8').read()
order=re.findall(r'"(\w+)"',re.search(r'const ORDER[^=]*= \[(.*?)\]',src,re.S).group(1)); picks={}
for k,b in re.findall(r'"(\w+)": \[(\[.*\])\]',src[src.index('const PICKS'):src.index('const PICKS')+1500]): picks[k]=[(int(a),n) for a,n in re.findall(r'\[(\d+), "([^"]+)"\]',b)]
base={'hair':14}; codes=[];cells=[]
for row in('shape','brow','nose','hair','beard'):
    for a,n in picks[row]:
        c=dict(base); c[row]=a; codes.append('.'.join(str(c.get(k,0)) for k in order)+'.0.1'); cells.append((row,n))
print(len(codes)); open('choices.txt','w').write('\n'.join(codes))
import sys
if len(sys.argv)>1:
    S='appdata/Godot/app_userdata/Kingdom/shots/'; w=330; h=412; rows=[r for r in('shape','brow','nose','hair','beard')]; T={'shape':'FACE SHAPE','brow':'EYEBROWS','nose':'NOSE','hair':'HAIR','beard':'BEARD'}
    im=Image.new('RGB',(8*w,5*(h+44)),(16,16,16)); d=ImageDraw.Draw(im); f=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',22); i=0
    for r,row in enumerate(rows):
        d.text((8,r*(h+44)+8),T[row],font=f,fill=(255,220,150))
        for c,(a,n) in enumerate(picks[row]):
            p=Image.open(f'{S}portrait_ch{i//8}_{i%8*3+1}.png').convert('RGB').resize((w,h),Image.LANCZOS); im.paste(p,(c*w,r*(h+44)+44)); d.text((c*w+10,r*(h+44)+44+h-36),n,font=f,fill=(255,255,255),stroke_width=3,stroke_fill=(0,0,0)); i+=1
    im.save('report/choices.png'); print(im.size)
