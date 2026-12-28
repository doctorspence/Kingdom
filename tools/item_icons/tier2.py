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

DARK = mat('dark', (.060, .062, .066), (.150, .152, .156), .42, .85, (.42, .42, .42), scratch=.35, rust=.08, bump=.2)
REAVER = mat('reaver', (.022, .021, .020), (.070, .066, .061), .5, .7, (.25, .24, .22), scratch=.35, rust=.16, bump=.4)
BLADE = mat('blade', (.27, .28, .285), (.50, .505, .505), .30, .9, (.85, .85, .82), scratch=.45, rust=.05, bump=.1)
SOOT = mat('soot', (.013, .013, .015), (.044, .044, .046), .5, .55, (.19, .19, .19), scratch=.3, rust=.05, bump=.2)
EDGE = mat('edge', (.52, .53, .54), (.80, .80, .79), .30, .9, (.85, .85, .82), scratch=.35, bump=.08)
WORN = mat('worn', (.14, .14, .14), (.27, .27, .265), .4, .85, (.5, .5, .47), scratch=.3, bump=.1)
INLAY = mat('inlay', (.40, .39, .35), (.66, .64, .57), .38, .75, (.88, .85, .76), scratch=.25, bump=.1)
STONE = mat('stone', (.115, .110, .098), (.27, .26, .235), .9, 0, (.42, .41, .37), bump=.9, noise_size=11)
WARM = mat('warm', (.075, .034, .014), (.185, .094, .042), .55, 0, (.36, .21, .11), bump=.5, noise_size=12)
FUR = mat('fur', (.026, .016, .009), (.090, .060, .034), .95, 0, (.12, .085, .055), bump=.7, noise_size=22)
CORDB = mat('cordb', (.010, .010, .011), (.036, .035, .036), .8, 0, (.10, .10, .10), bump=.6, noise_size=26)
RED = mat('red', (.085, .012, .009), (.23, .038, .026), .9, 0, (.34, .10, .07), bump=.6, noise_size=16)
FIELD = mat('field', (.040, .054, .072), (.098, .122, .150), .88, 0, (.20, .20, .19), bump=.6, noise_size=16, scratch=.25)
BORDER = mat('border', (.17, .145, .10), (.35, .305, .22), .88, 0, bump=.6, noise_size=16)
BARE = mat('bare', (.105, .056, .024), (.27, .160, .078), .78, 0, (.38, .25, .14), grain=(6, 6, .8), bump=.7)
YEW = mat('yew', (.085, .032, .012), (.21, .090, .036), .5, 0, (.34, .18, .08), grain=(7, 7, .9), bump=.4)
SAP = mat('sap', (.24, .155, .072), (.46, .32, .17), .55, 0, (.56, .42, .25), grain=(7, 7, .9), bump=.4)
HORN = mat('horn', (.018, .013, .010), (.065, .048, .034), .35, 0, (.16, .12, .08), bump=.3)
FEATHER = mat('feather', (.15, .115, .08), (.33, .275, .20), .85, 0, bump=.4, noise_size=14)
STAIN = mat('stain', (.016, .026, .006), (.048, .066, .020), .35, 0, bump=.3)
LOOK = {'cold_steel': BLADE, 'honed_edge': EDGE, 'worn_edge': WORN, 'dark_steel': DARK, 'reaver_iron': REAVER, 'soot_steel': SOOT, 'inlay': INLAY,
        'river_stone': STONE, 'leather_dark': DARK_LEATHER, 'leather': LEATHER, 'leather_warm': WARM, 'fur_dark': FUR, 'cord_black': CORDB,
        'cloth_banner': RED, 'shield_field': FIELD, 'shield_border': BORDER, 'wood_dark': DARK_WOOD, 'wood_scraped': BARE, 'yew_sap': SAP,
        'yew_heart': YEW, 'antler': BONE, 'horn_dark': HORN, 'sinew': CORD, 'feather': FEATHER, 'venom_stain': STAIN}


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
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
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
