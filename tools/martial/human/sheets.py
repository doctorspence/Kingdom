from PIL import Image,ImageDraw,ImageFont; import numpy as np,os
S='appdata/Godot/app_userdata/Kingdom/shots/inspect_'; os.makedirs('report',exist_ok=True); F=lambda s:ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',s)
I=lambda t,v:Image.open(f'{S}{t}_{v}.png').convert('RGB')
def pair(name,rows,w=640,crop=None):
    h=w*5//4; W=sum(1 for _ in rows[0])*(w*2+16); im=Image.new('RGB',(W-16,len(rows)*(h+16)-16),(12,12,12)); d=ImageDraw.Draw(im)
    for r,row in enumerate(rows):
        for c,v in enumerate(row):
            for k,(t,l) in enumerate((('old','BEFORE'),('new','AFTER'))):
                p=I(t,v)
                if crop: p=p.crop(crop)
                x,y=c*(w*2+16)+k*w,r*(h+16); im.paste(p.resize((w,h),Image.LANCZOS),(x,y)); d.text((x+16,y+12),l,font=F(30),fill=(255,220,150) if k else (190,190,190),stroke_width=3,stroke_fill=(0,0,0))
    im.save(f'report/{name}.png'); print(name,im.size)
pair('before_after_face',[['face_front','face_three_quarter']],720); pair('before_after_sides',[['face_profile','hair_rear']],720); pair('before_after_light',[['face_day','face_overcast'],['face_torch','face_indoor']],560); pair('before_after_hands',[['hand_back','hand_day']],600); pair('before_after_body',[['full_front','full_side','full_rear']],440,(220,60,860,1300-440))
def grid(name,vs,c,w):
    h=w*5//4; im=Image.new('RGB',(c*w,-(-len(vs)//c)*h))
    for i,v in enumerate(vs): im.paste(I('new',v).resize((w,h),Image.LANCZOS),(i%c*w,i//c*h))
    im.save(f'report/{name}.png')
grid('equipment',['mail_full','mail_face','mail_no_helmet','leather_full','gameplay','gameplay_mail'],3,700)
