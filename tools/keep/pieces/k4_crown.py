"""The crown of lights: a tower and a stretch of wall in gilt openwork.   keep.py py tools/keep/pieces/k4_crown.py"""
import sys
from sculpt import *
O = "res://assets/castle/keep/k4/"; want = sys.argv[1:]
def go(n, *a, **k):
    if not want or n in want: sculpt(O + n, *a, **k)
def arch(x, y, w, y0, y1): return torch.minimum(torch.maximum(x.abs() - w, torch.maximum(y0 - y, y - y1)), torch.sqrt(x * x + (y - y1)**2 + 1e-9) - w)   # a round-headed hole
def tower(p):
    y = p[:, 1]; r = torch.sqrt(p[:, 0]**2 + p[:, 2]**2 + 1e-9)
    d = lathe(p, [(0, -.42), (.03, -.40), (.045, -.36), (.03, -.32), (.05, -.29), (.13, -.21), (.215, -.10), (.245, -.03), (.265, -.02), (.265, .03), (.235, .045), (.235, .56), (.27, .60), (.285, .64), (.285, .78), (.25, .78), (.25, .67), (.16, .67), (.16, .98), (.20, 1.01), (.20, 1.05), (.10, 1.24), (.022, 1.38), (.02, 1.40), (.045, 1.44), (.02, 1.48), (0, 1.50)])
    shell = torch.maximum(torch.maximum(r - .195, y - .54), .02 - y); d = ss(d, shell, .01)
    q = polar(p, 6, math.pi / 6); d = ss(d, torch.maximum(arch(q[:, 0], y, .052, .13, .36), .1 - q[:, 2]), .008)
    q = polar(p, 6); col = capsule(q, (0, .06, .245), (0, .50, .245), .020); d = su(d, col, .008); d = su(d, sphere(q, (0, .44, .247), .032), .006)
    hood = torch.maximum((torch.sqrt(polar(p, 6, math.pi / 6)[:, 0]**2 + (y - .36)**2) - .070).abs() - .010, .20 - polar(p, 6, math.pi / 6)[:, 2]); d = su(d, torch.maximum(torch.maximum(hood, .35 - y), r - .258), .006)
    m = polar(p, 8); d = ss(d, box(m, (0, .77, .27), (.040, .055, .09), .006), .006)
    m = polar(p, 6); d = ss(d, torch.maximum(arch(m[:, 0], y, .038, .74, .86), .05 - m[:, 2]), .006)
    d = d - .008 * (torch.sin(y * 110) * torch.cos(torch.atan2(p[:, 0], p[:, 2]) * 12)) * ((y > 1.06) & (y < 1.36))   # shingles
    # a watchman in the door that looks out
    f = p[:, 2]; niche = torch.maximum(arch(p[:, 0], y, .088, .06, .37), .12 - f); d = ss(d, niche, .008)
    man = su(capsule(p, (0, .08, .205), (0, .27, .205), .056, .064), ellipsoid(p, (0, .38, .208), (.042, .052, .042)), .02); sh = torch.maximum(ellipsoid(p, (0, .20, .268), (.058, .092, .016)), -(y - .06)); d = su(d, su(man, sh, .008), .006)
    d = su(d, capsule(p, (.078, .07, .25), (.078, .47, .25), .008), .004)
    return su(d, torch.maximum((torch.sqrt(p[:, 0]**2 + (y - .37)**2) - .105).abs() - .014, torch.maximum(.36 - y, (f - .235).abs() - .028)), .006)
go("crown_tower", weather(tower, .001, .0004, .0002), (-.33, -.45, -.33), (.33, 1.52, .33), res=420, tris=7000, tex=1024, geo=300,
   paint_a=lambda p: ((p[:, 1] > -.10) & (p[:, 1] < -.035)), paint_b=lambda p: ellipsoid(p, (0, .20, .275), (.046, .076, .014)) < 0)
def wall(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; m = mirror(p); mx = m[:, 0]
    d = box(p, (0, .32, 0), (.80, .36, .022), .004)
    s = .19; cx = (torch.round(x / s)).clamp(-4, 4) * s; lx = x - cx; hole = arch(lx, y, .058, .20, .40); d = ss(d, hole, .006)   # arches cut right through
    d = su(d, torch.maximum((torch.sqrt(lx * lx + (y - .40)**2) - .076).abs() - .010, torch.maximum(.40 - y, z.abs() - .036)), .006)
    hx = (torch.round(x / s - .5) + .5).clamp(-4.5, 4.5) * s; q = p.clone(); q[:, 0] = x - hx; d = su(d, capsule(q, (0, .19, .026), (0, .41, .026), .013), .006); d = su(d, sphere(q, (0, .40, .028), .022), .005)
    ro = (torch.round(x / s - .5) + .5).clamp(-3.5, 3.5) * s; d = ss(d, torch.maximum(torch.sqrt((x - ro)**2 + (y - .515)**2) - .026, z.abs() - .1), .005)   # small round lights over them
    for yy, hh in ((-.015, .030), (.165, .022), (.575, .026)): d = su(d, box(p, (0, yy, 0), (.82, hh, .046), .010), .006)
    bead = p.clone(); bead[:, 0] = x - torch.round(x / .048) * .048; d = su(d, torch.maximum(sphere(bead, (0, .575, .046), .017), x.abs() - .80), .004); d = su(d, torch.maximum(sphere(bead, (0, -.015, .046), .017), x.abs() - .80), .004)
    k = 4; e = .20; dx = x - (torch.round(x / e - .5) + .5).clamp(-3.5, 3.5) * e; disc = torch.maximum(torch.sqrt(dx**2 + (y - .075)**2) - .050, z.abs() - .034); d = su(d, disc, .004); rim = torch.sqrt((torch.sqrt(dx**2 + (y - .075)**2) - .052)**2 + (z.abs() - .032)**2) - .009; d = su(d, rim, .004)
    c = .16; t = x - torch.round(x / c) * c; mer = torch.maximum(torch.maximum(t.abs() - .052, (y - .67).abs() - .085), torch.maximum(z.abs() - .020, x.abs() - .77)); d = su(d, mer, .008)   # battlements
    # the gate in the middle: two buttresses and a gable with the Order's cross
    g = torch.maximum(torch.maximum(mx - .135, (y - .36).abs() - .40), z.abs() - .060) - .004; d = su(d, g, .008); gab = torch.maximum(mx * .78 + (y - .76) * .62 - .115, torch.maximum(.74 - y, z.abs() - .050)); d = su(d, gab, .008)
    d = ss(d, torch.maximum(arch(x, y, .062, .02, .27), (z.abs() - .2)), .008); d = su(d, capsule(m, (.128, .0, .062), (.128, .72, .062), .020), .008); d = su(d, sphere(m, (.128, .77, .062), .034), .008); d = su(d, sphere(p, (0, .975, 0), .036), .008)
    cr = torch.maximum(pattee(x, y - .52, .105), (z.abs() - .070)); return su(d, cr, .004)
go("crown_wall", weather(wall, .001, .0004, .0002), (-.84, -.06, -.09), (.84, 1.02, .09), res=420, tris=9000, tex=1024, geo=330,
   paint_a=lambda p: (torch.sqrt((p[:, 0] - (torch.round(p[:, 0] / .2 - .5) + .5).clamp(-3.5, 3.5) * .2)**2 + (p[:, 1] - .075)**2) < .043) & (p[:, 0].abs() > .15), paint_b=lambda p: (pattee(p[:, 0], p[:, 1] - .52, .100) < 0) & (p[:, 2].abs() > .06))
