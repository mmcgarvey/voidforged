import zlib,struct,collections,sys,os
# HEIST_NAV_DIR: folder with the zones' EQNAVMESH .nav files (the server's maps/nav)
def triangles(zone):
 d=zlib.decompress(open(os.path.join(os.environ['HEIST_NAV_DIR'],zone+'.nav'),'rb').read()[21:])
 pos=32
 for _ in range(struct.unpack_from('<I',d)[0]):
  ref,size=struct.unpack_from('<II',d,pos)
  pos+=8
  assert d[pos:pos+4]==b'VAND'
  np,nv=struct.unpack_from('<ii',d,pos+24)
  vertices=[struct.unpack_from('<3f',d,pos+100+12*i) for i in range(nv)]
  for j in range(np):
   poly=struct.unpack_from('<I13HBB',d,pos+100+12*nv+32*j)
   if poly[-1]>>6:continue
   vs=[vertices[k] for k in poly[1:1+poly[-2]]]
   for k in range(2,len(vs)): yield vs[0],vs[k-1],vs[k]
  pos+=size
if __name__=='__main__':
 for zone in ['highkeep','mistmoore']:
  pts=[v for t in triangles(zone) for v in t]
  print(zone,[(min(s),max(s)) for s in zip(*pts)],collections.Counter(round(y/5)*5 for x,y,z in pts).most_common(15))
from math import floor,ceil
def surface(zone,step):
 g=collections.defaultdict(set)
 for (x,h,y),(a,b,c),(p,q,r) in triangles(zone):
  det=(a-x)*(r-y)-(p-x)*(c-y)
  if abs(det)<.001:continue
  for i in range(ceil(min(x,a,p)/step),floor(max(x,a,p)/step)+1):
   for j in range(ceil(min(y,c,r)/step),floor(max(y,c,r)/step)+1):
    u=((i*step-x)*(r-y)-(j*step-y)*(p-x))/det
    v=((j*step-y)*(a-x)-(i*step-x)*(c-y))/det
    if min(u,v,1-u-v)>=-.001:g[i*step,j*step].add(round(h+u*(b-h)+v*(q-h),1))
 return g
if len(sys.argv)>1:
 zone,x,y,z,step,n,m=sys.argv[1:]
 x,y,z,step,n,m=map(int,(x,y,z,step,n,m))
 g=surface(zone,step)
 print('     '+''.join(str(i//10%10) if i%10==0 else ' ' for i in range(n)))
 for j in range(m):
  print('%4d '%(y+j*step)+''.join('#' if any(abs(h-z)<8 for h in g[x+i*step,y+j*step]) else ' ' for i in range(n)))
