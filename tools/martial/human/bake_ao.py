import bpy,numpy as np,sys
H='F:/Kingdom-Martial-source/human_dec29/'
z=np.load(H+'ao_in.npz'); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene
def mesh(n,v,t,uv=None):
    m=bpy.data.meshes.new(n); m.from_pydata(v.tolist(),[],t.tolist()); 
    if uv is not None: l=m.uv_layers.new(name='u'); l.data.foreach_set('uv',uv[t.ravel()].astype(np.float32).ravel())
    m.polygons.foreach_set('use_smooth',[True]*len(t)); m.update(); o=bpy.data.objects.new(n,m); S.collection.objects.link(o); return o
g=lambda v:np.stack([v[:,0],-v[:,2],v[:,1]],1)
h=mesh('head',g(z['v']),z['t'],z['uv']); m=h.data; m.normals_split_custom_set_from_vertices(g(z['n']).tolist()); mesh('rest',g(z['bv']),z['bt'])
mt=bpy.data.materials.new('m'); mt.use_nodes=True; im=bpy.data.images.new('ao',2048,1536,float_buffer=True); nd=mt.node_tree.nodes.new('ShaderNodeTexImage'); nd.image=im; mt.node_tree.nodes.active=nd; m.materials.append(mt)
S.render.engine='CYCLES'; S.cycles.samples=int(sys.argv[-1]); S.world=bpy.data.worlds.new('w'); S.world.light_settings.distance=.07
try:
    p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='CUDA'; p.get_devices(); [setattr(d,'use',d.type=='CUDA') for d in p.devices]; S.cycles.device='GPU'
except Exception as e: print('cpu',e)
bpy.context.view_layer.objects.active=h; h.select_set(True); S.render.bake.margin=6; bpy.ops.object.bake(type='AO'); a=np.array(im.pixels[:]).reshape(1536,2048,4)[::-1,:,0]; np.save(H+'ao.npy',a.astype(np.float32)); print('ao',a.mean())
