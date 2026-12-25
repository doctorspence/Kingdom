"""Paints the yards' ground maps from the plan's own positions (yards_plan.py). Run from anywhere:
    python docs/highcrown/yards/yards_ground.py
Writes levels/highcrown/ground/yards_ground_{a,b,c}.png, read by levels/common/terrain_pbr.gdshader (yard_mode).
Each colour channel is how much of one ground lies there; black everywhere = the grass that was there before.
Highcrown metres, x -136..136, z -106..88, 3 pixels a metre. Re-import in Godot after running."""
import math, os, random, struct, sys, zlib
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import yards_plan as Y
X0, Z0, X1, Z1, PPM = -136, -106, 136, 88, 3
W, H = (X1-X0)*PPM, (Z1-Z0)*PPM
KINDS = ["earth","cobble","flag","sand", "soot","straw","sawdust","chips", "churn","flour","moss"]
G = {k: [0.0]*(W*H) for k in KINDS}
random.seed(11); LAT = [[random.random() for _ in range(64)] for _ in range(64)]
def noise(x, z):
    ix, iz = math.floor(x), math.floor(z); fx, fz = x-ix, z-iz
    fx, fz = fx*fx*(3-2*fx), fz*fz*(3-2*fz); g = lambda a, b: LAT[a % 64][b % 64]
    return (g(ix,iz)*(1-fx)+g(ix+1,iz)*fx)*(1-fz)+(g(ix,iz+1)*(1-fx)+g(ix+1,iz+1)*fx)*fz
def sstep(a, b, v): t = max(0, min(1, (v-a)/(b-a))); return t*t*(3-2*t)
N = [noise((X0+(i%W)/PPM)*.35, (Z0+(i//W)/PPM)*.35)*.65+noise((X0+(i%W)/PPM)*1.1+9, (Z0+(i//W)/PPM)*1.1)*.35 for i in range(W*H)]
def paint(kind, box, dist, soft, ragged, amount=1.0):
    """dist(x, z): metres outside the shape (negative inside)."""
    lay = G[kind]; m = soft+ragged+1
    for pz in range(max(0, int((box[1]-m-Z0)*PPM)), min(H, int((box[3]+m-Z0)*PPM)+1)):
        for px in range(max(0, int((box[0]-m-X0)*PPM)), min(W, int((box[2]+m-X0)*PPM)+1)):
            i = pz*W+px; d = dist(X0+(px+.5)/PPM, Z0+(pz+.5)/PPM)+(N[i]-.5)*2*ragged
            a = amount*(1-sstep(-soft, soft, d))
            if a <= lay[i]: continue
            if kind == "earth": lay[i] = a; continue
            for k in KINDS:                                  # what is painted last lies on top
                if k != kind: G[k][i] *= 1-a
            lay[i] = max(lay[i], a)
def rect(kind, r, soft=1.0, ragged=1.2, amount=1.0):
    cx, cz, hx, hz = (r[0]+r[2])/2, (r[1]+r[3])/2, (r[2]-r[0])/2, (r[3]-r[1])/2
    def d(x, z):
        dx, dz = abs(x-cx)-hx, abs(z-cz)-hz
        return math.hypot(max(dx,0), max(dz,0))+min(max(dx,dz),0)
    paint(kind, r, d, soft, ragged, amount)
def disc(kind, x, z, r, soft=.8, ragged=.6, amount=1.0):
    paint(kind, (x-r,z-r,x+r,z+r), lambda a, b: math.hypot(a-x, b-z)-r, soft, ragged, amount)
def line(kind, pts, width, soft=.35, ragged=.35, amount=1.0):
    def d(x, z):
        best = 1e9
        for (ax,az),(bx,bz) in zip(pts, pts[1:]):
            vx, vz = bx-ax, bz-az; t = max(0, min(1, ((x-ax)*vx+(z-az)*vz)/(vx*vx+vz*vz)))
            best = min(best, math.hypot(x-ax-vx*t, z-az-vz*t))
        return best-width/2
    w = width/2; xs = [p[0] for p in pts]; zs = [p[1] for p in pts]
    paint(kind, (min(xs)-w,min(zs)-w,max(xs)+w,max(zs)+w), d, soft, ragged, amount)
item = {}
for i in Y.BAILEY+Y.WARD: item.setdefault(i[0], i[3+1])
def grow(n, m): r = item[n]; return (r[0]-m, r[1]-m, r[2]+m, r[3]+m)

# 1. Trampled everywhere; grass is left at the foot of the walls.
rect("earth", (-131.5,-2.2,131.5,81), 1.2, 1.6); rect("earth", (-15.5,55.5,15.5,82), .8, .6); rect("earth", (-97.5,-99,97.5,-8.4), 1.2, 1.6)
# 2. Each area's own ground (YARDS_PLAN.md, "What each area is").
rect("sand", (-34,4,34,31), 1.5, 1.6); rect("sand", grow(4,1)); rect("sand", grow(5,.5)); disc("sand", -80, -92, 6.5)   # drill, tilt, archery, sparring
rect("flour", (-105,12,-76,17.5), 1.6, 1.6, .8)                                                                       # bakehouse doors
rect("churn", grow(12,-1), .8, .5); disc("churn", -84, 22, 4.6)
rect("churn", (-121,63,-112,72), 1.2, 1.0); rect("straw", (-94,68,-62,78), 1.4, 1.6, .85)                              # wash place, tents
rect("sawdust", (-71,47,-59,66), 1.8, 1.8); rect("sawdust", (-58,58,-46,66), 1.6, 1.6); rect("sawdust", (-45,48,-25,68), 1.6, 1.8, .7)
rect("churn", (34,50,48,62), 1.6, 1.6, .8)                                                                              # cart ground
rect("soot", (42.5,63.5,63,76), 1.8, 1.8); rect("soot", grow(29,1), 1.2, 1.2, .8)
rect("straw", (82,24.5,98,54.5), 1.4, 1.4); rect("straw", (57,28.5,71.5,33), 1.2, 1.4); rect("straw", (71,22,80,31), 1.2, 1.2, .7)
rect("churn", grow(33,-.3), .8, .8); rect("churn", grow(34,1.2), 1, 1)
rect("churn", grow(35,-.3), .8, .6); rect("churn", grow(36,-.3), .8, .6); rect("churn", (81,71.5,93,75.5), 1, 1)
rect("sawdust", (70.5,-3.6,81,3.2), 1, 1, .8); rect("soot", (81.5,11.5,94.5,16.5), 1.2, 1, .5)
rect("cobble", (43.5,4.5,54.5,13.5), .6, .5)                                                                            # justice ground: bare stones, nothing else
rect("chips", (106,-3.5,133,19), 1.8, 1.8)
rect("flag", (-15.5,-30,15.5,-22), .6, .5)                                                                              # Great Hall forecourt
rect("cobble", (22,-51,33.5,-33.5), 1, .8); rect("soot", grow(50,.6), .8, .8, .6); disc("cobble", 50, -67.2, 4.2, .5, .4)
rect("churn", (47,-91,61,-86), 1, 1, .7); rect("straw", grow(53,-.3), .8, .8, .8); rect("churn", grow(54,-1), .7, .4)
rect("moss", grow(55,0), .6, .4); disc("flag", 90.7, -72, 6.6, .5, .4)
rect("moss", grow(58,0), .6, .4); line("flag", [(74,-39),(92,-39)], 1.6); line("flag", [(83,-48),(83,-30)], 1.6)
rect("churn", (71,-23.5,90,-14.5), 1.4, 1.4, .7); rect("churn", grow(62,-.5), .6, .4)
rect("moss", (-97.5,-48,-74.5,-14), 1.6, 1.8)                                                                           # graveyard: overgrown
disc("flag", -34, -40, 4.0, .4, .3); disc("cobble", -72, -70, 4.0, .5, .4); rect("chips", (-93,-75,-77,-64), 1.2, 1, .6)
rect("sawdust", (-45,-97,-23,-88), 1.4, 1.4, .8)
# 3. Streets on top: rough cobbles in the lower yard, cut paving in the upper, worn earth for the side paths.
for pts, w, kind in Y.STREETS_B: line("cobble" if kind == "cobble" else "churn", pts, w if kind == "cobble" else w*.7, .35 if kind == "cobble" else .9, .35, 1.0 if kind == "cobble" else .6)
for pts, w, kind in Y.STREETS_W: line("flag" if kind == "cobble" else "chips", pts, w if kind == "cobble" else w*.7, .35 if kind == "cobble" else .9, .35, 1.0 if kind == "cobble" else .55)

def png(path, layers):
    rows = bytearray()
    for z in range(H):
        rows.append(0)
        for x in range(W):
            for l in layers: rows.append(int(round(255*(G[l][z*W+x] if l else 0))) if l != "full" else 255)
    c = lambda t, d: struct.pack(">I", len(d))+t+d+struct.pack(">I", zlib.crc32(t+d))
    open(path, "wb").write(b"\x89PNG\r\n\x1a\n"+c(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0))+c(b"IDAT", zlib.compress(bytes(rows), 9))+c(b"IEND", b""))
out = os.path.join(HERE, "..", "..", "..", "levels", "highcrown", "ground"); os.makedirs(out, exist_ok=True)
png(os.path.join(out, "yards_ground_a.png"), KINDS[0:4]); png(os.path.join(out, "yards_ground_b.png"), KINDS[4:8]); png(os.path.join(out, "yards_ground_c.png"), KINDS[8:11]+["full"])
print(W, H, {k: round(sum(v)/PPM/PPM) for k, v in G.items()}, "m2")
