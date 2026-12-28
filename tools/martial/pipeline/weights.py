import sys; sys.path.insert(0,'.')
from bu import *; from rigdef import *
clear(); d=np.load('male.npz')
o=mesh_from('b',d['v0'],d['li0'],d['ls0'],d['lt0'])
arm=bpy.data.armatures.new('a'); ao=bpy.data.objects.new('a',arm); bpy.context.scene.collection.objects.link(ao)
bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
B=lambda p:(p[0],-p[2],p[1])
for n in DEFORM:
    e=arm.edit_bones.new(n); e.head=B(H[n]); e.tail=B(H[CHILD[n]]) if n!='Head' else B(H['Head']+np.array([0,.2,.01]))
bpy.ops.object.mode_set(mode='OBJECT')
o.select_set(True); ao.select_set(True); bpy.context.view_layer.objects.active=ao
print(bpy.ops.object.parent_set(type='ARMATURE_AUTO'))
W=np.zeros((len(o.data.vertices),len(BN)),np.float32); names=[g.name for g in o.vertex_groups]
for v in o.data.vertices:
    for g in v.groups: W[v.index,IX[names[g.group]]]=g.weight
s=W.sum(1); print('unweighted',(s<.01).sum()); np.save('w0_heat.npy',W)
