"""Paints the ground of Highcrown's war camp (the Siege Lines) from the camp's plan. Run from anywhere:
    python docs/highcrown/siege_ground.py
Writes levels/highcrown/ground/siege_ground.png, read by levels/common/terrain_pbr.gdshader (yard_mode, siege_rect).
Red = trodden earth, green = churned wet mud, blue = ash and soot, alpha = straw; nothing = the grass that was there.
Highcrown metres, x -152..152, z 88..196, 2 pixels a metre. Re-import in Godot after running. Positions follow
levels/highcrown/highcrown_siege.gd."""
import math, os, random, struct, zlib
X0, Z0, X1, Z1, PPM = -152, 88, 152, 196, 2
W, H = (X1-X0)*PPM, (Z1-Z0)*PPM
G = [[0.0]*(W*H) for _ in range(4)]
EARTH, CHURN, ASH, STRAW = range(4)
random.seed(5); LAT = [[random.random() for _ in range(64)] for _ in range(64)]
def noise(x, z):
    ix, iz = math.floor(x), math.floor(z); fx, fz = x-ix, z-iz
    fx, fz = fx*fx*(3-2*fx), fz*fz*(3-2*fz); g = lambda a, b: LAT[a % 64][b % 64]
    return (g(ix,iz)*(1-fx)+g(ix+1,iz)*fx)*(1-fz)+(g(ix,iz+1)*(1-fx)+g(ix+1,iz+1)*fx)*fz
def ss(a, b, v): t = max(0, min(1, (v-a)/(b-a))); return t*t*(3-2*t)
def paint(k, box, d, soft, ragged, amount):
    m = soft+ragged+1
    for pz in range(max(0, int((box[1]-m-Z0)*PPM)), min(H, int((box[3]+m-Z0)*PPM)+1)):
        for px in range(max(0, int((box[0]-m-X0)*PPM)), min(W, int((box[2]+m-X0)*PPM)+1)):
            i = pz*W+px; x, z = X0+(px+.5)/PPM, Z0+(pz+.5)/PPM
            n = noise(x*.3, z*.3)*.6+noise(x*.9+9, z*.9)*.4
            a = amount*(1-ss(-soft, soft, d(x, z)+(n-.5)*2*ragged))
            if a > G[k][i]:
                if k != EARTH:
                    for o in range(4): G[o][i] *= 1-a
                G[k][i] = max(G[k][i], a)
def rect(k, x0, z0, x1, z1, soft=1.4, ragged=2.2, amount=1.0):
    def d(x, z):
        dx, dz = max(x0-x, x-x1), max(z0-z, z-z1)
        return math.hypot(max(dx, 0), max(dz, 0))+min(max(dx, dz), 0)
    paint(k, (x0, z0, x1, z1), d, soft, ragged, amount)
def disc(k, x, z, r, soft=.9, ragged=.9, amount=1.0):
    paint(k, (x-r, z-r, x+r, z+r), lambda a, b: math.hypot(a-x, b-z)-r, soft, ragged, amount)
def line(k, pts, w, soft=.5, ragged=.6, amount=1.0):
    def d(x, z):
        best = 1e9
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            vx, vz = bx-ax, bz-az; t = max(0, min(1, ((x-ax)*vx+(z-az)*vz)/(vx*vx+vz*vz)))
            best = min(best, math.hypot(x-ax-vx*t, z-az-vz*t))
        return best-w/2
    xs, zs = [p[0] for p in pts], [p[1] for p in pts]
    paint(k, (min(xs)-w/2, min(zs)-w/2, max(xs)+w/2, max(zs)+w/2), d, soft, ragged, amount)
for s in (-1, 1):
    x = lambda a, b: (min(s*a, s*b), max(s*a, s*b))
    a, b = x(5, 100); rect(EARTH, a, 136.5, b, 145)            # the tents' lane
    a, b = x(5, 122); rect(EARTH, a, 121.5, b, 134)            # the crossbowmen's ground
    a, b = x(9, 102); rect(EARTH, a, 150.6, b, 155.6, .5, .5); rect(CHURN, a, 151.9, b, 154.1, .5, .5, .9)   # the trenches
    rect(EARTH, a, 116.4, b, 121.4, .5, .5); rect(CHURN, a, 117.7, b, 119.9, .5, .5, .9)
    line(CHURN, [(s*4, 144.8), (s*98, 145.2)], 2.0, .8, .9, .8); line(CHURN, [(s*4, 128), (s*60, 128)], 1.8, .8, .9, .75)
    line(EARTH, [(s*5, 157.6), (s*100, 157.6)], 2.0, .9, .8)
    disc(CHURN, s*44, 153, 3.5); disc(CHURN, s*60, 119, 3.5)
rect(EARTH, -98, 163, -46, 188, 2.6, 4.5); rect(EARTH, 49, 175, 76, 190, 2.4, 4); rect(EARTH, 74, 162, 102, 170, 1.4, 1.6)
rect(EARTH, -45, 167, -10, 190, 2.6, 4.5, .95); rect(EARTH, 12, 170, 50, 188, 2.4, 4, .95); rect(EARTH, 20, 162.6, 58, 166, 1.6, 2.4, .9); disc(ASH, 29, 178, 1.5, .8, .5)
line(CHURN, [(2, 180), (16, 179), (29, 180), (50, 180)], 2.0, .8, 1, .85)
line(CHURN, [(-3, 174), (-22, 177), (-46, 174), (-63, 171), (-86, 172)], 2.4, .8, 1, .9)   # the crews' cart track
line(CHURN, [(0, 159), (27, 167.4), (52, 174), (72, 176.4), (108, 185)], 2.2, .8, .9, .8)
rect(CHURN, 77, 163, 97, 167, 1, 1.2); rect(STRAW, 78, 162, 96, 164, 1, 1, .8); disc(STRAW, 80, 157.4, 1.8); disc(STRAW, 92.6, 157.4, 1.8)
for q in ((-46, 140.4), (42, 141.2), (-85.4, 168.4)): disc(ASH, q[0], q[1], 1.5, .8, .5)
for x in (-69.5, -75.7, -81.9, -88.1, 50.5, 56.7, 62.9, 69.1): disc(STRAW, x, 142.4, 1.4, .8, .7, .55)
rows = bytearray()
for z in range(H):
    rows.append(0)
    for x in range(W): rows += bytes(int(round(255*min(1, G[k][z*W+x]))) for k in range(4))
c = lambda t, d: struct.pack(">I", len(d))+t+d+struct.pack(">I", zlib.crc32(t+d))
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "levels", "highcrown", "ground", "siege_ground.png")
open(out, "wb").write(b"\x89PNG\r\n\x1a\n"+c(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 6, 0, 0, 0))+c(b"IDAT", zlib.compress(bytes(rows), 9))+c(b"IEND", b""))
print(W, H, [round(sum(g)/PPM/PPM) for g in G], "m2")
