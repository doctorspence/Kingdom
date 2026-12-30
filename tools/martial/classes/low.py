"""hi cloth -> game mesh: fewer triangles, normals from the full cloth, shadows (AO) in the points"""
import sys,os; os.chdir('F:/Kingdom-Martial-source/work'); sys.path.insert(0,'.')
from cloth import *
from mathutils.kdtree import KDTree
O='../classes/'; name,target=argv()[0],int(argv()[1]); clear(); d=np.load(O+name+'_hi.npz'); Q_=d['q']; Q_=np.vstack([Q_[:,[0,1,2]],Q_[:,[0,2,3]]]) if name.startswith('hood') else Q_; o=from_faces('hi',G2B(d['v']),Q_)
def nor(o): a=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertex_normals.foreach_get('vector',a); return a.reshape(-1,3)
hood=name.startswith('hood'); hv,hn=verts(o),nor(o); m=None if hood else o.modifiers.new('d','DECIMATE')
if m: m.ratio=target/(len(d['q'])*2); m.use_collapse_triangulate=True
dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); lo=bpy.data.objects.new('lo',me); bpy.context.scene.collection.objects.link(lo); bpy.data.objects.remove(o)
v=verts(lo); t=np.empty(len(me.polygons)*3,np.int32); me.loops.foreach_get('vertex_index',t); t=t.reshape(-1,3); n0=None; kd=KDTree(len(hv)); [kd.insert(p,i) for i,p in enumerate(hv)]; kd.balance(); n=np.zeros_like(v)
for i,p in enumerate(v):
    for _,j,r in kd.find_n(p,5): n[i]+=hn[j]/(r+.002)
n/=np.linalg.norm(n,axis=1,keepdims=True)
if hood: fn=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); n=np.zeros_like(v); [np.add.at(n,t[:,k],fn) for k in range(3)]; n/=np.linalg.norm(n,axis=1,keepdims=True); r_=np.load(O+'robe_hi.npz'); from_faces('robe',G2B(r_['v']),r_['q'])      # its shadow where it lies on the habit
b=np.load('body1.npz'); mesh_from('body',G2B(b['vs']),b['li'],b['ls'],b['lt'])
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=64; w=bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=.16
me.normals_split_custom_set_from_vertices(n.tolist()); ca=me.color_attributes.new('ao','FLOAT_COLOR','CORNER'); me.color_attributes.active_color=ca; me.materials.append(bpy.data.materials.new('m')); sc.render.bake.target='VERTEX_COLORS'
bpy.ops.object.select_all(action='DESELECT'); lo.select_set(True); bpy.context.view_layer.objects.active=lo; bpy.ops.object.bake(type='AO'); c=np.empty(len(me.loops)*4,np.float32); ca.data.foreach_get('color',c); c=c.reshape(-1,4)[:,0]; li=t.ravel(); ao=np.bincount(li,c,len(v))/np.maximum(np.bincount(li,minlength=len(v)),1)
print('low',len(v),len(t),'ao',ao.mean()); np.savez(O+name+'_lo.npz',v=B2G(v),n=B2G(n),t=t,ao=ao)
