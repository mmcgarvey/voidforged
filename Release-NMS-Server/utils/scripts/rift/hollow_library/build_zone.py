"""Offline zone kit build. No deployment or network steps."""
from pathlib import Path
import sys, math, random, struct, tempfile, subprocess, shutil, zlib
from types import SimpleNamespace
import os
sys.path.insert(0,os.environ.get('ZONEKIT_DIR','C:/NMS/riftzones/zonekit'))  # the user's own zone kit: procedural boxes + PIL textures, no outside art
import make_zone as kit
import numpy as np
from PIL import Image, ImageDraw
rng=random.Random(9113)
out=Path('zone'); out.mkdir(exist_ok=True)
zone='vfhollow'
mesh=kit.Mesh()
colors={'limestone':(119,109,96),'floor':(96,91,89),'panel':(58,34,29),'oak':(109,62,36),
        'gilt':(205,152,65),'runner':(48,40,92),'glass':(58,131,141),'vellum':(237,211,153),
        'books':(49,28,21),'marble':(48,67,69),'lamp':(255,201,110)}
def texture(name,c):
    im=Image.new('RGB',(256,256),c); d=ImageDraw.Draw(im)
    if name=='books':
        for y in range(0,256,64):
            x=0
            while x<256:
                w=rng.randrange(6,17); h=rng.randrange(39,59)
                col=rng.choice(['#923d31','#297272','#8d6a36','#384967','#745343','#5f3051'])
                d.rectangle((x,y+60-h,x+w-2,y+60),col)
                for b in (y+65-h,y+70-h,y+53):d.line((x+1,b,x+w-3,b),'#d2aa5e')
                x+=w
            d.rectangle((0,y+60,255,y+63),'#8e5835')
    elif name=='runner':
        for x in (4,10,245,251):d.line((x,0,x,255),'#d8af60',2)
        for r in [100,78,38,22]:d.polygon([(128,128-r),(128+r,128),(128,128+r),(128-r,128)],outline='#c69c55',width=3)
    elif name in ('floor','limestone'):
        for y in range(0,256,64):
            d.line((0,y,255,y),'#403d3a',2)
            for x in range((y//64%2)*64,256,128):d.line((x,y,x,y+64),'#403d3a',2)
    elif name in ('oak','panel'):
        for y in range(256):
            t=rng.randrange(-9,10)
            d.line((0,y,255,y),tuple(v+t for v in c))
    elif name=='glass':
        for i in range(-256,512,32):
            for sign in (-1,1):d.line((i,0,i+256*sign,256),'#dbab52',3)
    return kit.dds_bytes(im)
def box(x,y,z,w,b,h,mat,angle=0):
    ca,sa=math.cos(angle),math.sin(angle)
    rot=np.array([[ca,-sa,0],[sa,ca,0],[0,0,1]])
    size=np.array([w,b,h])
    for i in range(3):
        j,k=(i+1)%3,(i+2)%3
        for sign in (-1,1):
            n=np.eye(3)[i]*sign
            u=np.eye(3)[j]*sign; v=np.eye(3)[k]
            if i!=2 and k!=2:u,v=v,-u
            ps=np.array([n+u*a+v*t for a,t in [(-1,-1),(1,-1),(1,1),(-1,1)]])*size/2
            points=ps@rot.T+[x,y,z+h/2]
            uv=np.array([[0,1],[1,1],[1,0],[0,0]],float)
            if mat not in ('books','runner','glass'):uv*=np.array([abs(u@size),abs(v@size)])/24
            mesh.add(points,np.tile(rot@n,(4,1)),uv,np.array([[0,1,2],[0,2,3]]),mat)
def shelf(x,y,a):
    box(x,y,0,17,3,17,'panel',a)
    box(x,y,1,16,3.1,15,'books',a)
    for z in (0,4.7,8.45,12.2,16):box(x,y,z,17.4,3.5,.45,'oak',a)
    for s in (-1,1):box(x+8.3*s*math.cos(a),y+8.3*s*math.sin(a),0,.6,3.8,17,'oak',a)
    box(x,y,17,18,4,.5,'gilt',a)
box(0,0,-2,194,194,2,'floor')
box(0,0,39,194,194,2,'panel')
for s in (-1,1):
    for a in (0,math.pi/2):
        def along(t,r,z,w,b,h,m):box(t*math.cos(a)-r*math.sin(a),r*math.cos(a)+t*math.sin(a),z,w,b,h,m,a)
        along(0,96*s,0,194,2,40,'limestone')
        for t in range(-80,81,20):
            shelf(t*math.cos(a)-91*s*math.sin(a),91*s*math.cos(a)+t*math.sin(a),a)
            along(t,94*s,20,14,2,14,'glass')
            along(t,93*s,19,16,3,1,'gilt')
        for t in range(-90,91,20):along(t,91*s,0,2,5,39,'marble')
        along(0,90*s,35,190,6,2,'oak')
    for y in (-60,0,60):
        for t in (-10,10):shelf(42*s,y+t,math.pi/2)
        for t in (-20,20):
            box(s*42,y+t,0,4,4,39,'marble')
            for z in (0,17,34):box(s*42,y+t,z,5,5,1,'gilt')
            box(s*42,y+t,18,5,5,4,'lamp')
        for x in (23*s,65*s):
            box(x,y,3,10,6,.7,'oak')
            for dx in (-4,4):box(x+dx,y,0,1,5,3,'panel')
            box(x,y,3.7,4,3,.12,'vellum',.16)
            box(x+3,y,3.7,.8,.8,1.8,'lamp')
    for y in (-40,40):box(0,y,35,191,2,4,'oak')
for y in range(-80,81,20):box(0,y,.02,18,20,.05,'runner')
for r,z in ((13,27),(9,24)):
    for i in range(16):
        a=math.pi*i/8
        x,y=r*math.cos(a),r*math.sin(a)
        box(x,y,z,r*.41,1,1,'gilt',a+math.pi/2)
        if i%2==0:box(x,y,z+1,1,1,3,'lamp')
        if i%4==0:box(x,y,z+1,.35,.35,38-z,'gilt')
P,N,U,I,F,M=mesh.arrays()
defs=[(k,'Opaque_MPLBasic.fx',k+'.dds',None) for k in mesh.materials]
files=[(k+'.dds',texture(k,colors[k])) for k in mesh.materials]
ter='ter_'+zone+'.ter'
zon=kit.zon_bytes({},SimpleNamespace(camps=[(x,y) for x in (-58,0,58) for y in (-60,0,60)],boss=(0,0)),lambda x,y:0,ter)
kit.pfs.write(str(out/(zone+'.eqg')),[(ter,kit.ter_bytes(P,N,U,I,F,M,defs)),(zone+'.zon',zon)]+files)
(out/(zone+'.zon')).write_bytes(zon)
assert len(kit.pfs.read(str(out/(zone+'.eqg'))))==len(files)+2
with tempfile.TemporaryDirectory(dir=out) as td:
    wd=Path(td).resolve()
    for n in ('azone.exe','zlib1.dll'):shutil.copy(Path(kit.AZONE_DIR)/n,wd/n)
    for ext in ('.eqg','.zon'):shutil.copy(out/(zone+ext),wd)
    subprocess.run([str(wd/'azone.exe'),zone],cwd=wd,check=True,capture_output=True)
    raw=(wd/(zone+'.map')).read_bytes()
    data=zlib.decompress(raw[12:])
    vc,ic=struct.unpack_from('<II',data)
    assert vc and ic>=len(I)*3
    (out/(zone+'.map')).write_bytes(raw)
print('Verified archive,',len(I),'triangles,',ic//3,'collision triangles')
