import sys; sys.path.insert(0,'.')
from bu import *; from rigdef import *
import mathutils
def body_collider(thick=.004,level=1,push=0.0):
    d=np.load(f'body{level}.npz'); o=mesh_from('body',G2B(d['vs']),d['li'],d['ls'],d['lt']); m=o.modifiers.new('c','COLLISION'); o.collision.thickness_outer=thick; o.collision.cloth_friction=12; o.collision.damping=.6; return o
def collider(name,v,f,thick=.003):
    o=from_faces(name,G2B(v),f); o.modifiers.new('c','COLLISION'); o.collision.thickness_outer=thick; o.collision.cloth_friction=10; return o
def quads(o,n,seed=0):
    bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.object.quadriflow_remesh(use_mesh_symmetry=False,use_preserve_boundary=True,mode='FACES',target_faces=n,seed=seed); return bpy.context.view_layer.objects.active
def verts(o,ev=False):
    if ev: dg=bpy.context.evaluated_depsgraph_get(); e=o.evaluated_get(dg); me=e.to_mesh()
    else: me=o.data
    v=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',v); return v.reshape(-1,3)
def faces(o):
    me=o.data; li=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',li); ls=np.empty(len(me.polygons),np.int32); me.polygons.foreach_get('loop_start',ls); lt=np.empty(len(me.polygons),np.int32); me.polygons.foreach_get('loop_total',lt); return li,ls,lt
def sim(o,pin=None,frames=40,grow=0.0,mass=.25,tension=12,bend=.4,press=0,cinch=None,cinch_frames=(1,16),selfc=False,quality=6,damp=5,grav=1.0,dist=.003,seq=None):
    sc=bpy.context.scene; sc.frame_start=1; sc.frame_end=frames; sc.gravity=(0,0,-9.81*grav)
    if cinch is not None:
        o.shape_key_add(name='Basis'); k=o.shape_key_add(name='c'); k.data.foreach_set('co',np.asarray(cinch,np.float32).ravel())
        k.value=0; k.keyframe_insert('value',frame=cinch_frames[0]); k.value=1; k.keyframe_insert('value',frame=cinch_frames[1])
    m=o.modifiers.new('cl','CLOTH'); s=m.settings; s.quality=quality; s.mass=mass; s.tension_stiffness=s.compression_stiffness=tension; s.shear_stiffness=tension*.4; s.bending_model='ANGULAR'; s.bending_stiffness=bend; s.tension_damping=s.compression_damping=s.shear_damping=damp; s.bending_damping=.5; s.air_damping=2
    s.shrink_min=-grow
    if pin is not None:
        g=o.vertex_groups.new(name='pin')
        for i,w in enumerate(pin):
            if w>0: g.add([i],float(w),'REPLACE')
        s.vertex_group_mass='pin'; s.pin_stiffness=5
    c=m.collision_settings; c.collision_quality=3; c.distance_min=dist; c.use_self_collision=selfc; c.self_distance_min=.004
    m.point_cache.frame_start=1; m.point_cache.frame_end=frames
    for f in range(1,frames+1): sc.frame_set(f)
    return verts(o,True)
