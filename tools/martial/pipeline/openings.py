from rigdef import *
def sect(name,axis,val,cx,cz,tol=.012):
    v=np.load(f'{R}/{name}.v.npy'); f=np.load(f'{R}/{name}.f.npy'); T=v[f]
    # exact slice through triangles
    a=T[:,:,axis]-val; pts=[]
    for i,j in ((0,1),(1,2),(2,0)):
        m=(a[:,i]*a[:,j])<0; t=a[m,i]/(a[m,i]-a[m,j]); pts.append(T[m,i]+(T[m,j]-T[m,i])*t[:,None])
    p=np.concatenate(pts); o=[k for k in range(3) if k!=axis]; p=p[(p[:,0]>0.0)] if axis==1 else p[p[:,0]>0]
    if not len(p): return None
    r=np.hypot(p[:,o[0]]-cx,p[:,o[1]]-cz); return f'n{len(p)} r min {r.min():.3f} med {np.median(r):.3f} max {r.max():.3f}'
for n in ('armor_leather_boots.Mesh','armor_mystic_shoes.Mesh','old_hero_male.trousers','old_hero_male.boots','armor_leather_breeches.Mesh','armor_chainmail_legs.Mesh','armor_plate_legs.Mesh','armor_wizard_robe_bottom.Mesh'):
    for y in (.12,.2,.3,.36,.40,.42,.435,.5,.6): print(n,'y',y,sect(n,1,y,.092,-.015))
for n in ('armor_leather_gloves.Mesh','armor_leather_body.Mesh','armor_chainmail_body.Mesh','armor_mystic_robe_top.Mesh','armor_wizard_robe_top.Mesh','armor_platebody.Mesh','old_hero_male.bracers','old_hero_male.shirt','old_hero_bare.forearms','old_hero_bare.upper_arms','old_hero_bare.hands'):
    for x in (.28,.36,.43,.50,.60,.69,.715,.735,.76): print(n,'x',x,sect(n,0,x,1.441,-.068))
b=np.load('body0.npz'); vr=b['vr']
for y in (.12,.2,.3,.36,.40,.42,.435,.5,.6):
    m=(abs(vr[:,1]-y)<.008)&(vr[:,0]>0)&(vr[:,0]<.3); r=np.hypot(vr[m,0]-.092,vr[m,2]+.015); print('body y',y,r.min().round(3),r.max().round(3))
for x in (.28,.36,.43,.50,.60,.69,.715,.735,.76):
    m=abs(vr[:,0]-x)<.008; r=np.hypot(vr[m,1]-1.441,vr[m,2]+.068); print('body x',x,r.min().round(3),r.max().round(3))
