"""Bake the owner's north-up survey. Run with Python, NumPy and SciPy."""
from pathlib import Path
import numpy as np
import json
import sys
from scipy.interpolate import RectBivariateSpline, PchipInterpolator
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

# 30 m transects read from the colour bands, north to south, in metres.
grid = np.array([
 [19,32,41,45,42,35,20,17,21,17,25,29,20],
 [26,36,43,44,39,32,21,25,22,21,32,34,23],
 [33,35,34,38,27,17,25,29,27,22,26,29,20],
 [27,30,30,22, 9,17,26,28,28,20,21,24,18],
 [ 3, 6, 8, 7,12,20,21,23,21,17,25,27,21],
 [ 1, 2, 6,13,16,19,20,13,12,14,24,26,19],
 [ 0, 2, 7,12,14,13,10, 6, 9,10,18,21,16],
 [ 1, 3, 8,10,11, 9, 5, 3, 6, 9,18,19,14],
 [ 3, 6, 8, 7, 6, 4, 1, 1, 2, 8,17,21,15],
 [ 8, 7, 9, 6, 3, 1, 0, 1, 3,11,20,19,13],
 [13, 8, 8, 8, 5, 2, 1, 2, 5, 9,14,16,11],
 [17,13, 9,10, 8, 7, 8, 6, 6, 8,12,17,16],
 [21,18,13,14,12,11,10, 9,10,12,15,21,22]])
axis=np.arange(0,361,30)
x,y=np.meshgrid(np.linspace(0,360,505),np.linspace(360,0,505))
rng=np.random.default_rng(325)
def noise(scale):
    a=gaussian_filter(rng.normal(size=x.shape),scale)
    return a/a.std()
def fade(t):
    t=np.clip(t,0,1)
    return t*t*(3-2*t)
def mix(a,b,t):
    return a+(b-a)*t
def ribbon(points):
    p=np.array(points)
    d=np.r_[0,np.linalg.norm(np.diff(p[:,:2],axis=0),axis=1).cumsum()]
    samples=PchipInterpolator(d,p)(np.linspace(0,d[-1],int(d[-1]*5)))
    dist,idx=cKDTree(samples[:,:2]).query(np.stack([x,y],axis=-1))
    return dist,samples[idx,2]

u=x+noise(13)*4
v=y+noise(16)*4
h=RectBivariateSpline(axis,axis,grid[::-1]).ev(v,u)
h+=fade(h/22)*(1.7*noise(10)+.54*noise(3)+.12*noise(1))
# Expose tilted rock beds on the high slopes. Drainage follows the fall
# line of the warped surface, leaving narrow spurs between channels.
rock=fade((h-7)/18)
strata=h+.061*u-.034*v+noise(4)*.31
h+=rock*(.64*np.sin(strata*1.38)+1.35*(.55-np.abs(noise(6))))
for _ in range(4):
    dy,dx=np.gradient(gaussian_filter(h,2))
    slope=np.hypot(dx,dy)
    flow=np.ones_like(h)

    for step in range(14):
        incoming=np.zeros_like(h)
        for axis,velocity in [(0,dy),(1,dx)]:
            weight=np.abs(velocity)/(np.abs(dx)+np.abs(dy)+.025)
            for sign in [-1,1]:
                incoming+=np.roll(flow*weight*(sign*velocity<0),sign,axis)
        flow=1+incoming*.94
        flow[[0,-1],:]=flow[:,[0,-1]]=1
    h-=.115*rock*fade(slope/.42)*gaussian_filter(np.log(flow),.75)
# Scoured lake and stream beds
for width,line in [
 (9,[(225,138,1),(207,113,0),(168,94,0),(137,82,.4),(176,68,.1),(192,35,.9)]),
 (6,[(8,234,.6),(34,212,0),(18,181,0),(34,150,.4),(10,127,1)])]:
    dist,bed=ribbon(line)
    h=mix(h,bed,fade((width+8-dist+noise(6)*2)/10))

# Travel corridors. Height is the third ordinate at each bend.
roads=[
 [(180,0,10),(180,8,10),(169,18,9),(126,35,8),(95,41,8),(65,62,7),(35,100,7),(55,125,8),(54,149,9),(81,168,11),(105,175,12)],
 [(180,0,10),(180,8,10),(204,24,8),(238,39,7),(253,67,10),(275,82,15),(295,86,20),(295,95,20)],
 [(105,175,12),(145,166,12),(170,178,14),(190,202,17),(202,223,21),(215,245,26),(215,270,28)],
 [(35,100,7),(69,122,8),(96,134,9),(105,175,12),(90,188,12),(78,204,13),(59,231,18),(68,256,23),(55,280,30),(76,300,36),(85,325,43)],
 [(55,280,30),(101,293,31),(149,316,29),(184,305,27),(198,277,28),(207,274,28),(215,270,28),(257,298,25),(289,302,28),(310,320,34)],
 [(105,175,12),(118,187,12),(130,205,17),(170,220,20),(202,223,21)],
 [(145,166,12),(175,144,9),(191,123,4),(200,105,2.4)],
 [(257,298,25),(285,263,23),(305,225,24),(268,192,15),(220,166,9),(170,178,14)],
 [(78,204,13),(57,196,7),(25,190,2.5)]]
main=np.zeros_like(x)
trail=main.copy()
nearest=np.full_like(x,500)
for i,line in enumerate(roads):
    d,z=ribbon(line)
    w=2.45 if i<3 else 1.35
    h=mix(h,z,fade((w+10-d)/9))
    paint=fade((w+.6-d+noise(2)*.28)/1.1)
    if i<3:
        main=np.maximum(main,paint)
    else:
        trail=np.maximum(trail,paint)
    nearest=np.minimum(nearest,d)
# Level the inhabited terraces, retaining eroded margins.
for a,b,rx,ry,z in [(85,325,9,8,43),(55,280,10,9,30),(215,270,25,22,28),
 (170,220,13,10,20),(105,175,28,22,12),(310,320,13,12,34),
 (35,100,10,9,7),(295,95,14,10,20),(180,0,8,5,10),(305,225,4,4,24),
 (25,190,4,4,2.5),(200,105,3,3,2.4)]:
    r=np.hypot((x-a)/rx,(y-b)/ry)
    h=mix(h,z,fade((1.6-r)/.6))
h=mix(h,gaussian_filter(h,4.2),fade((6-nearest)/3))
h=np.clip(h,0,45)
print('Range',h.min(),h.max())
paths=[]
for line in roads:
    p=np.array(line)
    s=np.r_[0,np.linalg.norm(np.diff(p[:,:2],axis=0),axis=1).cumsum()]
    q=PchipInterpolator(s,p)(np.arange(0,s[-1],.5))
    z=map_coordinates(h,[(360-q[:,1])*1.4,q[:,0]*1.4])
    paths.append(q[:,:2].round(3).tolist())
    grade=max(abs(np.diff(z)))*2
    print('Peak grade near',q[np.argmax(abs(np.diff(z)))].round(1),round(grade,2))
    assert grade < .8, "Steep road segment"
np.stack([h,main,trail,nearest]).astype('<f4').tofile(Path(__file__).with_name('survey.f32'))
if "--routes" in sys.argv:
    Path(sys.argv[sys.argv.index("--routes")+1]).write_text(json.dumps(paths))
