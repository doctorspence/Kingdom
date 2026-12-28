import sys; sys.path.insert(0,'.')
from cloth import *
clear(); d=np.load('shirt0.npz'); o=from_faces('shirt',G2B(d['v']),d['t']); o=quads(o,11000); print('quads',len(o.data.polygons))
v=B2G(verts(o)); body_collider(.005)
y=v[:,1]; band=(np.abs(y-1.035)<.022)&(np.abs(v[:,0])<.26)
c=v.copy(); a=np.arctan2(v[:,0],v[:,2]+.005)
# the belt draws the loose cloth in; pleats form where there is too much of it
hw,hf,hb=.158,.118,.122; p=2.5; s_,c_=np.sin(a),np.cos(a); h=np.where(c_>0,hf,hb)
c[band,0]=(np.sign(s_)*np.abs(s_)**(2/p)*hw)[band]; c[band,2]=(np.sign(c_)*np.abs(c_)**(2/p)*h)[band]-.004
neck=(y>1.47)&(np.abs(v[:,0])<.085)
pin=np.zeros(len(v)); pin[band]=1; pin[neck]=.6
vv=sim(o,pin,frames=36,grow=.045,cinch=G2B(c),mass=.22,tension=9,bend=.25,quality=6)
li,ls,lt=faces(o); np.savez('shirt1.npz',v=B2G(vv),v0=v,li=li,ls=ls,lt=lt); print('sim done',vv.min(0),vv.max(0))
