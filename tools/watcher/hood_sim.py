"""Blender: the Watcher's hood and shoulder cape, one garment draped over the player's sculpted body (arms lowered). -> hood_hi.npz"""
import sys,os; os.chdir('F:/Kingdom-Martial-source/work'); sys.path.insert(0,'.')
from cloth import *
import openvdb
from mathutils.kdtree import KDTree
O='F:/Kingdom-Watcher-source/'
clear(); d=np.load('body1.npz'); V=d['vs'].astype(float); W=d['W']; T=tris(d['li'],d['ls'],d['lt'])
n=np.zeros_like(V); f=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])
for k in range(3): np.add.at(n,T[:,k],f)
n/=np.linalg.norm(n,axis=1,keepdims=True)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# what it hangs on: coat and mail on the trunk and arms, bare head
out=.012+.036*ss(1.56,1.47,V[:,1]); col=V+n*out[:,None]
o=mesh_from('body',G2B(col),d['li'],d['ls'],d['lt']); o.modifiers.new('c','COLLISION'); o.collision.thickness_outer=.004; o.collision.cloth_friction=14
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def ell(p,c,r): q=(p-c)/r; l=np.linalg.norm(q,axis=1); return (l-1)*np.min(r)
def cone(p,a,b,ra,rb):
    a,b=np.array(a),np.array(b); ab=b-a; t=np.clip(((p-a)@ab)/(ab@ab),0,1); return np.linalg.norm(p-a-t[:,None]*ab,axis=1)-(ra+(rb-ra)*t)
def skirt(p,ys,hw,hf,cz):
    y=p[:,1]; a=np.interp(y,ys,hw); b=np.interp(y,ys,hf); z=p[:,2]-np.interp(y,ys,cz); return (np.hypot(p[:,0]/a,z/b)-1)*np.minimum(a,b)
h=.009; lo=np.array([-.61,1.0,-.38]); hi=np.array([.61,1.98,.36]); ax=[np.arange(l,u,h) for l,u in zip(lo,hi)]; g=np.stack(np.meshgrid(*ax,indexing='ij'),-1); s=g.shape[:3]; p=g.reshape(-1,3)
head=ell(p,np.array([0,1.715,.026]),np.array([.128,.150,.205]))
head=smin(head,cone(p,(0,1.66,.02),(0,1.52,-.01),.122,.135),.05)
peak=cone(p,(0,1.79,-.03),(0,1.875,-.150),.082,.020); head=smin(head,peak,.06)
ys=[1.02,1.12,1.22,1.32,1.40,1.46,1.51,1.56,1.60]
m=skirt(p,ys,[.575,.545,.500,.430,.348,.268,.190,.140,.10],[.285,.276,.262,.244,.218,.190,.165,.140,.10],[-.03]*9)
m=np.maximum(m,p[:,1]-1.60)
F=smin(head,m,.045).reshape(s)
G=openvdb.FloatGrid(9.); G.copyFromArray(F.astype(np.float64)); _,q=G.convertToQuads(isovalue=0.); v=_*h+lo
th=np.arctan2(v[:,0],v[:,2]+.03)
hem=1.105+.030*np.sin(2*th+.7)-.030*np.cos(th)+.012*np.sin(5*th+1)          # a crooked hem, longer in front
zc=np.interp(v[:,1],[1.515,1.55,1.60,1.68,1.76,1.84],[.150,.100,.120,.160,.190,.204])   # the face opening
bad=(v[:,1]<hem)|((v[:,2]>zc)&(v[:,1]>1.515)&(np.abs(v[:,0])<.16)); q=q[~bad[q].any(1)]
l=np.arange(len(v))
while True:
    k=l[q].min(1); l2=l.copy(); np.minimum.at(l2,q.ravel(),np.repeat(k,4)); l2=l2[l2]
    if (l2==l).all(): break
    l=l2
b=np.bincount(l[q[:,0]]).argmax(); q=q[l[q[:,0]]==b]; u,i=np.unique(q,return_inverse=True); v=v[u]; q=i.reshape(-1,4)
e=np.sort(np.vstack([q[:,[k,(k+1)%4]] for k in range(4)]),1); al,c=np.unique(e,axis=0,return_counts=True); bd=al[c==1]; isb=np.zeros(len(v),bool); isb[bd]=True
def relax(v,e,m,k=.5):
    a=np.zeros_like(v); c=np.zeros(len(v)); np.add.at(a,e[:,0],v[e[:,1]]); np.add.at(a,e[:,1],v[e[:,0]]); np.add.at(c,e.ravel(),1); r=v.copy(); mm=np.broadcast_to(m,(len(v),)).astype(float); r+=(k*mm)[:,None]*(a/np.maximum(c,1)[:,None]-v); return r
for _ in range(14): v=relax(v,al,~isb); v=relax(v,bd,isb)
fn=np.cross(v[q[:,2]]-v[q[:,0]],v[q[:,3]]-v[q[:,1]])
if (fn*(v[q].mean(1)-[0,1.35,-.02])).sum()<0: q=q[:,::-1]
v0=v+.0022*np.sin(v[:,[2,0,1]]*37+[1,2,3])
# extra width in the shoulder cape turns into folds as it falls
r_=1+.035*np.sin(11*np.arctan2(v0[:,0],v0[:,2]+.03)+3*np.sin(2*np.arctan2(v0[:,0],v0[:,2]+.03)))*ss(1.42,1.16,v0[:,1]); v0[:,0]*=r_; v0[:,2]=(v0[:,2]+.03)*r_-.03
o=from_faces('hood',G2B(v0),q); y=v0[:,1]
brim=np.exp(-((v0[:,2]-np.interp(y,[1.515,1.55,1.60,1.68,1.76,1.84],[.150,.100,.120,.160,.190,.204]))/.02)**2)*(y>1.60)
pin=np.clip(.10*ss(1.56,1.70,y)+.35*brim+.12*np.exp(-((y-1.50)/.03)**2),0,1)
r=sim(o,pin,frames=int(argv()[0]) if argv() else 44,mass=.10,tension=22,bend=3.0,quality=6,damp=7,dist=.004); w=B2G(r)
for _ in range(3): w=relax(w,al,~isb,.4)
print('hood',len(w),len(q),'nan',np.isnan(w).sum(),w.min(0).round(3),w.max(0).round(3)); np.savez(O+'hood_hi.npz',v=w,q=q,v0=v,bd=bd)
# look at it: four sides, plain clay
bpy.data.objects.remove(bpy.data.objects['hood']); 
hd=np.load('hd.npz')
def obj(name,v,f,c):
    x=from_faces(name,G2B(v),f); x.data.polygons.foreach_set('use_smooth',[True]*len(x.data.polygons)); mt=bpy.data.materials.new(name); mt.diffuse_color=(*c,1); x.data.materials.append(mt); return x
o2=obj('h2',w,q,(.25,.27,.22)); o2.modifiers.new('s','SOLIDIFY').thickness=.004
bpy.data.objects['body'].hide_render=True; obj('b2',V,T,(.75,.55,.45))
sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='STUDIO'; sc.display.shading.color_type='MATERIAL'; sc.display.shading.show_cavity=True; sc.display.shading.show_shadows=True; sc.render.resolution_x=560; sc.render.resolution_y=640; sc.frame_set(1)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=70
import math
for i,a in enumerate([0,40,90,180]):
    t=math.radians(a); at=mathutils.Vector((0,.02,1.50)); pos=at+mathutils.Vector((math.sin(t)*2.3,-math.cos(t)*2.3,.15)); cam.location=pos; cam.rotation_euler=(at-pos).to_track_quat('-Z','Y').to_euler(); sc.render.filepath=O+f'clay_{i}.png'; bpy.ops.render.render(write_still=True)
