import sys; sys.path.insert(0,'.')
from bu import *
import os
D_=os.environ.get('SETDIR','plate'); d=np.load(D_+'/bake_in.npz'); R=int(os.environ.get('SHEET','2048')); clear(); sc=bpy.context.scene; sc.render.engine='CYCLES'; cy=sc.cycles
p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='CUDA'; p.get_devices()
for x in p.devices: x.use=x.type=='CUDA'
cy.device='GPU'; cy.samples=48; b=sc.render.bake; b.margin=6; b.use_clear=False; w=bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=.14
G=lambda v:np.c_[v[:,0],-v[:,2],v[:,1]]
im=bpy.data.images.new('a',R,R,float_buffer=True,is_data=True); im.generated_color=(1,1,1,1); m=bpy.data.materials.new('m'); m.use_nodes=True; n=m.node_tree.nodes.new('ShaderNodeTexImage'); n.image=im; m.node_tree.nodes.active=n; q=bpy.data.materials.new('p')
def mk(k,v,t,mt): return mesh_from(k,G(v),t.ravel(),np.arange(len(t))*3,np.full(len(t),3),mat=mt)
o=mk('lo',d['v'],d['t'],m); u=o.data.uv_layers.new(name='u'); uv=d['u'].copy(); uv[:,1]=1-uv[:,1]; li=np.empty(len(o.data.loops),int); o.data.loops.foreach_get('vertex_index',li); u.data.foreach_set('uv',uv[li].astype(np.float32).ravel()); o.data.normals_split_custom_set_from_vertices(G(d['n']).tolist())
mk('c',d['cv'],d['ct'],q); me=mk('mail',d['mv'],d['mt'],q); mk('b',d['bv'],d['bt'],q)
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='AO')
a=np.empty(R*R*4,np.float32); im.pixels.foreach_get(a); np.save(D_+'/ao.npy',a.reshape(R,R,4)[::-1,:,0]); print('ao mean',a.reshape(-1,4)[:,0].mean())

# the mail tiles, so its shadows are kept in the points: a second bake
M_=me.data; M_.normals_split_custom_set_from_vertices(G(d['mn']).tolist()); ca=M_.color_attributes.new('ao','FLOAT_COLOR','CORNER'); M_.color_attributes.active_color=ca; M_.color_attributes.render_color_index=0; b.target='VERTEX_COLORS'
bpy.ops.object.select_all(action='DESELECT'); me.select_set(True); bpy.context.view_layer.objects.active=me; bpy.ops.object.bake(type='AO')
c=np.empty(len(M_.loops)*4,np.float32); ca.data.foreach_get('color',c); c=c.reshape(-1,4)[:,0]; li=np.empty(len(M_.loops),int); M_.loops.foreach_get('vertex_index',li); n_=len(M_.vertices); q_=np.bincount(li,c,n_)/np.maximum(np.bincount(li,minlength=n_),1); np.save(D_+'/ao_mail.npy',q_); print('mail ao mean',q_.mean())
