"""The tier 2 weapons, from their own game models (export_models.gd) in the shared look of these pictures.
blender -b -P tier2.py -- sheet.png [samples] [percent], with the .glb files in the sheet's folder"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import bmesh

SIZES = {  # item: cells wide, cells high
    'item_unsworn_longsword': (1, 3), 'item_unsworn_shield': (2, 3), 'item_unsworn_greatsword': (1, 4),
    'item_reaver_greataxe': (1, 4), 'item_reaver_axe': (1, 3), 'item_reaver_maul': (1, 4),
    'item_hartshorn_longbow': (2, 4), 'item_hartshorn_shortbow': (2, 3), 'item_hartshorn_spear': (1, 4),
    'item_sootsteel_dagger': (1, 2), 'item_sootsteel_hooked_knife': (1, 2), 'item_sootsteel_shortsword': (1, 3)}

SOOT = mat('soot', (.008, .008, .008), (.030, .029, .027), .62, .35, (.13, .125, .115), scratch=.25, rust=.10, bump=.25)
WORN = mat('worn', (.10, .10, .098), (.20, .20, .19), .42, .8, (.42, .41, .38), scratch=.3, bump=.1)
YEW = mat('yew', (.050, .020, .009), (.135, .062, .026), .6, 0, (.24, .13, .06), grain=(7, 7, .9), bump=.5)
SAP = mat('sap', (.20, .135, .068), (.40, .29, .16), .62, 0, (.5, .38, .22), grain=(7, 7, .9), bump=.4)
BARE = mat('bare', (.085, .062, .036), (.19, .145, .09), .8, 0, grain=(7, 7, .9), bump=.6)
EDGE = mat('edge', (.30, .305, .30), (.52, .52, .50), .3, .9, (.80, .79, .74), scratch=.3, bump=.08)
FIELD = mat('field', (.030, .042, .055), (.075, .098, .118), .7, 0, (.20, .17, .12), grain=(6, 6, .8), bump=.5, scratch=.3)
STAIN = mat('stain', (.018, .018, .008), (.045, .043, .02), .35, 0, bump=.3)
INLAY = mat('inlay', (.36, .35, .31), (.60, .58, .51), .4, .75, (.85, .82, .72), scratch=.3, bump=.15)
FADED = mat('faded', (.075, .050, .020), (.19, .135, .062), .92, 0, bump=.6, noise_size=16)
BARK = mat('bark', (.085, .022, .013), (.20, .062, .036), .55, 0, (.32, .16, .09), scratch=.3, bump=.4)
HORN = mat('horn', (.018, .013, .010), (.065, .048, .034), .35, 0, (.16, .12, .08), bump=.3)
PALE = mat('pale', (.17, .145, .10), (.33, .29, .21), .75, 0, (.22, .15, .09), grain=(6, 6, .8), bump=.5, scratch=.3)
LOOK = {'inlay': INLAY, 'latten': BRASS, 'cloth_faded': FADED, 'bark_red': BARK, 'horn_dark': HORN, 'shield_field_pale': PALE,
        'cold_steel': STEEL, 'honed_edge': EDGE, 'worn_edge': WORN, 'dark_steel': IRON, 'reaver_iron': IRON, 'soot_steel': SOOT,
        'leather_dark': DARK_LEATHER, 'leather': LEATHER, 'rawhide': LEATHER, 'ash_wood': PALE_WOOD, 'wood_dark': WOOD, 'oak_block': WOOD,
        'wood_scraped': BARE, 'yew_sap': SAP, 'yew_heart': YEW, 'antler': BONE, 'sinew': CORD, 'shield_field': FIELD, 'venom_stain': STAIN}


def model(name, folder, w, h):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(folder, name + '.glb'))
    bpy.context.view_layer.update()
    new = set(bpy.data.objects) - before
    parts = [o for o in new if o.type == 'MESH']
    P = [o.matrix_world @ v.co for o in parts for v in o.data.vertices]
    lo = Vector(min(p[i] for p in P) for i in range(3))
    hi = Vector(max(p[i] for p in P) for i in range(3))
    k = min((w - .1) / (hi.x - lo.x), (h - .16) / (hi.z - lo.z))
    M = Matrix.Scale(k, 4) @ Matrix.Translation(-(lo + hi) / 2)
    for o in parts:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.transform(M @ o.matrix_world)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges:
            e.smooth = len(e.link_faces) != 2 or e.calc_face_angle(0) < math.radians(32)
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        for m in o.data.materials:
            me.materials.append(LOOK[m.name.split('.')[0]])
        col.objects.link(bpy.data.objects.new(name, me))
    for o in new:
        bpy.data.objects.remove(o)


def make():
    folder = os.path.dirname(os.path.abspath(sys.argv[sys.argv.index('--') + 1]))
    for name, (w, h) in SIZES.items():
        with item(name, w, h):
            model(name, folder, w, h)


if __name__ == '__main__':
    run(make)
