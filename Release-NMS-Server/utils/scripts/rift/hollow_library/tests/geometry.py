"""Check floor clearance at all configured desk, keeper and entry locations."""
from pathlib import Path
import struct
import zlib
import numpy as np
data=zlib.decompress(Path("zone/vfhollow.map").read_bytes()[12:])
vc,ic=struct.unpack_from("<II",data)
verts=np.frombuffer(data,dtype="<f4",offset=40,count=vc*3).reshape((-1,3))
idx=np.frombuffer(data,dtype="<u4",offset=40+vc*12,count=ic)
triangles=verts[idx].reshape((-1,3,3)).astype(float)
p,q,r=triangles.transpose(1,0,2)
u,v=q-p,r-p
det=u[:,0]*v[:,1]-v[:,0]*u[:,1]
valid=np.abs(det)>1e-7
det[~valid]=1
def heights(x,y):
    a=((x-p[:,0])*v[:,1]-(y-p[:,1])*v[:,0])/det
    b=((y-p[:,1])*u[:,0]-(x-p[:,0])*u[:,1])/det
    inside=valid & (a>=-1e-5) & (b>=-1e-5) & (a+b<=1.00001)
    return (p[:,2]+u[:,2]*a+v[:,2]*b)[inside]
spots=[(-83,0),(-78,-10),(-78,10)]
for x in (-60,0,60):
    for y in (-65,-23,23,65):
        assert any(abs(heights(x,y)-3.7)<.01)
        spots.append((x+6,y))
    spots.extend([(x,-79),(x,79)])
for x,y in spots:
    for dx,dy in ((0,0),(1,0),(-1,0),(0,1),(0,-1)):
        h=heights(x+dx,y+dy)
        assert any(abs(h)<.1) and not any((h>.1)&(h<9)),(x,y,h)
print("PASS: 12 desk tops and",len(spots),"clear locations")
