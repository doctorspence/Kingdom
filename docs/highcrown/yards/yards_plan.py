"""Highcrown yards plan: what goes where in the Outer Bailey and the Inner Ward (metres, x east, z south).
Checks every piece against the castle as built, then draws the maps from the same numbers.
  python yards_plan.py <layout.json>      (layout.json: a dump of highcrown_layout.gd; see YARDS_PLAN.md)
Item: [no, name, quarter, kind, (x0, z0, x1, z1)]. Kinds:
  roof  a new closed or part-closed building   shed  an open shed: posts and a roof
  solid things you cannot walk through         area  ground you can walk on (beds, sand, straw)
  pen   a fenced area with gates               over  a roof you walk under
"""
import json, math, sys, os
from html import escape
Q = {  # quarter: (title, colour)
 "gate":("Gate Yard","#b9a68a"), "drill":("Drill Court","#c9b27c"), "prov":("Bread, ale and water","#d9a45b"),
 "bar":("Barracks yard","#9fb0c4"), "work":("Carpenters and engines","#b98a5e"), "goods":("Goods yard","#c7bd6a"),
 "smith":("Smiths' row","#cf7f5a"), "horse":("Horse quarter","#a9b56a"), "beast":("Beasts and butchery","#b5786e"),
 "arm":("Armoury row","#8fa3ad"), "just":("Justice ground","#a45d62"), "mason":("Masons at the breach","#b5b3aa"),
 "fore":("Great Hall forecourt","#b9a68a"), "kit":("Kitchen court","#d9a45b"), "orch":("Orchard and pond","#8fb56a"),
 "noble":("Noble wing gardens","#a7c08a"), "store":("Siege stores","#c7bd6a"), "chap":("Chapel close","#b6a3c9"),
 "inf":("Infirmary and guards","#9fb0c4"), "fuel":("Keep's fuel yard","#b98a5e")}
BAILEY = [
 [1,"Toll and search table, seized goods","gate","solid",(13.6,63,16.6,68)],
 [2,"Gate guards' bench, spears, water butt","gate","solid",(13.8,70.5,16.6,74)],
 [3,"Sword-practice posts (five, hacked)","drill","solid",(-19,9.6,-9,11.2)],
 [4,"Horse lane with a swinging tilt target","drill","area",(-42.5,6,-36,31)],
 [5,"Archery lanes, four straw targets","drill","area",(22.5,2.8,31,31)],
 [6,"Muster platform, bell and banners","drill","solid",(11,-3.2,18,1)],
 [7,"Bow and arrow stand","drill","solid",(23,31.3,30,32.5)],
 [8,"Bakehouse, two ovens","prov","roof",(-104,4,-93,12)],
 [9,"Brewhouse, vats and barrels","prov","roof",(-88,4,-77,12)],
 [10,"Bailey well, trough, paved ring","prov","solid",(-86,20,-82,24)],
 [11,"Garrison kitchen, on the mess hall","prov","roof",(-85.5,59.5,-78,66)],
 [12,"Garrison garden: cabbage, leek, beans","prov","pen",(-74,8,-56,28)],
 [13,"Split firewood for oven and vats","prov","solid",(-92,5,-89.5,11)],
 [14,"Outdoor mess tables","prov","solid",(-79,47,-74.5,56)],
 [15,"Latrine row, drops to the ditch","bar","roof",(-118,78.4,-107,82.6)],
 [16,"Wash trough and clothes lines","bar","solid",(-122,64,-113,71)],
 [17,"Weapon-cleaning benches, shield racks","bar","solid",(-103.5,31,-101.6,41)],
 [18,"Overflow tents and cook fire","bar","area",(-94,68,-62,78)],
 [19,"Carpenter and wheelwright","work","shed",(-70,48,-60,57)],
 [20,"Saw trestle, logs, sawdust","work","solid",(-56,60,-48,64)],
 [21,"Seasoning timber stacks","work","solid",(-44,49,-37,52)],
 [22,"Engine yard: ballista in repair, stone shot","work","area",(-44,54,-24,68)],
 [23,"West wall stores: bolts, shot, hoist","work","solid",(-44,73,-28,77)],
 [24,"Tally shelter: every cart is counted","goods","shed",(27,50,33,56)],
 [25,"Unloading ground: carts, sacks, casks","goods","area",(35,51,47,61)],
 [26,"East wall stores: bolts, shot, hoist","goods","solid",(28,73,44,77)],
 [27,"Smithy fitted out: forge, anvils, bellows","smith","area",(50.4,65.7,61.2,74.7)],
 [28,"Charcoal and iron store","smith","shed",(43.5,65.5,48.5,71.5)],
 [29,"Farrier's shoeing shed","smith","shed",(66.5,65.5,74,71.5)],
 [30,"Stables fitted out: stalls, tack, hay racks","horse","area",(83.7,26.1,96.3,53.1)],
 [31,"Hay barn","horse","roof",(58,21,70,29)],
 [32,"East well (over the real Cistern), troughs","horse","solid",(73.8,24,77.2,28)],
 [33,"Horse paddock, churned mud","horse","pen",(104,30,121,55)],
 [34,"Muck heap and cart","horse","solid",(112,56.6,120,60.6)],
 [35,"Dog run, on the kennels","beast","pen",(109.4,66,121,75)],
 [36,"Pig and sheep pens","beast","pen",(79,63.5,94,71)],
 [37,"Slaughter shed and smokehouse","beast","roof",(82,75.5,92,81.5)],
 [38,"Bowyer and fletcher","arm","shed",(71.5,-3.2,80,2)],
 [39,"Armour stands, sand barrels","arm","solid",(83,13.4,93,15.2)],
 [40,"Pillory, whipping post, iron cage","just","solid",(45,6,53,12)],
 [41,"Masons' lodge","mason","shed",(108,-2.8,119,4)],
 [42,"Cut stone, lime and mortar","mason","solid",(114.5,14,122,18)],
 [43,"Scaffold and hoist, mending the breach","mason","solid",(129.6,1.8,132.8,5.4)],
]
WARD = [
 [44,"Walls and rails along the gate ramp","fore","solid",(-7.2,-20,-5.6,-8)],
 [44,"","fore","solid",(5.6,-20,7.2,-8)],
 [45,"Hitching rails and mounting block","fore","solid",(-32,-14,-20,-10.5)],
 [46,"Benches where petitioners wait","fore","solid",(-19,-17.6,-11,-16.2)],
 [47,"Great Kitchen: two hearths, big chimneys","kit","roof",(22.5,-44.5,31,-35)],
 [48,"Covered way, kitchen to Great Hall","kit","over",(13.5,-42,22.5,-39)],
 [49,"Kitchen well (the guards' missing well)","kit","solid",(48.2,-69,51.8,-65.4)],
 [50,"Kitchen firewood, scullery tubs","kit","solid",(23.5,-50.5,29,-47)],
 [51,"Wash-house","kit","roof",(50,-84,60,-76)],
 [52,"Linen drying lines","kit","solid",(47,-90,60,-86.5)],
 [53,"Hen yard and coop","kit","pen",(55,-72.5,65,-64)],
 [54,"Lord's kitchen garden","kit","pen",(67,-77,83,-66)],
 [55,"Walled orchard, apples rotting, beehives","orch","pen",(65,-99,91,-81)],
 [56,"Stone fishpond","orch","solid",(86.5,-77,95,-67)],
 [57,"Dovecote","orch","roof",(47.5,-98,53.5,-92)],
 [58,"Private walled garden, turf seats","noble","pen",(74,-48,92,-30)],
 [59,"Wood store hiding the secret stair","noble","roof",(62,-29.6,67.6,-22.8)],
 [60,"Siege stores under canvas: grain, salt, pitch","store","solid",(73,-22,79,-16)],
 [60,"","store","solid",(82,-22,88,-16)],
 [61,"Messengers' rail and notice board","store","solid",(45,-14,54,-11)],
 [62,"Healing-herb garden","chap","pen",(-50.8,-57,-44.6,-44)],
 [63,"The Order's graveyard: kerbs, yews, open sides","chap","area",(-94.5,-46,-76,-17)],
 [64,"Standing cross, paved ring","chap","solid",(-35.3,-41.3,-32.7,-38.7)],
 [65,"Infirmary","inf","roof",(-92,-74,-79,-65)],
 [66,"Latrine over the Midden","inf","roof",(-99,-72,-95.6,-63)],
 [67,"West ward well","inf","solid",(-73.8,-71.8,-70.2,-68.2)],
 [68,"Guards' sparring ring","inf","area",(-86,-97,-74,-87)],
 [69,"Refuse chute to the Midden","inf","solid",(-99,-90.5,-96.4,-87)],
 [70,"Winter fuel for hall and keep","fuel","solid",(-44,-96,-24,-89.5)],
]
# Streets: [points, width, kind]. "cobble": worn cobbles with a stone gutter. "mud": trampled earth.
STREETS_B = [
 [[(0,54),(0,9),(0,-3)],6,"cobble"],
 [[(0,41),(-8,44.5),(-22,44.5),(-46,41),(-74,41.5),(-98,44),(-108,45.5)],5,"cobble"],
 [[(0,41),(8,44.5),(22,44.5),(42,36.5),(56,33.5),(78,33.5)],5,"cobble"],
 [[(-108,68),(-108,45),(-110,28),(-113,9.5),(-119,9.5)],4,"mud"], [[(-113,9.5),(-106,15),(-88,16),(-76,15.5)],3.5,"mud"],
 [[(-85,25.6),(-86,34),(-88,45)],3,"mud"], [[(-126.3,59),(-122,61.5),(-108,63),(-90,64),(-88,59)],3,"mud"],
 [[(-108,64),(-110,77)],2.5,"mud"], [[(-46,41),(-47,56),(-46,70),(-22,71.5),(-21.5,80)],3,"mud"],
 [[(-46,41),(-45,20),(-43,3),(-43,-1.5)],3.5,"cobble"], [[(24,44.5),(24,62),(22,80)],3.5,"mud"],
 [[(24,62),(48,62.5),(63,62),(76,57.5),(82,56),(98.5,56),(98.5,22),(100.8,2)],4,"cobble"],
 [[(78,33.5),(80,46)],3.5,"mud"], [[(98.5,24),(112,24.5),(128,26)],3,"mud"], [[(100,8),(127,9),(134,9)],3.5,"mud"],
 [[(98.5,57),(108,61.8),(121,63),(125.5,67),(131,76)],3,"mud"], [[(74.6,58),(74.8,62),(76.5,66),(76.5,73.2),(97,73.2)],3,"mud"], [[(56,33.5),(56,17),(66,5),(82,5.4)],3,"mud"]]
STREETS_W = [
 [[(0,-7),(0,-25.5)],6,"cobble"], [[(-53,-8.9),(-35,-20),(-8,-23.5),(8,-23.5),(22,-26)],4,"cobble"],
 [[(-19,-22),(-19,-72)],3.5,"cobble"], [[(19,-24),(19,-79)],3.5,"cobble"],
 [[(19,-74),(30,-74),(31.5,-84),(36,-92),(36,-101)],4,"cobble"], [[(30,-74),(46,-71)],3,"mud"],
 [[(22,-26),(24.5,-33),(40,-33),(50,-39.6),(53,-39.6)],3,"cobble"], [[(40,-33),(40,-58),(48,-64)],3,"mud"],
 [[(-19,-34.2),(-40,-34.2),(-52,-34.2)],3.5,"cobble"], [[(-40,-34.2),(-45,-26),(-56,-12)],2.5,"mud"],
 [[(-19,-65),(-27,-65)],3,"cobble"], [[(-19,-78),(-44,-81),(-47,-84.6)],3,"mud"],
 [[(-40,-34.2),(-41.6,-60),(-50,-62),(-61.6,-74),(-61.6,-78)],3,"mud"], [[(-61.6,-74),(-80,-78.5),(-95,-79.2)],3,"mud"],
 [[(-61.6,-74),(-74,-55),(-74.4,-14),(-58,-11)],2.5,"mud"], [[(27,-21),(20,-21)],2.5,"mud"],
 [[(41,-8.8),(57,-10),(69.8,-11),(95,-8.6)],3,"mud"], [[(69.8,-11),(71,-26),(71.5,-50)],2.5,"mud"], [[(66,-74.5),(66,-62.5),(82,-64),(94,-64),(94,-28),(91,-11)],2.5,"mud"]]
# Ground a player's route uses (tests/highcrown_routes.gd); must stay open.
ROUTES = {"R1a":[(0,58),(0,28.3)],"R1b":[(-42.5,-1.9),(-45,-1.9)],"R1c":[(-53.5,-8.9),(-35,-20),(-8,-23.6),(0,-23.6)],"R1i":[(10,-70),(0,-70)],
 "R2a":[(134,9),(127,9)],"R2b":[(131.5,76),(131.5,73.5)],"R2d":[(129.5,26),(126,26)],"R3":[(-95.3,-79.2),(-90,-79.2)],"R4a":[(37.5,-8.4),(40.8,-8.4)],
 "R6a":[(-49.7,-34.2),(-52.2,-34.2)],"R6b":[(18,-82),(14.5,-82),(14.5,-84.5)],"R7a":[(90,-8.6),(95.3,-8.6)],
 "R7b":[(100.8,2.5),(100.8,6),(98.5,22),(98.5,56),(82,56),(79.8,50.4)],"R8":[(-118.3,27.5),(-118.3,30)],
 "secret":[(64.8,-1),(64.8,3)],"postern":[(36,-101),(36,-86)]}
SOLID = {"roof","shed","solid","pen"}
def rect_d(r,p): return math.hypot(max(r[0]-p[0],0,p[0]-r[2]), max(r[1]-p[1],0,p[1]-r[3]))
def seg_d(r,a,b): return min(rect_d(r,(a[0]+(b[0]-a[0])*k/80,a[1]+(b[1]-a[1])*k/80)) for k in range(81))
def path_d(r,pts): return min(seg_d(r,a,b) for a,b in zip(pts,pts[1:]))
def gap(a,b): return math.hypot(max(a[0]-b[2],b[0]-a[2],0), max(a[1]-b[3],b[1]-a[3],0)) if not hit(a,b) else -1
def hit(a,b): return a[0]<b[2]-.01 and b[0]<a[2]-.01 and a[1]<b[3]-.01 and b[1]<a[3]-.01

def built(L):
    out=[]
    for h in L["HALLS"]: out.append((h[0],(h[1]-h[4]/2,h[2]-h[5]/2,h[1]+h[4]/2,h[2]+h[5]/2),"hall"))
    for w in L["WALLS"][:10]:
        (ax,az),(bx,bz)=w[0],w[1]; t=w[3]/2
        out.append(("wall",(min(ax,bx)-(t if ax==bx else 0),min(az,bz)-(t if az==bz else 0),max(ax,bx)+(t if ax==bx else 0),max(az,bz)+(t if az==bz else 0)),"wall"))
    for t in L["TOWERS"][:17]: out.append(("tower",(t[0]-t[2],t[1]-t[2],t[0]+t[2],t[1]+t[2]),"round" if t[5]=="round" else "tower"))
    for s in L["STAIRS"]:
        a,b,w=s[0],s[1],s[2]/2
        if a[1] is None or a[1] not in (6,12,24) or s[3].get("keep"): continue
        out.append(("stair",(min(a[0],b[0])-(w if abs(a[0]-b[0])<.1 else 0),min(a[2],b[2])-(w if abs(a[2]-b[2])<.1 else 0),max(a[0],b[0])+(w if abs(a[0]-b[0])<.1 else 0),max(a[2],b[2])+(w if abs(a[2]-b[2])<.1 else 0)),"stair"))
    out.append(("Keep",(-12.6,-97.1,12.6,-71.9),"hall"))
    for x in(-12.6,12.6):
        for z in(-97.1,-71.9): out.append(("keep turret",(x-4.2,z-4.2,x+4.2,z+4.2),"round"))
    out.append(("reliquary stair",(15.2,-92.5,20.8,-84.5),"stair"))
    return out
def cover(L):
    out=[]
    for k,x,z,yaw,ln in L["COVER"]:
        w,d={"crates":(4.6,2.6),"wagons":(ln,2.0),"lowwall":(ln,.8),"screen":(ln,.7)}[k]
        if yaw==90: w,d=d,w
        out.append((k,(x-w/2,z-d/2,x+w/2,z+d/2)))
    return [c for c in out if c[1][3]<83]
def packs(L):
    for n,x,z,o,ms in L["PACKS"]:
        y=o.get("y")
        if y is not None and y not in(12,24): continue
        if z>84 or abs(x)>134 or (z<-6 and abs(x)>100): continue
        yield n,[(x+m[2],z+m[3]) for m in ms],[(x+p[0],z+p[1]) for p in o.get("patrol",[])]

MOVED={("barrels",66.0,64.0):(63.5,63.6),("crates",81.0,23.4):(81.6,20.6),("spears",27.0,24.0):(32.6,24.0),("cart",54.0,27.0):(50.5,27.0),
       ("cart",-54.0,54.0):(-53.0,54.5),("spears",21.6,24.0):(20.6,24.0)}
def check(L):
    bad=[]; n=0; B=built(L); items=BAILEY+WARD; cov=cover(L)
    inside={27:"Smithy",30:"Stables"}
    def fail(m): bad.append(m)
    for it in items:
        no,nm,q,k,r=it
        for bn,br,_ in B:
            n+=1
            if inside.get(no)==bn: continue
            if hit(r,br): fail(f"{no} {nm}: overlaps {bn} {[round(v,1) for v in br]}")
        for o in items:
            n+=1
            if o is not it and o[0]>no and hit(r,o[4]): fail(f"{no} {nm}: overlaps {o[0]} {o[1]}")
        for ck,cr in cov:
            n+=1
            if k!="over" and hit(r,cr) : fail(f"{no} {nm}: overlaps cover {ck} {cr}")
        if k not in SOLID: continue
        for h in L["HALLS"]:            # 2.2 m clear in front of every door
            for s,off,w in h[7]:
                p={"n":(h[1]+off,h[2]-h[5]/2-1.2),"s":(h[1]+off,h[2]+h[5]/2+1.2),"e":(h[1]+h[4]/2+1.2,h[2]+off),"w":(h[1]-h[4]/2-1.2,h[2]+off)}[s]; n+=1
                if h[0]=="NobleWing" and s in "se": continue   # both are secret walls, not doors you walk up to
                if rect_d(r,p)<max(w/2,1)+.0: fail(f"{no} {nm}: blocks a door of {h[0]} {p}")
        for g in L["GATE_DOORS"]:
            p=(g[1][0],g[1][2]); n+=1
            if (g[1][1] in (6,12,24)) and rect_d(r,p)<2.4: fail(f"{no} {nm}: blocks {g[0]}")
        for rn,pts in ROUTES.items():
            n+=1
            if path_d(r,pts)<.9: fail(f"{no} {nm}: on route {rn}")
        for pn,ms,pt in packs(L):
            for m in ms:
                n+=1
                if rect_d(r,m)<.9 : fail(f"{no} {nm}: enemy {pn} stands in it {m}")
            if len(pt)>1:
                n+=1
                if path_d(r,pt+([pt[0]] if len(pt)>2 else []))<1.0:   # patrols walk a closed loop
                    fail(f"{no} {nm}: on the {pn} patrol")
        for s in L["SHRINES"]:
            n+=1
            if rect_d(r,(s[3],s[4]))<2.5 and s[6] is None: fail(f"{no} {nm}: crowds {s[1]}")
        for c in L["CHESTS"]:
            n+=1
            if c[1][1] in(6.05,12.05,24.05) and rect_d(r,(c[1][0],c[1][2]))<1.3: fail(f"{no} {nm}: crowds {c[3]}")
        for p in L["PROPS"]:
            xz=MOVED.get((p[0],p[1],p[2]),(p[1],p[2])); n+=1
            if rect_d(r,xz)<.7: fail(f"{no} {nm}: on existing {p[0]} {xz}")
        for pts,w,_ in STREETS_B+STREETS_W:
            n+=1
            if path_d(r,pts)<w/2-.6 and not (no==44 and pts[0]==(0,-7)): fail(f"{no} {nm}: on a street {pts[0]}..{pts[-1]} by {w/2-path_d(r,pts):.1f} m")
    for pts,w,_ in STREETS_B+STREETS_W:
        for bn,br,kk in B:
            n+=1
            if kk in("hall","tower","round") and bn not in("Stables","Smithy","Kennels") and any(rect_d((br[0]+.6,br[1]+.6,br[2]-.6,br[3]-.6),(a[0]+(b[0]-a[0])*t/40,a[1]+(b[1]-a[1])*t/40))<=0 for a,b in zip(pts,pts[1:]) for t in range(1,40)): fail(f"street {pts[0]}..{pts[-1]} runs through {bn} {br}")
        for ck,cr in cov:
            n+=1
            if path_d(cr,pts)<.4: fail(f"street {pts[0]}..{pts[-1]} runs through cover {ck} {cr}")
    # fire rules: open fire at least 10 m from hay, thatch and grain
    fire=[i for i in items if i[0] in(8,11,27,47)]; dry=[i for i in items if i[0] in(31,30)]+[[0,"Granary","","",(-132.6,3,-120,16)]]
    for f in fire:
        for d in dry:
            n+=1
            if gap(f[4],d[4])<10: fail(f"fire: {f[1]} is {gap(f[4],d[4]):.0f} m from {d[1]}")
    return n,bad

# ---------------------------------------------------------------- drawing
P=10
def draw(L,view,items,streets,title,sub,fn,W_leg=760):
    x0,z0,x1,z1=view; mw,mh=(x1-x0)*P,(z1-z0)*P
    X=lambda x:(x-x0)*P+30; Z=lambda z:(z-z0)*P+120
    nos=[]; [nos.append(i) for i in items if i[1]]
    # The legend sits under the map in columns, grouped by quarter.
    quarters=[]; [quarters.append(i[2]) for i in nos if i[2] not in quarters]
    cols=4; colw=mw/cols; rows=[]
    for q in quarters: rows.append(("q",q)); rows+= [("i",i) for i in nos if i[2]==q]
    groups=[]; 
    for r in rows:
        if r[0]=="q": groups.append([r])
        else: groups[-1].append(r)
    total=sum(len(g)+.6 for g in groups); col=[[]]; h=0
    for g in groups:
        if h>0 and h+len(g)/2>total/cols and len(col)<cols: col.append([]); h=0
        col[-1].append(g); h+=len(g)+.6
    LH=34; legh=max(sum(len(g)+.6 for g in c) for c in col)*LH+120
    H=120+mh+40+legh; W=mw+60; o=[]
    a=o.append
    a(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W:.0f}" height="{H:.0f}" viewBox="0 0 {W:.0f} {H:.0f}" font-family="Segoe UI,Arial,sans-serif">')
    a(f'<defs><clipPath id="c"><rect x="30" y="120" width="{mw}" height="{mh}"/></clipPath><pattern id="h" width="10" height="10" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="10" height="10" fill="#6f6a60"/><path d="M0 0V10" stroke="#5d594f" stroke-width="3"/></pattern></defs>')
    a(f'<rect width="100%" height="100%" fill="#f3ede0"/><text x="30" y="56" font-size="44" font-weight="700" fill="#2b2620">{escape(title)}</text><text x="30" y="96" font-size="25" fill="#5b5348">{escape(sub)}</text>')
    a('<g clip-path="url(#c)">')
    def R(r,f,s="#2b2620",sw=2,ex=""): a(f'<rect x="{X(r[0]):.1f}" y="{Z(r[1]):.1f}" width="{(r[2]-r[0])*P:.1f}" height="{(r[3]-r[1])*P:.1f}" fill="{f}" stroke="{s}" stroke-width="{sw}" {ex}/>')
    R(view,"#cfc8b4","none",0)
    for pts,w,k in sorted(streets,key=lambda s:s[2]!="mud"):
        d="M"+" L".join(f"{X(p[0]):.1f} {Z(p[1]):.1f}" for p in pts)
        if k=="cobble": a(f'<path d="{d}" fill="none" stroke="#8f897c" stroke-width="{w*P+6}" stroke-linejoin="round" stroke-linecap="round"/><path d="{d}" fill="none" stroke="#b3ada0" stroke-width="{w*P}" stroke-linejoin="round" stroke-linecap="round"/>')
        else: a(f'<path d="{d}" fill="none" stroke="#b39f7e" stroke-width="{w*P}" stroke-linejoin="round" stroke-linecap="round"/>')
    if view[3]>50: R((-17.1,54.9,17.1,83.7),"#bdb4a0","#5d594f",2)
    for it in items:
        no,nm,q,k,r=it; c=Q[q][1]
        if k=="area": R(r,c,"#4a4238",2,'fill-opacity=".55" stroke-dasharray="4 6"')
        elif k=="pen": R(r,c,"#4a3a26",4,'fill-opacity=".6" stroke-dasharray="14 5"')
    # details inside some areas
    def C(x,z,rad,f,s="#3a3128",sw=2): a(f'<circle cx="{X(x):.1f}" cy="{Z(z):.1f}" r="{rad*P:.1f}" fill="{f}" stroke="{s}" stroke-width="{sw}"/>')
    if view[3]>50:
        for i in range(4): R((23+i*2.1,.4,24.6+i*2.1,2.2),"#e6cf87")
        C(-39.2,18,.7,"#7a5230")
        for x in(-91.5,-86.5,-73,-65.5): R((x-2,71.5,x+2,75.5),"#efe7d2")
        C(-79.8,73,.9,"#e2703a")
        R((-41,57,-35,61),"#8b6238"); R((-31,56,-26,59),"#8e8b84"); R((-34,63.5,-26,65),"#8b6238")
        for z in(10,14,18,22,26): R((-72,z-.9,-58,z+.9),"#7d8b4e","none",0)
        R((37,52,41,54.5),"#8b6238"); R((42,56,46,58.5),"#8b6238"); R((36.5,57,39.5,60),"#d7c08a")
        R((53.5,66.6,57.5,68.6),"#e2703a")
    else:
        for x in range(68,91,5):
            for z in(-96,-91,-86): C(x,z,1.6,"#6f8a45")
        for z in(-75,-72.5,-70,-67.8): R((68.5,z-.7,81.5,z+.7),"#7d8b4e","none",0)
        for z in(-55,-52,-49,-46): R((-50,z-.8,-45.6,z+.8),"#7d8b4e","none",0)
        R((79,-43,87,-35),"#7d9c56","#4a5a30"); 
        for z,xs in((-43.5,(-93.2,-90,-86.4,-82.8)),(-36,(-82.8,-79.2)),(-28.8,(-82.8,-79.2)),(-21.6,(-82.8,-79.2))):
            for x in xs: R((x-.5,z-1,x+.5,z+1),"#ded9cc")
        C(-93,-19,1.4,"#44583a"); C(-77.8,-44.5,1.4,"#44583a")
    for k,r in cover(L): R(r,"#8a7f6a","#3a3128",2)
    for s in L["STAKES"]:
        if s[0][1]<80: a(f'<line x1="{X(s[0][0])}" y1="{Z(s[0][1])}" x2="{X(s[1][0])}" y2="{Z(s[1][1])}" stroke="#5c4327" stroke-width="7" stroke-dasharray="4 6"/>')
    for n,r,k in built(L):
        if k=="round": C((r[0]+r[2])/2,(r[1]+r[3])/2,(r[2]-r[0])/2,"url(#h)","#2f2b25",3)
        elif k=="stair": 
            R(r,"#a49e90","#4a463d",2); hz=(r[2]-r[0])>(r[3]-r[1]); L0=(r[2]-r[0]) if hz else (r[3]-r[1])
            d="".join(f"M{X(r[0]+t):.0f} {Z(r[1]):.0f}V{Z(r[3]):.0f}" if hz else f"M{X(r[0]):.0f} {Z(r[1]+t):.0f}H{X(r[2]):.0f}" for t in [i*1.2 for i in range(1,int(L0/1.2))])
            a(f'<path d="{d}" stroke="#6d675a" stroke-width="1.5"/>')
        elif k=="hall": R(r,"#6e7f8d" if n not in("Stables","Smithy","Kennels","GuardpostW","GuardpostE") else "#8c9aa5","#2b2f33",3,'fill-opacity="1"' if n not in("Stables","Smithy","Kennels","GuardpostW","GuardpostE") else 'fill-opacity=".55" stroke-dasharray="12 5"')
        else: R(r,"url(#h)","#2f2b25",3)
    for g in L["GATES"]:
        if g[0] in("GreatGate","YardGate","RuleGate","NorthPostern"): R((g[1]-g[4]/2,g[2]-2.2,g[1]+g[4]/2,g[2]+2.2),"#d8c9a0","#2f2b25",2)
    b=L["BREACHES"][0]; R((132.6,b[1]-b[2]/2,137.4,b[1]+b[2]/2),"#cfc8b4","#7a2f28",3,'stroke-dasharray="6 5"')
    for it in items:
        no,nm,q,k,r=it; c=Q[q][1]
        if k in("roof","solid","shed","over"): R(r,c,"#2b2620",4 if k=="roof" else 2.5,{"shed":'stroke-dasharray="10 5"',"over":'fill-opacity=".45" stroke-dasharray="4 4"'}.get(k,""))
        if k=="roof":
            hz=(r[2]-r[0])>(r[3]-r[1]); mx,mz=(r[0]+r[2])/2,(r[1]+r[3])/2
            a(f'<line x1="{X(r[0] if hz else mx)}" y1="{Z(mz if hz else r[1])}" x2="{X(r[2] if hz else mx)}" y2="{Z(mz if hz else r[3])}" stroke="#2b2620" stroke-width="2"/>')
    if view[3]<50: C(90.7,-72,3.2,"#6f97a3")
    for w in ([(-84,22),(75.5,26)] if view[3]>50 else [(50,-67.2),(-72,-70)]): C(w[0],w[1],1.4,"#5f93a8","#1f3a45",4)
    for p in L["PROPS"]:
        x,z=MOVED.get((p[0],p[1],p[2]),(p[1],p[2]))
        if p[0]=="brazier": C(x,z,.6,"#e2703a")
        elif p[0]!="banner" and z<83: R((x-.7,z-.7,x+.7,z+.7),"#8a7f6a","#3a3128",1.5)
    for n,ms,pt in packs(L):
        if len(pt)>1:
            q=pt+([pt[0]] if len(pt)>2 else []); a('<path d="M'+" L".join(f"{X(u[0]):.0f} {Z(u[1]):.0f}" for u in q)+'" fill="none" stroke="#a32020" stroke-width="3" stroke-dasharray="3 9" stroke-linecap="round"/>')
        for m in ms: a(f'<path d="M{X(m[0])} {Z(m[1])-8}l7 13h-14z" fill="#a32020" stroke="#fff" stroke-width="1.5"/>')
    for s in L["SHRINES"]:
        if s[6] is None: C(s[3],s[4],1,"#2f9e57","#fff",3)
    for g in L["GRAVES"]: R((g[0]-.4,g[1]-.9,g[0]+.4,g[1]+.9),"#f1eee4","#555",1.5)
    names={"GreatHall":"GREAT HALL","Chapel":"CHAPEL","NobleWing":"NOBLE WING","GuardQuarters":"GUARD QUARTERS","Commandery":"COMMAND-ERY","Archive":"ARCHIVE","Barracks":"BARRACKS","Granary":"GRANARY","MessHall":"MESS HALL","Armoury":"ARMOURY","Stables":"STABLES","Smithy":"SMITHY","Kennels":"KENNELS","Keep":"THE KEEP"}
    for n,r,k in built(L):
        if n in names:
            t=names[n].replace("COMMAND-ERY","COMMANDERY"); hz=(r[2]-r[0])*P>len(t)*13; cx,cz=X((r[0]+r[2])/2),Z((r[1]+r[3])/2); dy={"Smithy":26,"Stables":0}.get(n,0)
            fs=22 if n not in("GreatHall","Keep") else 32
            if n=="Commandery": fs=16; hz=True
            a(f'<text x="{cx}" y="{cz+8+dy}" font-size="{fs}" font-weight="700" text-anchor="middle" fill="#fff" stroke="#2b2f33" stroke-width="4" paint-order="stroke" {"" if hz else f"transform=\"rotate(-90 {cx} {cz})\""}>{t}</text>')
    for x,z,t in ([(0,30.5,"KING'S WAY"),(0,64,"GATE YARD (boss: Sir Odo)"),(0,20,"DRILL COURT"),(0,81,"GREAT GATE"),(-68,-5,"RULE WALL"),(124,9,"BREACH")] if view[3]>50 else [(0,-5,"RULE GATE"),(36,-100,"NORTH POSTERN"),(0,-69.6,"keep forecourt, left clear")]):
        a(f'<text x="{X(x)}" y="{Z(z)+6}" font-size="18" font-weight="700" letter-spacing="1" text-anchor="middle" fill="#2b2620" stroke="#f3ede0" stroke-width="5" paint-order="stroke">{escape(t)}</text>')
    for it in items:
        no,nm,q,k,r=it
        if not nm: continue
        cx,cz=X((r[0]+r[2])/2),Z((r[1]+r[3])/2)
        if no==27: cx,cz=X(59.6),Z(67.4)
        if no==30: cx,cz=X(90),Z(29)
        if no==5: cz=Z(12)
        if no==44: cz=Z(-14)
        if no in(10,32,49,67): cy_=-3.6; cz=Z((r[1]+r[3])/2+cy_)
        if no==56: cz=Z(-68.6)
        a(f'<circle cx="{cx:.1f}" cy="{cz:.1f}" r="19" fill="#fffaf0" stroke="#2b2620" stroke-width="3"/><text x="{cx:.1f}" y="{cz+8:.1f}" font-size="22" font-weight="700" text-anchor="middle" fill="#2b2620">{no}</text>')
    a('</g>')
    a(f'<rect x="30" y="120" width="{mw}" height="{mh}" fill="none" stroke="#2b2620" stroke-width="3"/>')
    a(f'<g transform="translate({W-120},80)" fill="#2b2620"><path d="M0 -42L13 -8H-13Z"/><text y="24" font-size="28" font-weight="700" text-anchor="middle">N</text></g><path d="M{W-420} 88h200m-200 -8v16m200 -16v16" stroke="#2b2620" stroke-width="4" fill="none"/><text x="{W-320}" y="72" font-size="22" text-anchor="middle" fill="#2b2620">20 metres</text>')
    y0=120+mh+60
    for ci,c in enumerate(col):
        y=y0; x=30+ci*colw
        for g in c:
            for kind,v in g:
                if kind=="q": a(f'<rect x="{x}" y="{y-20}" width="26" height="26" fill="{Q[v][1]}" stroke="#2b2620" stroke-width="2"/><text x="{x+38}" y="{y+1}" font-size="25" font-weight="700" fill="#2b2620">{escape(Q[v][0])}</text>')
                else: a(f'<text x="{x+30}" y="{y}" font-size="23" font-weight="700" text-anchor="end" fill="#2b2620">{v[0]}</text><text x="{x+40}" y="{y}" font-size="23" fill="#2b2620">{escape(v[1])}</text>')
                y+=LH
            y+=LH*.6
    y=H-28; x=30
    for ic,t,adv in [('<rect y="-18" width="30" height="22" fill="#6e7f8d" stroke="#2b2f33" stroke-width="3"/>',"already built",200),
      ('<rect y="-18" width="30" height="22" fill="#d9a45b" stroke="#2b2620" stroke-width="4"/>',"new building",195),
      ('<rect y="-18" width="30" height="22" fill="#d9a45b" stroke="#2b2620" stroke-width="2.5" stroke-dasharray="8 4"/>',"new open shed or fence",310),
      ('<rect y="-15" width="30" height="16" fill="#8a7f6a" stroke="#3a3128" stroke-width="2"/>',"cover, stays put",225),
      ('<circle cx="14" cy="-7" r="11" fill="#5f93a8" stroke="#1f3a45" stroke-width="4"/>',"well",100),
      ('<circle cx="14" cy="-7" r="10" fill="#2f9e57" stroke="#fff" stroke-width="3"/>',"shrine",120),
      ('<path d="M14 -18l9 17h-18z" fill="#a32020"/>',"enemy, not moved",240),('<path d="M0 -7h34" stroke="#a32020" stroke-width="3" stroke-dasharray="3 9" stroke-linecap="round"/>',"patrol, not moved",245),
      ('<rect y="-18" width="30" height="22" fill="#b3ada0" stroke="#8f897c" stroke-width="3"/>',"cobbled street",0)]:
        a(f'<g transform="translate({x},{y})">{ic}<text x="40" y="1" font-size="22" fill="#2b2620">{t}</text></g>'); x+=adv+10
    a('</svg>'); open(fn,"w",encoding="utf-8").write("\n".join(o)); return int(W),int(H)

if __name__=="__main__":
    L=json.load(open(sys.argv[1])); here=os.path.dirname(os.path.abspath(__file__))
    n,bad=check(L); print(f"{n} checks, {len(bad)} problems"); [print(" -",b) for b in bad]
    print("bailey",*draw(L,(-144,-13,144,94),BAILEY,STREETS_B,"Highcrown: the Outer Bailey, what goes where","PLAN FOR APPROVAL. The lower yard: where the garrison trains, eats, works and keeps its animals.",os.path.join(here,"YARDS_MAP_BAILEY.svg")))
    print("ward",*draw(L,(-110,-112,110,0),WARD,STREETS_W,"Highcrown: the Inner Ward, what goes where","PLAN FOR APPROVAL. The upper yard: hall, keep, chapel, and everything that serves them.",os.path.join(here,"YARDS_MAP_WARD.svg")))
