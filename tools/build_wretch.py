import numpy as np,json,struct
from pathlib import Path
def read(path):
 f=open(path,'rb');f.seek(12);n,t=struct.unpack('II',f.read(8));j=json.loads(f.read(n));f.read(8);b=bytearray(f.read())
 def xyz(i):
  a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]
  return np.frombuffer(b,'<f4',a['count']*3,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3).copy()
 return j,b,[xyz(m['primitives'][0]['attributes']['POSITION']) for m in j['meshes']]

from math import sin,cos,pi
bones=[('Root',-1,(0,-1,0)),('Pelvis',0,(0,-.26,0)),('Spine',1,(0,.01,0)),('Chest',2,(0,.25,.02)),('Neck',3,(0,.39,.09)),('Skull',4,(0,.47,.17)),('Train',1,(0,-.56,0)),('Hem',6,(0,-.85,0)),('Tendril',7,(-.34,-.91,-.22))]
for s,n in [(-1,'L'),(1,'R')]:
 i=len(bones)
 bones.extend([('Shoulder_'+n,3,(s*.2,.32,0)),('Elbow_'+n,i,(s*.24,.1,-.06)),('Claw_'+n,i+1,(s*.24,-.1,-.12))])
def smooth(a):
 a=np.clip(a,0,1);return a*a*(3-2*a)
def skin(p,head):
 x,y,z=p.T
 w=np.zeros((len(x),len(bones)))
 if head:w[:,5]=1
 else:
  w[:,7]=1
  for i,h,r in [(6,-.78,.1),(1,-.46,.2),(2,-.14,.13),(3,.15,.105),(4,.35,.08)]:
   a=smooth((y-h+r)/(2*r));w*=1-a[:,None];w[:,i]=a
  for s,i in [(-1,9),(1,12)]:
   a=smooth((s*x-.165)/.086)*smooth((y+.38)/.23)*smooth((.43-y)/.13)*smooth((.13-z)/.14)
   w*=1-a[:,None]
   q=smooth((.21-y)/.18);k=smooth((.01-y)/.2)
   w[:,i]=a*(1-q);w[:,i+1]=a*q*(1-k);w[:,i+2]=a*k*q
  a=smooth((-x-.30)/.15)*smooth((y+.93)/.14)
  w*=1-a[:,None];w[:,8]=a
 ids=np.argsort(-w,axis=1)[:,:4];v=np.take_along_axis(w,ids,axis=1)
 return ids.astype('<u2'),(v/v.sum(1)[:,None]).astype('<f4')
def quat(rx,ry,rz):
 a,b,c=np.radians([rx,ry,rz])/2
 x,y,z=sin(a),sin(b),sin(c);i,j,k=cos(a),cos(b),cos(c)
 return [x*j*k-i*y*z,i*y*k+x*j*z,i*j*z-x*y*k,i*j*k+x*y*z]
def pose(name,t):
 u=t*pi*2;w=sin(u);v=cos(u);r=np.zeros((len(bones),3));m=np.zeros(3)
 def curve(keys):
  for (a,x),(b,y) in zip(keys,keys[1:]):
   if t<=b:return x+(y-x)*smooth((t-a)/(b-a))
  return keys[-1][1]
 r[2,0]=1.4*w;r[4,1]=3*sin(u-.7);r[5,2]=2*v;r[8,1]=6*w
 if name in ['Peek','Approach_Peek','Reveal']:
  a,b,c={'Peek':(curve([(0,0),(.15,0),(.62,.81),(.88,1),(1,1)]),0,0),'Approach_Peek':(1,curve([(0,0),(.23,0),(.76,1),(1,1)]),0),'Reveal':(1,1,curve([(0,0),(.18,.05),(.72,.88),(1,1)]))}[name]
  m[0]=(-.72+.17*a+.09*b)*(1-c)
  r[2,2]=-13*a*(1-c);r[3,2]=-9*a*(1-c);r[5,2]+=(-12*a+9*b)*(1-c)
  r[6,2]=-33*(1-c);r[7,2]=33*(1-c)
  r[12,2]=32*b*(1-c);r[13,0]=-26*b*(1-c)
 elif name in ['Walk','Chase','Crawl']:
  fast=name=='Chase';crawl=name=='Crawl';amp=1.55 if fast else 1
  m[:2]=[.036*w,-.018*amp*cos(2*u)]
  r[1]=[0,6*w,3*w];r[2]=[12 if fast else 3,-11*w,3*sin(u+.4)]
  r[3,1]=-6*w;r[4,1]=8*w;r[5,0]=-6 if fast else -2
  r[6,0]=6*sin(u-.8);r[7,0]=4*sin(u-1.4);r[8,1]=18*sin(u-1.1)
  for s,i in [(-1,9),(1,12)]:
   r[i]=[-7+s*18*amp*w,s*5*v,s*8];r[i+1,0]=-14-13*s*sin(u-.5);r[i+2,2]=s*9*v
  if fast:
   # Two uneven impacts per stride. The chest drops before the skull catches up.
   impact=max(0,cos(2*u-.24))**4
   r[2,0]+=10*impact
   r[3,1]+=7*sin(u+.6)
   r[5,0]-=8*max(0,cos(2*u-.82))**3
   r[13,0]-=19*max(0,w)**2
  if crawl:
   m[1]=-.475+.026*cos(2*u);r[1]=[67,5*w,0];r[2]=[9,-9*w,0];r[3]=[3,7*w,0]
   r[4]=[-36,5*w,0];r[5]=[-25,0,7*v];r[6]=[7,0,4*w];r[7]=[-74,0,0]
   for s,i in [(-1,9),(1,12)]:
    r[i]=[-80+23*s*w,0,s*22];r[i+1]=[-15-17*s*v,0,0];r[i+2,0]=22*s*v
    # Keep one claw extended through contact, then pull the torso past it.
    plant=max(0,s*w)**2
    r[i,0]-=18*plant
    r[i+1,0]+=13*plant
    r[3,1]+=s*6*plant
 elif name=='Lunge':
  a=curve([(0,0),(.23,-.24),(.34,.73),(.43,1),(.56,1),(.72,.81),(1,.48)])
  m[2]=.27*a;r[2,0]=18*a;r[4,0]=-12*a;r[5,2]=15*curve([(0,0),(.31,-.15),(.46,1),(.61,.83),(1,.35)])
  r[12,0]=-69*a;r[13,0]=-24*a;r[9,0]=-46*a;r[10,0]=-21*a
 elif name=='Hit_Stagger':
  a=curve([(0,0),(.14,1),(.43,.37),(.62,.53),(1,0)])
  r[2]=[-15*a,17*a,9*a];r[5,0]=-12*a
 elif name in ('Appear','Disappear'):
  a=smooth(t if name=='Disappear' else 1-t);r[2,0]=9*a;r[5,0]=23*a
 return m,r
def build(path,out):
 j,b,p=read(path)
 def add(arr,kind):
  while len(b)%4:b.append(0)
  arr=np.asarray(arr,dtype='<u2' if kind=='JOINT' else '<f4')
  j['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=arr.nbytes));b.extend(arr.tobytes())
  a=dict(bufferView=len(j['bufferViews'])-1,componentType=5123 if kind=='JOINT' else 5126,count=len(arr),type='VEC4' if kind=='JOINT' else kind)
  if kind=='SCALAR':a.update(min=[float(arr.min())],max=[float(arr.max())])
  j['accessors'].append(a);return len(j['accessors'])-1
 nodes=j['nodes'];base=len(nodes);j['scenes'][0]['nodes'].append(base);ib=[]
 for i,(name,parent,pos) in enumerate(bones):
  d=np.array(pos)-np.array(bones[parent][2] if parent>=0 else (0,0,0))
  nodes.append(dict(name=name,translation=d.tolist()))
  if parent>=0:nodes[base+parent].setdefault('children',[]).append(base+i)
  mat=np.eye(4);mat[3,:3]=-np.array(pos);ib.append(mat)
 j['skins']=[dict(joints=list(range(base,len(nodes))),skeleton=base,inverseBindMatrices=add(ib,'MAT4'))]
 for i,mesh in enumerate(j['meshes']):
  ids,val=skin(p[i],i==0);nodes[i]['skin']=0
  mesh['primitives'][0]['attributes'].update(JOINTS_0=add(ids,'JOINT'),WEIGHTS_0=add(val,'VEC4'))
 j['animations']=[]
 for name,dur in dict(Idle=3.7,Peek=1.55,Approach_Peek=1.35,Reveal=1.65,Walk=1.36,Chase=.62,Crawl=.78,Lunge=.52,Hit_Stagger=.91,Appear=1.15,Disappear=1.15).items():
  times=np.linspace(0,dur,round(dur*120)+1);ti=add(times,'SCALAR')
  sam=[];ch=[];poses=[pose(name,t/dur) for t in times]
  for i in range(len(bones)):
   vals=[m+bones[0][2] if i==0 else quat(*r[i]) for m,r in poses]
   sam.append(dict(input=ti,output=add(vals,'VEC3' if i==0 else 'VEC4')))
   ch.append(dict(sampler=i,target=dict(node=base+i,path='translation' if i==0 else 'rotation')))
  j['animations'].append(dict(name=name,samplers=sam,channels=ch))
 j['buffers'][0]['byteLength']=len(b)
 s=json.dumps(j,separators=(',',':')).encode();s+=b' '*(-len(s)%4)
 Path(out).write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(s)+len(b),len(s),b'JSON')+s+struct.pack('<I4s',len(b),b'BIN\0')+b)

if __name__ == "__main__":
 import argparse
 parser = argparse.ArgumentParser(description="Rig the lit or unlit Wretch source GLB.")
 parser.add_argument("source", type=Path)
 parser.add_argument("output", type=Path)
 args = parser.parse_args()
 if args.source.resolve() == args.output.resolve():
  parser.error("Choose a separate output path to preserve the source model.")
 build(args.source, args.output)
