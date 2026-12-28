import bpy, numpy as np, sys
out=sys.argv[sys.argv.index('--')+1]
for c in bpy.data.collections:
    if 'body_male_realistic' in c.name.lower() or 'Body Male' in c.name: print('COLL',c.name,[o.name for o in c.all_objects],(c.asset_data.license,c.asset_data.author) if c.asset_data else None)
o=bpy.data.objects['GEO-body_male_realistic']
print('mods',[(m.type,getattr(m,'total_levels',None)) for m in o.modifiers],'vg',[g.name for g in o.vertex_groups],'attrs',[(a.name,a.domain,a.data_type) for a in o.data.attributes],'uv',[u.name for u in o.data.uv_layers])
print('matrix',o.matrix_world)
d={}
sc=bpy.context.scene
def ev(level):
    for m in o.modifiers:
        if m.type=='MULTIRES': m.levels=level; m.render_levels=level; m.show_viewport=True
    dg=bpy.context.evaluated_depsgraph_get(); dg.update()
    e=o.evaluated_get(dg); me=e.to_mesh()
    v=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',v); v=v.reshape(-1,3)
    li=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',li)
    ls=np.empty(len(me.polygons),np.int32); me.polygons.foreach_get('loop_start',ls)
    lt=np.empty(len(me.polygons),np.int32); me.polygons.foreach_get('loop_total',lt)
    e.to_mesh_clear(); return v,li,ls,lt
if o.name not in sc.objects:
    sc.collection.objects.link(o)
for lv in (0,1,2):
    v,li,ls,lt=ev(lv); print('level',lv,v.shape,len(ls),v.min(0),v.max(0))
    d[f'v{lv}']=v; d[f'li{lv}']=li; d[f'ls{lv}']=ls; d[f'lt{lv}']=lt
me=o.data
for a in me.attributes:
    if a.name=='.sculpt_face_set':
        f=np.empty(len(me.polygons),np.int32); a.data.foreach_get('value',f); d['faceset']=f; print('facesets',np.unique(f))
if me.uv_layers:
    uv=np.empty(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); d['uv0']=uv.reshape(-1,2)
for s in 'LR':
    e=bpy.data.objects['GEO-body_male_realistic.eye.'+s]
    v=np.array([tuple(e.matrix_world@x.co) for x in e.data.vertices],np.float32); d['eye'+s]=v
    print('eye',s,v.min(0),v.max(0), e.parent)
np.savez_compressed(out,**d)
