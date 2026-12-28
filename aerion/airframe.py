"""Blender -b -t 4 -P airframe.py. Coordinates: X starboard, Y forward, Z up."""
import bpy,bmesh,os
from math import sin,cos,pi,sqrt
from mathutils import Vector as V
bpy.ops.wm.read_factory_settings(use_empty=True)
tau=pi*2
mats={}
for name,h,metal,rough in [
 ('Lacquer','ac231b',.24,.31),('Crimson','711712',.23,.4),('Ivory','f8e5b6',.03,.55),
 ('Canvas','eac880',.02,.68),('Oak','854224',.03,.35),('Maple','d98642',.03,.36),
 ('Nickel','bac0bb',.83,.28),('Graphite','27333b',.68,.32),('Tyre','171c20',.03,.85),
 ('Brass','df993c',.67,.27),('Leather','492317',.06,.52),('Glass','6297a6',.42,.12),
 ('Black','101719',.2,.62),('Alloy','849499',.55,.34),('Burn','ff8a32',.23,.3)]:
 m=bpy.data.materials.new(name);m.use_nodes=True
 b=m.node_tree.nodes.get('Principled BSDF')
 b.inputs['Base Color'].default_value=tuple((i/255)**2.2 for i in bytes.fromhex(h))+(1,)
 b.inputs['Metallic'].default_value=metal;b.inputs['Roughness'].default_value=rough
 mats[name]=m
red,dark,iv,cv,oak,ma,ni,gr,ty,br,le,gl,bk,al,hot=mats.keys()
def start(n,p=(0,0,0)):
 global name,origin,vs,fs,mi
 name=n;origin=V(p);vs=[];fs=[];mi=[]
def finish():
 mesh=bpy.data.meshes.new(name);mesh.from_pydata(vs,[],fs)
 used=list(dict.fromkeys(mi))
 for m in used:mesh.materials.append(mats[m])
 for face,m in zip(mesh.polygons,mi):
  face.material_index=used.index(m);face.use_smooth=True
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
 for e in bm.edges:
  if e.calc_face_angle(0)>.72:e.smooth=False
 bmesh.ops.split_edges(bm,edges=[e for e in bm.edges if not e.smooth])
 bm.to_mesh(mesh);bm.free();mesh.update()
 ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob);ob.location=origin
def loft(rings,m):
 n=len(rings[0]);k=len(vs)
 for i,row in enumerate(rings):
  vs.extend(V(v)-origin for v in row)
  if i:
   for j in range(n):
    a=k+(i-1)*n+j;b=k+(i-1)*n+(j+1)%n
    fs.append((a,b,b+n,a+n));mi.append(m if isinstance(m,str) else m[i-1])
 fs.extend([list(range(k,k+n)),list(range(len(vs)-n,len(vs)))])
 mi.extend([m,m] if isinstance(m,str) else [m[0],m[-1]])
def tube(a,b,r,m,n=10,end=None):
 a,b=V(a),V(b);z=(b-a).normalized();x=z.orthogonal().normalized();y=z.cross(x)
 loft([[p+rad*(x*cos(i*tau/n)+y*sin(i*tau/n)) for i in range(n)] for p,rad in [(a,r),(b,end or r)]],m)
def ball(p,r,m,n=20,s=10):
 x,y,z=p;a,b,c=r
 loft([[(x+a*cos(t)*cos(i*tau/n),y+b*cos(t)*sin(i*tau/n),z+c*sin(t)) for i in range(n)] for t in [(j/s-.5)*3.13 for j in range(s+1)]],m)
def hull(rows,colors,n=52):
 loft([[(rx*cos(i*tau/n),y,h+rz*sin(i*tau/n)) for i in range(n)] for y,rx,rz,h in rows],colors)
def disc(y,l,r,m,z=0):
 tube((0,y,z),(0,y+l,z),r,m,48)
def letter(txt,p,size,m,side=0):
 c=bpy.data.curves.new('Type','FONT');c.body=txt;c.align_x='CENTER';c.align_y='CENTER';c.size=size;c.extrude=.002
 ob=bpy.data.objects.new('Mark',c);bpy.context.collection.objects.link(ob);ob.location=p;ob.data.materials.append(mats[m])
 ob.rotation_euler=(pi/2,0,side*pi/2) if side else (0,0,0)
 bpy.context.view_layer.objects.active=ob;ob.select_set(True);bpy.ops.object.convert(target='MESH');ob.select_set(False)
# tapered shell
start('Keel')
hull([(-4.7,.043,.09,.10),(-4.45,.081,.135,.09),(-3.6,.145,.21,.08),(-3.48,.15,.22,.076),(-3.36,.16,.23,.07),(-2.5,.245,.32,.045),(-2.45,.25,.323,.04),(-1.4,.37,.44,.02),(-.77,.427,.476,0),(-.22,.463,.5,0),(.74,.504,.52,0),(1.21,.51,.525,0),(1.26,.51,.525,0),(1.56,.5,.515,0)],[dark,red,iv,red,red,br,red,red,red,red,red,iv,red])
for s in (-1,1):
 for z in [-.07,.065]:
  tube((s*.117,-4,z+.1),(s*.494,.55,z),.014,iv)
 for j in range(19):
  a=tau*j/19
  for y in [1.24,1.48]:
   ball((.51*cos(a),y,.52*sin(a)),(.014,)*3,ni,8,4)
# cockpit, padded rim, instrument panel and leather seat
ball((0,-.69,.45),(.35,.69,.09),bk,36)
for i in range(48):
 def rim(t):return (.347*cos(t),-.69+.68*sin(t),.458+.05*sin(t))
 tube(rim(i*tau/48),rim((i+1)*tau/48),.032,le)
ball((0,-1.12,.55),(.263,.1,.29),le)
ball((0,-.14,.515),(.34,.086,.185),gr)
for j in range(5):
 x=(j-2)*.113;z=.614-abs(x)*.29
 for r,y,m in [(.056,-.216,br),(.047,-.223,bk)]:
  tube((x,y,z),(x,y-.01,z),r,m,24)
 for k in range(10):
  a=k*.54-2.44
  tube((x+.036*sin(a),-.236,z+.036*cos(a)),(x+.043*sin(a),-.236,z+.043*cos(a)),.0028,iv,5)
tube((0,-.61,.51),(0,-.49,.7),.021,gr)
finish()
start('Pilot',(0,-.9,.55))
ball((0,-.9,.61),(.235,.16,.19),oak)
ball((0,-.9,.865),(.151,.163,.19),le,32)
ball((0,-.765,.842),(.118,.07,.11),ma)
for s in [-1,1]:
 ball((s*.14,-.9,.858),(.03,.075,.083),gr)
 ball((s*.064,-.745,.883),(.067,.039,.052),br)
 ball((s*.064,-.726,.885),(.054,.036,.042),gl)
 tube((s*.187,-.88,.655),(s*.088,-.525,.648),.069,oak,14,.047)
ball((0,-.895,.72),(.19,.179,.056),iv)
finish()
start('Radial')
for y,l,r,m in [(1.54,.12,.52,gr),(1.60,.031,.54,ni),(1.65,.32,.288,gr),(1.95,.068,.247,ni),(2,.075,.17,br)]:
 disc(y,l,r,m)
for j in range(9):
 a=j*tau/9
 def ray(r,y,d=0):return (r*sin(a)+d*cos(a),y,r*cos(a)-d*sin(a))
 tube(ray(.22,1.8),ray(.594,1.8),.119,gr,18)
 for k in range(10):
  r=.305+k*.027
  tube(ray(r,1.8),ray(r+.012,1.8),.142,al,16)
 for d in [-.072,.072]:
  tube(ray(.165,2,d*.6),ray(.554,1.934,d),.013,ni)
  ball(ray(.581,1.817,d),(.072,.112,.071),gr,12,6)
 tube(ray(.48,1.67),ray(.63,1.44),.044,oak)
 tube(ray(.63,1.44),ray(.63,1.25),.044,oak)
 ball(ray(.202,2.024),(.019,)*3,gr,8,4)
finish()
start('Prop',(0,2.12,0))
for s in [-1,1]:
 rows=[(.07,.056),(.27,.104),(.62,.122),(1,.083),(1.14,.068),(1.21,.044),(1.23,.012)]
 loft([[(s*w*cos(t),2.12+.022*sin(t)+w*cos(t)*(.72-r*.45),s*r) for t in [i*tau/18 for i in range(18)]] for r,w in rows],[oak,ma,ma,red,iv,red])
disc(2.16,.065,.157,br);ball((0,2.22,0),(.088,.09,.088),ni)
for j in range(8):ball((.118*sin(j*pi/4),2.228,.118*cos(j*pi/4)),(.017,)*3,gr,8,4)
finish()
# airfoil stations with scalloped fabric between battens
def wing(span,y,z,c,sweep,dihedral,m,kind='main'):
 rows=[];colors=[]
 for j in range(-100,101):
  u=abs(j/100);w=(1-.17*u)*sqrt(max(.001,1-(max(0,u-.86)/.14)**2))
  if kind=='jet':w=1-.79*u
  h=z+u*dihedral;cc=c*w;rib=.0012*cos(j*pi/2) if kind=='main' else 0.
  row=[]
  for i in range(36):
   t=i*tau/36;v=(1-cos(t))*.5
   thick=cc*.64*(.2969*sqrt(v)-.126*v-.3516*v*v+.2843*v**3-.1015*v**4)
   row.append((j*span/100,y+cc*(.5-v)-sweep*u,h+cc*.065*v*(1-v)+(thick+rib)*(1 if i<18 else -1)))
  rows.append(row)
  colors.append((red if u>.91 or .68<u<.72 else iv if .72<=u<.76 else m) if kind!='tail' else m)
 loft(rows,colors)
start('Upper')
wing(5.25,.45,1.41,1.48,.09,.09,cv)
for s in [-1,1]:
 for x in [.77,3.81]:
  for y in [-.19,.86]:
   a=(s*(x if x>1 else .38),y,-.29 if x>1 else .12);b=(s*x,y+.13,1.455)
   tube(a,b,.037 if x>1 else .029,oak,12)
   for end in [a,b]:ball(end,(.055,.069,.088),gr,10,5)
 for y in [-.19,.86]:
  tube((s*.42,y,-.29),(s*3.81,y+.13,1.47),.008,gr,6)
  tube((s*.77,y+.13,1.43),(s*3.81,y,-.27),.008,gr,6)
 for y in [-.19,.86]:tube((s*3.81,y,-.26),(s*3.81,.80-y,1.46),.006,ni,6)
finish()
start('Lower')
wing(4.94,.24,-.29,1.44,.07,.12,cv)
finish()
start('Mono')
wing(5.68,.21,-.26,1.97,.32,.43,al)
finish()
start('Delta')
wing(4.43,.21,-.21,3.8,2.22,.24,al,'jet')
finish()
# twin-tail swept airframe. Metal skins with separate intakes and exhaust rings.
start('JetHull')
hull([(-3.7,.32,.26,.08),(-3.21,.59,.475,.04),(-2.94,.65,.5,0),(-2.,.74,.57,0),(-1.,.78,.59,.01),(.61,.735,.55,0),(1.58,.652,.525,0),(2.16,.58,.46,0),(2.2,.573,.452,0),(3.,.424,.354,-.02),(3.8,.244,.215,-.055),(4.36,.096,.096,-.09),(4.7,.009,.01,-.113)],[gr,gr,al,al,al,al,al,iv,gr,gr,gr,gr])
for s in [-1,1]:
 for r,y,w,m in [(.402,-2.58,1.9,al),(.41,-2.69,.114,ni),(.43,-2.74,.07,gr),(.405,-2.93,.22,ni),(.39,-3.08,.166,gr),(.322,-3.115,.044,bk),(.257,-3.139,.025,hot),(.178,-3.143,.014,gr)]:
  tube((s*.586,y,.035),(s*.586,y+w,.035),r,m,36)
 for j in range(18):
  a=j*tau/18
  tube((s*.586+.388*cos(a),-3.07,.035+.388*sin(a)),(s*.586+.398*cos(a),-2.88,.035+.398*sin(a)),.017,al,6)
 for x,y in [(1.18,-.09),(1.68,-.49),(2.22,-.98)]:
  tube((x*s,y,.04),(x*s,y-.95,.04),.016,gr,6)
 tube((s*.65,-.7,.06),(s*.72,1.48,-.125),.387,al,24,.32)
 tube((s*.72,1.48,-.125),(s*.723,1.52,-.127),.284,bk,24)
 tube((s*.723,1.52,-.127),(s*.725,1.54,-.127),.131,gr,24)
 for j in range(5):
  tube((s*(.43+j*.045),1.2,.37-j*.044),(s*(.43+j*.045),1.57,.32-j*.044),.012,gr)
ball((0,-.23,.49),(.31,1.42,.11),gr)
ball((0,-.84,.69),(.264,.225,.34),bk)
ball((0,-.8,1.03),(.143,.14,.167),iv)
finish()
start('Tint')
ball((0,-.16,.491),(.468,1.63,.747),gl,42,20)
for h in [-.57,.59]:
 for i in range(20):
  def line(t):return (.476*cos(t)*sqrt(1-(h/1.63)**2),h-.16,.491+.752*sin(t)*sqrt(1-(h/1.63)**2))
  tube(line(i*pi/20),line((i+1)*pi/20),.019,gr)
finish()
start('Twin')
for s in [-1,1]:
 loft([[((.666+.48*h+.066*cos(t))*s,-1.97-.69*h+(.957-.343*h)*sin(t),.27+h) for t in [j*tau/24 for j in range(24)]] for h in [0,1.25,1.34,1.48,1.65]], [al,red,iv,gr])
 loft([[(s*x,-2.43-.358*x+(.969-.25*x)*sin(t),.05+.042*cos(t)-x*.065) for t in [j*tau/24 for j in range(24)]] for x in [.57,2.32,2.42]],[al,red])
finish()
start('Burner')
for s in [-1,1]:
 tube((s*.586,-3.148,.035),(s*.586,-4.49,.035),.241,hot,32,.008)
finish()
start('Tail')
wing(1.73,-3.95,.155,.93,.25,.06,iv,'tail')
ball((0,-4.065,.56),(.065,.565,.756),red,36,20)
for s in [-1,1]:
 tube((0,-3.98,1.05),(s*1.22,-4.1,.19),.008,gr)
 ball((s*.063,-4.04,.84),(.01,.217,.217),iv,24)
 ball((s*.073,-4.04,.84),(.01,.155,.155),red,24)
finish()
start('Rudder',(0,-4.38,.4))
ball((0,-4.54,.535),(.054,.275,.663),dark)
finish()
start('Elevator',(0,-4.48,.188))
ball((0,-4.592,.188),(1.45,.154,.028),red,44)
finish()
for s in [-1,1]:
 start('Port' if s<0 else 'Starboard',(s*3.18,-.47,-.205))
 ball((s*3.18,-.572,-.205),(1.22,.15,.022),dark,40)
 finish()
start('Struts')
tube((-1, .68,-1.16),(1,.68,-1.16),.047,gr)
for s in [-1,1]:
 for y in [-.674,1.28]:
  tube((s*.287,y,-.212),(s*.937,.68,-1.16),.046,gr)
 tube((s*.36,.85,-.23),(-s*.943,.68,-1.157),.009,ni)
 tube((0,-4.03,0),(0,-4.48,-.55),.043,gr)
finish()
for i,(x,y,z,r) in enumerate([(-1,.68,-1.16,.358),(1,.68,-1.16,.358),(0,-4.48,-.55,.125)]):
 start('Wheel'+str(i),(x,y,z))
 loft([[(x+r*w,y+r*h*cos(j*tau/36),z+r*h*sin(j*tau/36)) for j in range(36)] for w,h in [(-.22,.65),(-.23,.82),(-.17,.95),(-.095,1),(.095,1),(.17,.95),(.23,.82),(.22,.65)]],ty)
 for s in [-1,1]:
  for w,h,m in [(.24,.665,ni),(.26,.567,red),(.28,.21,br)]:
   tube((x,y,z),(x+r*w*s,y,z),r*h,m,32)
  for j in range(8):ball((x+r*.267*s,y+.4*r*cos(j*tau/8),z+.4*r*sin(j*tau/8)),(.012,)*3,ni,6,3)
 finish()
start('Glide')
hull([(1.55,.502,.514,0),(1.85,.425,.436,0),(2.1,.313,.32,0),(2.28,.155,.166,0),(2.31,.012,.012,0)],iv)
finish()
start('Cowl')
for k in range(48):
 a=k*tau/48
 def pt(t,r,y):return (r*cos(t),y,r*sin(t))
 loft([[pt(t,.682,1.51),pt(t,.693,1.95),pt(t,.664,2),pt(t,.618,2),pt(t,.641,1.96),pt(t,.635,1.51)] for t in [a,a+tau/48]],red)
finish()
start('Fairing')
for s in [-1,1]:
 ball((s*1,.58,-1.076),(.157,.612,.308),red,28)
finish()
start('Fin')
for s in [-1,1]:
 loft([[(s*(4.37+.23*h+.042*cos(t)), -2.01-.4*h+(.46-.28*h)*sin(t),.04+h) for t in [i*tau/16 for i in range(16)]] for h in [0,.66]],red)
finish()
start('Canopy')
ball((0,-.56,.467),(.385,1.09,.61),gl,32)
finish()
start('Tank')
ball((0,-.28,-.592),(.249,1.31,.227),al)
finish()
for j in range(5):
 x=(j-2)*.113;z=.614-abs(x)*.29
 start('Needle'+str(j),(x,-.24,z))
 tube((x,-.24,z),(x,-.24,z+.034),.003,iv,7)
 finish()
letter('A  07',(-1.82,.4,1.563),.47,gr)
letter('AERION',(1.93,.4,1.563),.343,gr)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('game/Swift.glb'),export_format='GLB',export_yup=True,export_cameras=False)
