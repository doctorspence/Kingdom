import sys; sys.path.insert(0,'.')
from bu import *; from rigdef import *
d=np.load('uv_in.npz'); ids=sorted({int(k.split('|')[0]) for k in d.files}); clear(); res={}; dens={'boot':1.15,'sole':.45,'leather':1.0,'leather2':1.15,'leather3':1.05,'shirt':1.0,'cowl':1.0,'cloak':1.0,'trousers':.9,'wrap':1.0,'linen':1.0,'red':1.15,'rope':.8,'iron':1.1,'bronze':1.4,'wood':1.2}
for st in ('cloth','gear'):
    obs=[]; bpy.ops.object.select_all(action='DESELECT')
    for i in ids:
        s,mode,mat=d[f'{i}|m']; 
        if s!=st: continue
        t=d[f'{i}|t']; v=d[f'{i}|v']; me=bpy.data.meshes.new(str(i)); me.from_pydata(G2B(v).tolist(),[],t.tolist()); o=bpy.data.objects.new(str(i),me); bpy.context.scene.collection.objects.link(o); uv=me.uv_layers.new(name='u'); a=me.attributes.new('pid','INT','FACE'); a.data.foreach_set('value',np.full(len(t),i,np.int32)); a=me.attributes.new('fid','INT','FACE'); a.data.foreach_set('value',np.arange(len(t),dtype=np.int32)); bpy.context.view_layer.objects.active=o; o.select_set(True)
        if f'{i}|cuv' in d.files: uv.data.foreach_set('uv',(d[f'{i}|cuv']*float(dens[mat])).astype(np.float32).ravel())
        elif mode=='grid': uv.data.foreach_set('uv',(d[f'{i}|uv'][t.ravel()]*float(dens[mat])).astype(np.float32).ravel())
        else:
            # weld doubled seam points so islands stay whole
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.uv.smart_project(angle_limit=math.radians(80 if mat in('shirt','trousers') else 66),island_margin=0.001,area_weight=.3,correct_aspect=False,scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
            # bring the islands to metres
            n=len(me.loops); u=np.zeros(n*2,np.float32); me.uv_layers[0].data.foreach_get('uv',u); u=u.reshape(-1,2); vi=np.zeros(n,int); me.loops.foreach_get('vertex_index',vi); co=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)[vi].reshape(-1,3,3); uu=u.reshape(-1,3,2); a3=np.linalg.norm(np.cross(co[:,1]-co[:,0],co[:,2]-co[:,0]),axis=1).sum(); a2=np.abs((uu[:,1,0]-uu[:,0,0])*(uu[:,2,1]-uu[:,0,1])-(uu[:,1,1]-uu[:,0,1])*(uu[:,2,0]-uu[:,0,0])).sum(); me.uv_layers[0].data.foreach_set('uv',(u*np.sqrt(a3/a2)*float(dens[mat])).ravel())
        o.select_set(False); obs.append(o)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join(); o=bpy.context.object; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(udim_source='CLOSEST_UDIM',rotate=True,rotate_method='AXIS_ALIGNED',scale=True,margin_method='FRACTION',margin=.0018,shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT'); me=o.data; n=len(me.loops); u=np.zeros(n*2,np.float32); me.uv_layers[0].data.foreach_get('uv',u); u=u.reshape(-1,3,2); pid=np.zeros(len(me.polygons),np.int32); me.attributes['pid'].data.foreach_get('value',pid); fid=pid.copy(); me.attributes['fid'].data.foreach_get('value',fid); vi=np.zeros(n,int); me.loops.foreach_get('vertex_index',vi)
    # corner order can start elsewhere after the weld: match by position
    co=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)[vi].reshape(-1,3,3)
    for i in np.unique(pid):
        m=pid==i; t=d[f'{i}|t']; full=np.zeros((len(t),3,2),np.float32); c0=G2B(d[f'{i}|v'])[t.ravel()].reshape(-1,3,3)[fid[m]]; uu=u[m]; cc=co[m]; best=None; e=[np.linalg.norm(np.roll(cc,-k,1)-c0,axis=2).sum(1) for k in range(3)]; k=np.argmin(e,0); full[fid[m]]=np.stack([np.roll(uu,-r,1) for r in range(3)],0)[k,np.arange(len(k))]; res[str(i)]=full
    a2=np.abs((u[:,1,0]-u[:,0,0])*(u[:,2,1]-u[:,0,1])-(u[:,1,1]-u[:,0,1])*(u[:,2,0]-u[:,0,0])).sum()/2; print(st,'faces',len(pid),'uv used',round(float(a2),3),'range',u.min().round(3),u.max().round(3)); bpy.data.objects.remove(o)
np.savez('uv_out.npz',**res)
