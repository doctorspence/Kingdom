import bpy, numpy as np, math, os
from mathutils import Vector, Matrix
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mesh_from(name,v,li,ls,lt,mat=None,smooth=True):
    me=bpy.data.meshes.new(name)
    me.vertices.add(len(v)); me.vertices.foreach_set('co',np.asarray(v,np.float32).ravel())
    me.loops.add(len(li)); me.loops.foreach_set('vertex_index',np.asarray(li,np.int32))
    me.polygons.add(len(ls)); me.polygons.foreach_set('loop_start',np.asarray(ls,np.int32))
    if smooth: me.polygons.foreach_set('use_smooth',np.ones(len(ls),bool))
    me.update(calc_edges=True); me.validate()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    if mat: me.materials.append(mat)
    return o
def from_faces(name,v,f,**k):
    f=[list(x) for x in f]
    li=[i for x in f for i in x]; lt=[len(x) for x in f]; ls=np.concatenate([[0],np.cumsum(lt)[:-1]])
    return mesh_from(name,v,li,ls,lt,**k)
def workbench(path,views,res=(700,900),color='MATERIAL',ortho=2.0,cavity=True,light='STUDIO'):
    """views: list of (yaw_deg from front(-Y), pitch_deg, target(x,y,z), ortho_scale)"""
    sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'
    sh=sc.display.shading; sh.light=light; sh.color_type=color; sh.show_cavity=cavity
    if light=='STUDIO': sh.cavity_type='BOTH'
    sc.display.render_aa='8'
    sc.render.resolution_x,sc.render.resolution_y=res; sc.render.film_transparent=False
    w=bpy.data.worlds.new('w'); sc.world=w; w.color=(.12,.12,.13)
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
    cam.data.type='ORTHO'
    out=[]
    for i,(yaw,pitch,t,os_) in enumerate(views):
        y,p=math.radians(yaw),math.radians(pitch); d=Vector((math.sin(y)*math.cos(p),-math.cos(y)*math.cos(p),math.sin(p)))
        cam.location=Vector(t)+d*5; cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); cam.data.ortho_scale=os_
        sc.render.filepath=os.path.abspath(f'{path}_{i}.png'); bpy.ops.render.render(write_still=True); out.append(sc.render.filepath)
    return out
def argv():
    import sys
    return sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
