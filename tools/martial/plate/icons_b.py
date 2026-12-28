import sys,glob,os; sys.path.insert(0,'.')
from bu import *
from mathutils import Vector
G=lambda v:np.c_[v[:,0],-v[:,2],v[:,1]]; clear(); sc=bpy.context.scene; sc.render.engine='CYCLES'; cy=sc.cycles; p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='CUDA'; p.get_devices()
for x in p.devices: x.use=x.type=='CUDA'
cy.device='GPU'; cy.samples=96; sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=512; sc.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.57,.62,1); w.node_tree.nodes['Background'].inputs[1].default_value=.9
def mat_(tex,vc):
    m=bpy.data.materials.new(tex); m.use_nodes=True; N,L=m.node_tree.nodes,m.node_tree.links; b=N['Principled BSDF']
    def im(f,cs):
        t=N.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(f)); t.image.colorspace_settings.name=cs; return t
    a=im(tex+'_albedo.png','sRGB'); o=im(tex+'_orm.png','Non-Color'); n=im(tex+'_normal.png','Non-Color'); s=N.new('ShaderNodeSeparateColor'); L.new(o.outputs[0],s.inputs[0]); L.new(s.outputs[1],b.inputs['Roughness']); L.new(s.outputs[2],b.inputs['Metallic']); nm=N.new('ShaderNodeNormalMap'); L.new(n.outputs[0],nm.inputs['Color']); L.new(nm.outputs[0],b.inputs['Normal'])
    if vc: v=N.new('ShaderNodeVertexColor'); v.layer_name='ao'; x=N.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs['Factor'].default_value=1; L.new(a.outputs[0],x.inputs[6]); L.new(v.outputs[0],x.inputs[7]); L.new(x.outputs[2],b.inputs['Base Color'])
    else: L.new(a.outputs[0],b.inputs['Base Color'])
    return m
mats={d:mat_(f'{d}/ktex/{s}',False) for d,s in(('plate','knightplate'),('mailset','normanmail'))}; mail=mat_('plate/ktex/knightmail',True)
for loc,e,s in(((-1.6,-2.4,3.2),150,1.1),((2.4,-1.8,1.6),50,1.6),((.6,2.2,2.6),55,1.)):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=s; o=bpy.data.objects.new('l',l); o.location=Vector(loc)+Vector((0,0,1)); sc.collection.objects.link(o); o.rotation_euler=(Vector((0,0,1.2))-o.location).to_track_quat('-Z','Y').to_euler()
c=bpy.data.cameras.new('c'); c.type='ORTHO'; co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); sc.camera=co
for f in sorted(glob.glob('../icons/*.npz')):
    d=np.load(f); t=d['t']; me=mesh_from('i',G(d['v']),t.ravel(),np.arange(len(t))*3,np.full(len(t),3),mat=mats[str(d['d'])]); D=me.data; D.materials.append(mail); D.polygons.foreach_set('material_index',d['m'].astype(np.int32)); u=D.uv_layers.new(name='u'); uv=d['u'].copy(); uv[:,1]=1-uv[:,1]; u.data.foreach_set('uv',uv[t.ravel()].astype(np.float32).ravel()); k=np.clip(.45+.65*d['k'],0,1); ca=D.color_attributes.new('ao','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.c_[k,k,k,k*0+1].astype(np.float32).ravel()); D.normals_split_custom_set_from_vertices(G(d['n']).tolist())
    helm='helm' in f; a=np.radians(28 if helm else 0); e=np.radians(6 if helm else 3); v=Vector((np.sin(a)*np.cos(e),-np.cos(a)*np.cos(e),np.sin(e))); q=v.to_track_quat('Z','Y'); R=np.array(q.to_matrix()); P=G(d['v'])@R; lo,hi=P.min(0),P.max(0); mid=R@((lo+hi)/2); co.rotation_euler=q.to_euler(); co.location=Vector(mid)+v*4; c.ortho_scale=float((hi-lo)[:2].max()*1.04); sc.render.filepath=os.path.abspath(f)[:-4]+'.png'; bpy.ops.render.render(write_still=True); bpy.data.objects.remove(me)
