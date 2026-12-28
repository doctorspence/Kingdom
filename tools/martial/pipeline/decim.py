import sys; sys.path.insert(0,'.')
from bu import *; from rigdef import *
# decim.py -- in.npz out.npz triangles ...
a=argv()
for i in range(0,len(a),3):
    clear(); d=np.load(a[i]); n=int(a[i+2]); o=mesh_from('m',G2B(d['v']),d['t'].ravel(),np.arange(len(d['t']))*3,np.full(len(d['t']),3)); bpy.context.view_layer.objects.active=o; o.select_set(True)
    m=o.modifiers.new('d','DECIMATE'); m.ratio=n/len(d['t']); m.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d'); me=o.data; v=np.zeros(len(me.vertices)*3); me.vertices.foreach_get('co',v); me.calc_loop_triangles(); t=np.zeros(len(me.loop_triangles)*3,int); me.loop_triangles.foreach_get('vertices',t); np.savez(a[i+1],v=B2G(v.reshape(-1,3)),t=t.reshape(-1,3)); print(a[i+1],len(t)//3)
