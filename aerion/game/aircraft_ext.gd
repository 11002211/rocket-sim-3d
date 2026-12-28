extends Node3D

const METAL=Color("8899a6")
const DARK=Color("202734")
const TRIM=Color("f4b529")
const SPAN=[7.6,5.1,10.8,6.8]
const HEIGHT=[.88,-.24,.94,.04]
const DORSAL=[.63,.49,.58,.48,.51,.5,.56,.62,.71,.48,1.07,.54]
var props=[]
var nozzles=[]
var nav=[]
var landing
var canopy
var airbrake
var finishes={}

func group(parent,at):
 var n=Node3D.new()
 parent.add_child(n)
 n.position=at
 return n

func piece(parent,mesh,at,color,light=false):
 var node=MeshInstance3D.new()
 node.mesh=mesh
 parent.add_child(node)
 node.position=at
 var key=color.to_html()+str(light)
 if not finishes.has(key):
  var m=StandardMaterial3D.new()
  m.albedo_color=color
  m.metallic=.34
  m.roughness=.31
  if color.a<1.:
   m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   m.roughness=.11
  if light:
   m.emission_enabled=true
   m.emission=color
   m.emission_energy_multiplier=2.
  finishes[key]=m
 node.material_override=finishes[key]
 return node

func box(parent,at,size,color):
 var mesh=BoxMesh.new()
 mesh.size=size
 return piece(parent,mesh,at,color)

func barrel(parent,at,r,length,color,light=false):
 var mesh=CylinderMesh.new()
 mesh.top_radius=r
 mesh.bottom_radius=r
 mesh.height=length
 mesh.radial_segments=20
 var node=piece(parent,mesh,at,color,light)
 node.rotation.x=PI*.5
 return node

func brace(parent,a,b,r):
 var rod=box(parent,(a+b)*.5,Vector3(r,r,a.distance_to(b)),METAL)
 rod.basis=Basis(Quaternion(Vector3.BACK,(b-a).normalized()))

# Cross sections along local Z: station, half-width, half-height, lateral and vertical offset.
func loft(parent,at,sections,color,sides=16):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in sections.size():
  var s=sections[i]
  for j in sides:
   var angle=TAU*j/sides
   st.add_vertex(Vector3(s[3]+s[1]*cos(angle),s[4]+s[2]*sin(angle),s[0]))
   if i==0:continue
   var a=(i-1)*sides+j
   var b=(i-1)*sides+(j+1)%sides
   for k in [a,a+sides,b,b,a+sides,b+sides]:st.add_index(k)
 var end=(sections.size()-1)*sides
 for j in range(1,sides-1):
  for k in [0,j,j+1,end,end+j+1,end+j]:st.add_index(k)
 st.generate_normals()
 return piece(parent,st.commit(),at,color)

func foil(parent,at,side,length,root,tip,thickness,sweep,rise,color):
 var wing=loft(parent,at,[[0.,root,thickness,0.,0.],[length*.28,root*.86,thickness*.88,-side*sweep*.21,rise*.18],[length,tip,thickness*.29,-side*sweep,rise]],color,12)
 wing.rotation.y=side*PI*.5
 return wing

func build(idx,mods,paint_color):
 var i=idx-8
 var cargo=idx==10
 var stealth=idx==11
 var span=SPAN[i]*(1.+.034*mods[1])
 var y=HEIGHT[i]
 var sweep=[0.,.48,.65,-2.45][i]
 var root_z=[0.,0.,.15,1.35][i]
 var w=[.8,.56,1.22,1.54][i]
 var h=DORSAL[idx]
 var tail=[5.2,4.,6.7,5.3][i]
 var nose=[-3.9,-3.4,-5.4,-6.4][i]
 var shell=loft(self,Vector3.ZERO,[[nose,.045,.05,0.,-.08],[nose*.72,w*.72,h*.81,0.,0.],[nose*.32,w,h,0.,0.],[tail*.37,w,h,0.,0.],[tail*.76,w*.56,h*.57,0.,.36],[tail,.14,.13,0.,.57]],paint_color,6 if stealth else 20)
 shell.name="Fuselage"
 var glass=SphereMesh.new()
 glass.radial_segments=24
 glass.rings=12
 canopy=piece(self,glass,Vector3(0,h*.72,nose*(.59 if cargo else .42)),Color(.045,.14,.22,.79))
 canopy.scale=Vector3(1.85*w if not stealth else 1.14,.98 if not cargo else 1.32,2.45 if not stealth else 3.35)
 landing=group(self,Vector3.ZERO)
 if not stealth:
  var fin=foil(self,Vector3(0,.46,tail*.82),1,2.6 if cargo else 1.74,1.42 if idx==9 else 1.17,.55,.13,.7,0.,paint_color)
  fin.rotate_z(PI*.5)
 for side in [-1.,1.]:
  var base=Vector3(0,y,root_z)
  var tip=base+Vector3(side*span,.28,sweep)
  foil(self,base,side,span,[1.24,.95,1.85,2.26][i],[.76,.34,.9,.47][i],[.17,.105,.32,.13][i],sweep,.28,paint_color)
  var lamp=piece(self,SphereMesh.new(),tip,Color("ff4825") if side<0 else Color("38d970"),true)
  lamp.scale=Vector3.ONE*.16
  nav.append(lamp)
  if stealth:
   var v=foil(self,Vector3(side*.94,.18,3.64),side,2.48,1.35,.42,.115,1.15,0.,paint_color)
   v.rotate_z(side*.99)
   barrel(self,Vector3(side*.77,0,2.06),.49,4.55,DARK)
   barrel(self,Vector3(side*.77,0,4.35),.45,.32,METAL)
   nozzles.append(barrel(self,Vector3(side*.77,0,4.53),.368,.05,Color("7054ff"),true))
  else:
   var top=3.02 if cargo else (2.16 if idx==8 else .55)
   foil(self,Vector3(0,top,tail*.82+(.68 if idx!=9 else 0.)),side,3.9 if cargo else 2.35,.84,.39,.1,.43,.08,paint_color)
   var engine=Vector3(side*[2.68,1.87,3.68][i],y+(.33 if idx==8 else -.08),-.88)
   var radius=.54 if cargo else .372
   barrel(self,engine,radius,2.45,paint_color)
   barrel(self,engine+Vector3.FORWARD*1.19,radius*1.025,.18,METAL)
   var hub=group(self,engine+Vector3.FORWARD*1.36)
   props.append(hub)
   barrel(hub,Vector3.ZERO,.18,.38,DARK)
   var count=5 if cargo else 3
   var length=1.48 if cargo else 1.04
   for j in count:
    var blade=group(hub,Vector3.ZERO)
    blade.rotation.z=j*TAU/count
    box(blade,Vector3.UP*length*.5,Vector3(.14,length,.052),DARK).rotation.y=.32
    box(blade,Vector3.UP*length,Vector3(.14,.13,.06),TRIM)
  if idx==8:
   var pontoon=Vector3(side*1.62,-1.23,0)
   loft(self,pontoon,[[-3.54,.04,.04,0.,.34],[-2.68,.33,.26,0.,.04],[.6,.35,.28,0.,0.],[3.24,.12,.11,0.,.19]],METAL,10)
   for z in [-1.48,1.36]:
    brace(self,Vector3(side*.46,-.28,z),pontoon+Vector3.BACK*z,.115)
   brace(self,pontoon,Vector3(side*3.84,y,0),.09)
  elif idx==9:
   barrel(self,tip+Vector3.DOWN*.14,.126,1.38,TRIM)
  elif cargo:
   brace(self,Vector3(side*1.04,-.46,2.62),Vector3(side*.52,.07,5.59),.096)
   for j in 5:
    box(self,Vector3(side*1.2,.2,j*.69-1.36),Vector3(.05,.25,.37),DARK)
  if idx!=8:
   wheel(side*(1.42 if cargo else 1.),.62,cargo)
 if idx!=8:wheel(0.,nose*.61,false)
 if cargo:box(self,Vector3(0,.07,5.59),Vector3(1.13,.09,.11),DARK)
 attach_new_upgrades(self,idx,mods)
 return {"props":props,"nozzles":nozzles,"nav":nav}

func wheel(x,z,heavy):
 var r=.41 if heavy else .29
 var center=Vector3(x,r-1.52,z)
 brace(landing,Vector3(x*.54,0,z),center,.145)
 for dx in ([-.15,.15] if heavy else [0.]):
  var tire=barrel(landing,center+Vector3.RIGHT*dx,r,.24,DARK)
  tire.rotation=Vector3(0,0,PI*.5)
 var hub=barrel(landing,center,r*.46,.57 if heavy else .26,METAL)
 hub.rotation=Vector3(0,0,PI*.5)

func attach_new_upgrades(parent,idx,mods):
 if mods.size()<10:return
 var h=DORSAL[idx]
 if mods[7]>0:
  airbrake=group(parent,Vector3(0,h,1.06))
  box(airbrake,Vector3(0,0,.43),Vector3(.72,.065,.86),METAL)
  for side in [-1.,1.]:
   var y=HEIGHT[idx-8] if idx>=8 else (.75 if idx==1 else 0.)
   for x in [1.62,2.22]:
    barrel(parent,Vector3(side*x,y-.09,1.53 if idx==11 else .61),.072,1.22,METAL)
 if mods[8]>0:
  var dome=piece(parent,SphereMesh.new(),Vector3(0,h,.36),METAL)
  dome.scale=Vector3(.66,.44,.8)
  for side in [-1.,1.]:
   box(parent,Vector3(side*.21,h+.09,-.21),Vector3(.044,.38,.19),DARK).rotation.x=.34
 if mods[9]>0 and idx!=0:
  for side in [-1.,1.]:
   if idx>=8:
    var x=[2.68,1.87,3.68,.77][idx-8]
    var y=HEIGHT[idx-8]+[.33,-.08,-.08,-.04][idx-8]
    barrel(parent,Vector3(side*x,y,4.16 if idx==11 else -1.83),[.39,.39,.56,.51][idx-8],.14,TRIM)
   else:
    barrel(parent,Vector3(side*.54,.03,-1.12),.18,.26,METAL)
    barrel(parent,Vector3(side*.54,.03,-1.27),.14,.05,DARK)

func animate(f,dt,cockpit):
 if airbrake:airbrake.rotation.x=move_toward(airbrake.rotation.x,-.78 if f.brake else 0.,dt*2.)
 if not landing:return
 landing.visible=f.gear>.02
 landing.scale.y=maxf(.01,f.gear)
 canopy.visible=not cockpit
 for prop in props:prop.rotate_z(dt*(3.+f.rpm*123.))
 for nozzle in nozzles:
  nozzle.material_override.emission_energy_multiplier=.32+3.6*smoothstep(.51,1.,f.rpm)
