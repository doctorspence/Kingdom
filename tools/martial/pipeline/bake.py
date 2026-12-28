import sys; sys.path.insert(0,'.')
from bu import *; from rigdef import *
import pickle,time
ST=argv()[0]; R=2048; F=pickle.load(open('final.pkl','rb')); BM=np.load('BM.npy'); clear(); sc=bpy.context.scene; sc.render.engine='CYCLES'; cy=sc.cycles
p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='CUDA'; p.get_devices()
for d in p.devices: d.use=d.type=='CUDA'
cy.device='GPU'; cy.samples=96; sc.render.bake.margin=10; sc.render.bake.use_clear=False; w=bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=.22
nim=bpy.data.images.new('n',R,R,float_buffer=True,alpha=True,is_data=True); nim.generated_color=(.5,.5,1,0); aim=bpy.data.images.new('a',R,R,float_buffer=True,alpha=True,is_data=True); aim.generated_color=(1,1,1,0)
m=bpy.data.materials.new('low'); m.use_nodes=True; tn=m.node_tree.nodes.new('ShaderNodeTexImage'); m.node_tree.nodes.active=tn; plain=bpy.data.materials.new('p')
def low(f,name):
    o=mesh_from(name,G2B(f['vs']),f['t'].ravel(),np.arange(len(f['t']))*3,np.full(len(f['t']),3),mat=m); me=o.data; uv=me.uv_layers.new(name='u'); uv.data.foreach_set('uv',f['uv'][f['t'].ravel()].astype(np.float32).ravel()); me.normals_split_custom_set_from_vertices(G2B(f['n']).tolist()); return o
def high(v,t,sub=0):
    o=mesh_from('hi',G2B(v),t.ravel(),np.arange(len(t))*3,np.full(len(t),3),mat=plain)
    if sub: s=o.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=sub
    return o
def join(fs):
    o=0; r=dict(vs=[],t=[],uv=[],n=[])
    for f in fs: r['vs'].append(f['vs']);r['t'].append(f['t']+o);r['uv'].append(f['uv']);r['n'].append(f['n']);o+=len(f['vs'])
    return {k:np.concatenate(v) for k,v in r.items()}
def bake(o,his,ao=True,nor=True,ext=.010,ray=.030):
    bpy.ops.object.select_all(action='DESELECT'); 
    for h in his: h.select_set(True)
    o.select_set(True); bpy.context.view_layer.objects.active=o; b=sc.render.bake; b.use_selected_to_active=bool(his); b.cage_extrusion=ext; b.max_ray_distance=ray
    if nor and his: tn.image=nim; cy.samples=8; bpy.ops.object.bake(type='NORMAL')
    if ao: tn.image=aim; cy.samples=96; bpy.ops.object.bake(type='AO')
def ghost(o):
    for a in('visible_diffuse','visible_glossy','visible_transmission','visible_shadow','visible_volume_scatter'): setattr(o,a,False)
t0=time.time(); mine=[f for f in F if f['set']==ST and not f['mirror'] and f['mat']!='braies']
if ST=='skin':
    d=np.load('body_h2.npz'); h=mesh_from('hi',G2B(d['vs']),d['li'],d['ls'],d['lt'],mat=plain); o=low(join(mine),'lo'); ghost(o); bake(o,[h],ext=.006,ray=.016)
else:
    groups={}
    for f in mine:
        k=f['hi'] or f['hirest'] or 'rest'
        groups.setdefault(k,[]).append(f)
    # everything worn, as shadow casters: the outer clothes see it all, trousers and boots only each other
    d=np.load('body0.npz'); body=mesh_from('bod',G2B(d['vs']),d['li'],d['ls'],d['lt'],mat=plain); cast=[(f,low(f,'c')) for f in F if f['set']!='skin' and f['mat']!='braies' and not f['hi']]; his={}
    for f in F:
        if f['hi'] and f['hi']!='body' and f['hi'] not in his: q=np.load(f['hi']); his[f['hi']]=(f,high(q['v'],q['t'],1))
    print('scene',round(time.time()-t0,1))
    for k,fs in groups.items():
        under=fs[0]['piece'] in('trousers','trousers_top','boots'); 
        for f,o in cast: o.hide_render=(under and f['piece']!='boots') or any(f is g for g in fs)
        for n,(f,o) in his.items(): o.hide_render=(under and f['piece'] not in('trousers','trousers_top'))
        o=low(join(fs),'lo')
        if k=='rest': bake(o,[])
        else:
            ghost(o)
            if fs[0]['hirest']:
                q=np.load(k); from_rest=np.load('body0.npz'); v=q['v']; 
                # carry the dense boot from the rest pose with the light one's bone weights
                g=fs[0]; vr=g['vr']; import mathutils; kd=mathutils.kdtree.KDTree(len(vr)); [kd.insert(x,i) for i,x in enumerate(vr.tolist())]; kd.balance(); W=np.zeros((len(v),g['W'].shape[1]))
                for i,x in enumerate(v.tolist()):
                    for co,j,dd in kd.find_n(x,4): W[i]+=g['W'][j]/(dd+.002)
                W/=W.sum(1,keepdims=True); h=high(skin(v,W,BM),q['t'],0)
            else: h=his[k][1]; h.hide_render=False
            thick=k in('cloak2.npz','cowl1.npz') or k.startswith('sash'); bake(o,[h],ext=.008 if not thick else .007,ray=.022)
            if fs[0]['hirest']: bpy.data.objects.remove(h)
        bpy.data.objects.remove(o); print(k,len(fs),round(time.time()-t0,1),flush=True)
for im,n in((nim,'n'),(aim,'a')):
    a=np.zeros(R*R*4,np.float32); im.pixels.foreach_get(a); np.save(f'bk_{ST}_{n}.npy',a.reshape(R,R,4)[::-1,:,:(3 if n=='n' else 1)].astype(np.float16)); 
print('done',round(time.time()-t0,1))
