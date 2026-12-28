extends Node3D
var noise=FastNoiseLite.new()
var batches={}
var traffic_nodes=[]
var cars=[]
var region=0
var quality=2
var woods=[]
var rng=RandomNumberGenerator.new()
var dome
var solar=DirectionalLight3D.new()
var env=Environment.new()
var sky_mat=ShaderMaterial.new()
var grain
var sock=Node3D.new()

var daylight=1.0
var storm=0.0

var elapsed=0.0

func height(x,z):
 var hills=absf(noise.get_noise_2d(x,z))+.36*absf(noise.get_noise_2d(x*2.3,z*2.3))
 var coast=x+380*noise.get_noise_2d(z*.46,50)
 var dist=Vector2(x,maxf(absf(z)-900,0)).length()
 var land=smoothstep(75,1950,dist)*(70+880*hills)*smoothstep(-1650,-660,coast)-smoothstep(-700,-1600,coast)*125+smoothstep(65,470,dist)*noise.get_noise_2d(x*4,z*4)*26
 if region==0:return land
 var k=smoothstep(95,930,dist)
 match region:
  1:return land*1.43
  2:return land*.28-k*36
  3:return land*.26+k*37
  4:return land*.16
  5:return land*.18+sin(x*.016+z*.008)*k*14.
  6:return land*.53-k*124
  7:return land*.27-k*18.
 return land
func material(col):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(col)
 m.roughness=.84
 return m
func part(p,size,c,rot=Vector3.ZERO,shape=0):
 var key=str(shape)+c
 if c=="544633" or shape==2:
  key+=str(Vector2i(floor(p.x/750.),floor(p.z/750.)))
 if not batches.has(key): batches[key]=[shape,c,[]]
 batches[key][2].append(Transform3D(Basis.from_euler(rot).scaled_local(size),p))
func beam(a,b,w,c):
 var d=b-a
 part((a+b)*.5,Vector3(w,w,d.length()),c,Basis.looking_at(d.normalized(),Vector3.UP if abs(d.normalized().y)<.99 else Vector3.RIGHT).get_euler())
func flush(parent=self):
 for item in batches.values():
  var mesh
  match item[0]:
   0: mesh=BoxMesh.new()
   1:
    mesh=CylinderMesh.new()
    mesh.radial_segments=7 if item[1]=="544633" else 16
    mesh.rings=0
    mesh.height=1.
   2:
    mesh=pine()
   3:
    mesh=SphereMesh.new()
    mesh.height=1.
    mesh.radial_segments=10
    mesh.rings=5
  var surface=material(item[1])
  if item[0]==2:surface.cull_mode=BaseMaterial3D.CULL_DISABLED
  if mesh is ArrayMesh:mesh.surface_set_material(0,surface)
  else:mesh.material=surface
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=mesh
  mm.instance_count=item[2].size()
  for i in mm.instance_count:mm.set_instance_transform(i,item[2][i])
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  if item[0]==2 or item[1]=="544633":
   woods.append(node)
   node.visibility_range_end=[620.,920.,1400.,1950.,3000.][quality]
   node.visibility_range_end_margin=70.
  parent.add_child(node)
 batches.clear()
func terrain():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var coords=[]
 for i in range(-140,141):
  coords.append(sign(i)*(abs(i)*7.+pow(abs(i)/140.,3.)*6700))
 var l=coords.size()
 for j in l:
  for i in l:
   var x=coords[i]
   var z=coords[j]
   st.add_vertex(Vector3(x,height(x,z),z))
   var k=j*l+i
   if i*j!=0:
    for idx in [k-l-1,k-l,k,k-l-1,k,k-1]:st.add_index(idx)
 st.generate_normals()
 for sea in [false,true]:
  var inst=MeshInstance3D.new()
  if sea:
   inst.mesh=PlaneMesh.new()
   inst.mesh.size=Vector2.ONE*16000
   inst.position.y=-12
  else:inst.mesh=st.commit()
  var mat=ShaderMaterial.new()
  mat.shader=preload('res://land.gdshader')
  mat.set_shader_parameter('grain',grain)
  mat.set_shader_parameter('sea',sea)
  mat.set_shader_parameter('zone',region)
  inst.material_override=mat
  inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(inst)
func hangar(x,z):
 var p=Vector3(x,0,z)
 part(p+Vector3(0,.04,0),Vector3(24,.14,19),'797368')
 part(p+Vector3(0,3,-9),Vector3(24,6,.28),'4a534f')
 for s in [-1,1]:
  part(p+Vector3(s*11.86,3,0),Vector3(.28,6,18),'747873')
  part(p+Vector3(s*6,7.01,0),Vector3(13,.27,19.3),'526168',Vector3(0,0,-s*.18))
  part(p+Vector3(s*9.4,3,9.1),Vector3(5,6,.2),'465b5a')
  for j in 18:part(p+Vector3(s*(7+j*.282),3,9.25),Vector3(.062,6,.08),'80887d')
  for j in 4:
   part(p+Vector3(s*(7.54+j*1.16),4.6,9.34),Vector3(1.03,1,.12),'203743')
  for j in 7:
   var a=p+Vector3(s*11.7,6,9-j*3)
   beam(a,a+Vector3(0,-6,0),.24,'433c30')
   beam(a,p+Vector3(0,8,9-j*3),.31,'433c30')
   beam(a,p+Vector3(0,6,9-j*3),.22,'433c30')
   beam(a+Vector3(-s*2,0,0),p+Vector3(0,8,9-j*3),.15,'433c30')
 for j in range(-8,9):
  beam(p+Vector3(j*1.3,6,9),p+Vector3(j*1.3,7.96-absf(j)*.22,9),.092,'413e31')
func village(x,z):
 var p=Vector3(x,height(x,z)-1,z)
 var h=rng.randf_range(4,11)
 part(p+Vector3.UP*h*.5,Vector3(9,h,13),'dcc69f')
 for s in [-1,1]:
  part(p+Vector3(s*2.37,h+1,0),Vector3(5.35,.4,14),'92432b',Vector3(0,0,-s*.42))
  for j in 3:part(p+Vector3(s*4.51,h-2,j*4-4),Vector3(.2,1.65,1.4),'26383c')
func airport():
 for x in [-43,43]:hangar(x,-28)
 for j in range(-6,7):
  for s in [-1,1]:
   part(Vector3(s*14,.03,j*100),Vector3(.28,.06,50),'eee9cf')
   part(Vector3(s*15,.26,j*100),Vector3(.25,.52,.25),'cb4023')
  part(Vector3(0,.042,j*100),Vector3(.4,.07,16),'f8edcc')
 for s in [-1,1]:
  for j in 5:part(Vector3(s*(2+j*2),.035,-635),Vector3(1,.07,22),'f4eed9')
 for j in 12:
  part(Vector3(-26+(j%4)*1.2,.64,-16+floor(j/4.)*1.2),Vector3(.9,1.28,.9),'95392b',Vector3.ZERO,1)
 for j in 8:
  part(Vector3(23+j*3,.47,-18),Vector3(2.88,.94,.88),'b89b63')
 for j in 41:
  var p=Vector3(-29,0,34-j*3)
  part(p+Vector3.UP*.79,Vector3(.12,1.57,.12),'6f5334')
  for h in [.61,1.24]:part(p+Vector3(0,h,0),Vector3(.09,.12,3),'ae8752')
 part(Vector3(21,4,-7),Vector3(.1,8,.1),'ded3b5',Vector3.ZERO,1)
 flush()
 add_child(sock)
 sock.position=Vector3(21,8,-7)
 for j in 7:part(Vector3(.26+j*.48,-j*.086,0),Vector3.ONE*(.91-j*.076)+Vector3(0,-.403+j*.076,0),'e6461c' if j%2==0 else 'f5eddd',Vector3(0,0,1.39),1)
 flush(sock)
func forest():
 for j in (145 if region in [5,7] else 1560):
  var x=rng.randf_range(-1560,2140)
  var z=rng.randf_range(-2650,2250)
  if j<340:
   x=rng.randf_range(66,235)*(-1 if j%2 else 1)
   z=rng.randf_range(-660,520)
  var y=height(x,z)
  if abs(x)<65 or y< -8 or y>395:continue
  var p=Vector3(x,y-.92,z)
  var h=rng.randf_range(6,18) if region not in [5,7] else 2.6
  part(p+Vector3.UP*h*.36,Vector3(.46,h*.74,.46),'544633',Vector3.ZERO,1)
  var shade=['243e32','385137','263d34','4a5a37'][j%4]
  part(p+Vector3.UP*h*.56,Vector3.ONE*h,shade,Vector3(0,j,0),2)
 for j in 128:
  var x=310+40*(j%12)
  var z=-1300+42*floor(j/12.)
  if height(x,z)<-9.:continue
  village(x,z)
  if region==4:
   var h=rng.randf_range(25,185)
   var p=Vector3(x,height(x,z)+h*.5-2,z)
   part(p,Vector3(28,h,28),'586977')
   for k in int(h*.19):part(p+Vector3.UP*(k*5-h*.5),Vector3(28.5,1.06,28.5),'a3b1b6')
 for i in 1250:
  var x=rng.randf_range(16,31)*(1 if i%2 else -1)
  var z=rng.randf_range(-63,45)
  part(Vector3(x,.11,z),Vector3(.02,rng.randf_range(.12,.32),.022),'777238',Vector3(.3,i,.46))
 flush()
func _ready():
 rng.seed=307
 noise.frequency=.00068
 noise.fractal_octaves=5
 var tex=FastNoiseLite.new()
 tex.frequency=.024
 tex.fractal_octaves=4
 var img=tex.get_seamless_image(512,512)
 img.generate_mipmaps()
 grain=ImageTexture.create_from_image(img)
 var we=WorldEnvironment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color('d9dfeb')
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color('dde7f5')
 env.ambient_light_energy=.53
 env.fog_enabled=true
 env.fog_light_color=Color('c6d8e2')
 env.fog_sun_scatter=.08
 env.fog_sky_affect=0.
 we.environment=env
 add_child(we)
 add_child(solar)
 solar.shadow_enabled=true
 solar.directional_shadow_max_distance=93
 solar.shadow_bias=.038
 solar.shadow_normal_bias=1.3
 dome=MeshInstance3D.new()
 dome.mesh=SphereMesh.new()
 dome.mesh.radius=9300
 dome.mesh.height=18600
 dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sky_mat.shader=preload('res://sky.gdshader')
 sky_mat.set_shader_parameter('grain',grain)
 dome.material_override=sky_mat
 add_child(dome)
 weather(1,0)
 terrain()
 airport()
 forest()
 waterways()
 traffic()
func weather(day,rain):
 daylight=day
 storm=rain
 var s=Vector3(.56,.14+day*.59,-.69).normalized()
 solar.look_at(-s)
 solar.light_energy=(.58+day*.28)*(1.-rain*.65)
 solar.light_color=Color('ffb373').lerp(Color('ffefd6'),day)
 env.ambient_light_energy=.33+.17*day
 env.fog_density= .00047+rain*.0013
 env.fog_light_color=Color('ffbba1').lerp(Color('bfd4e3'),day).lerp(Color('697c8a'),rain)
 sky_mat.set_shader_parameter('sun',s)
 sky_mat.set_shader_parameter('daylight',day)
 sky_mat.set_shader_parameter('storm',rain)
func tick(dt,cam,wind):
 elapsed+=dt
 for j in traffic_nodes.size():
  var a=elapsed*.051+j*1.53
  var node=traffic_nodes[j]
  node.position=Vector3(480*cos(a),430+sin(a*2)*25+j*113,800*sin(a))
  node.rotation=Vector3(0,PI-a,-.18)
 for i in cars.size():
  var z=fmod(i*467.+elapsed*18.,2816.)-1620
  cars[i].position=Vector3(81,height(81,z),z)
  cars[i].visible=cars[i].position.y>-10
 dome.global_position=cam
 sock.rotation.y=atan2(-wind.z,wind.x)+sin(elapsed*2)*.12
 sock.rotation.z=.07*sin(elapsed*5)
 sky_mat.set_shader_parameter('offset',Vector2(cam.x,cam.z)*.00017)

func pine():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 48:
  var t=j/48.
  var a=j*2.399
  var d=Vector3(sin(a),0,cos(a))
  var r=d.cross(Vector3.UP)
  var p=Vector3.UP*(t*.71-.22)
  var w=(1.-t)*(.18+.052*sin(j*24.33))+.019
  var q=p+d*w-Vector3.UP*w*.58
  var apex=p+Vector3.UP*.094
  for k in 3:
   var e=q+r*w*(k-1)*.37+d*(sin(k+j)*.026-.011)
   for v in [apex,e+r*w*.28,e-r*w*.28,p,e-r*w*.28,e+r*w*.28]:
    st.set_normal((Vector3.UP*.66+d).normalized())
    st.add_vertex(v)
 return st.commit()
func sector(i):
 if i==region:return
 region=i
 woods.clear()
 for c in get_children():
  if c is MultiMeshInstance3D or c is MeshInstance3D and c!=dome:c.queue_free()
 sock.queue_free()
 sock=Node3D.new()
 noise.seed=307+31*i
 rng.seed=307+4*i
 terrain()
 airport()
 forest()
 waterways()
func waterways():
 # position-independent ocean traffic, coastal marker and road
 for i in 6:
  var p=Vector3(-2130-245*(i%3),-12,390-750*i)
  part(p,Vector3(18,6,75),"1e313f")
  part(p+Vector3(0,6,21),Vector3(16,11,16),"e7e1cf")
  for j in 6:part(p+Vector3(0,5,-31+j*7),Vector3(15,6,6),'c25a29' if (j+i)%2 else '506878')
 for j in 2:
  var x=-850.
  var z=-690+j*1100
  while height(x,z)>-10 and x> -1900:x-=10
  var p=Vector3(x,height(x,z)-1,z)
  for k in 6:part(p+Vector3.UP*(k*5+2.5),Vector3(7.-k*.44,5.,7.-k*.44),'e7e3d1' if k%2==0 else 'ba4226',Vector3.ZERO,1)
  part(p+Vector3.UP*31,Vector3(6,3,6),'ffc354',Vector3.ZERO,1)
  part(p+Vector3.UP*34,Vector3(7,4,7),'39404b',Vector3.ZERO,2)
 for i in 128:
  var z=i*22-1620
  if height(81,z)<-10:continue
  var a=Vector3(81,height(81,z),z)
  var b=Vector3(81,height(81,z+22),z+22)
  part((a+b)*.5,Vector3(7,.29,a.distance_to(b)+.08),"635e55",Vector3(-atan2(b.y-a.y,22.),0,0))
 flush()
func traffic():
 for j in 4:
  var p=Node3D.new()
  add_child(p)
  traffic_nodes.append(p)
  part(Vector3.ZERO,Vector3(1.09,1.17,9.5),"e5d6b9",Vector3.ZERO,3)
  part(Vector3(0,.22,-.3),Vector3(12,.19,1.93),"cfb481",Vector3.ZERO,3)
  part(Vector3(0,.4,3.3),Vector3(4,.14,1.1),"c35134",Vector3.ZERO,3)
  part(Vector3(0,.79,3.41),Vector3(.15,1.66,1.2),"b03629",Vector3.ZERO,3)
  flush(p)
 for j in 6:
  var car=Node3D.new()
  add_child(car)
  cars.append(car)
  part(Vector3(0,.58,0),Vector3(1.97,1.04,4.6),"913920" if j%2 else "c9c0a6")
  part(Vector3(0,1.34,.2),Vector3(1.75,.68,2.65),"344256")
  for s in [-1,1]:
   for t in [-1,1]:part(Vector3(s*.95,.37,t*1.5),Vector3(.72,.25,.72),"252529",Vector3(0,0,1.571),1)
  flush(car)
