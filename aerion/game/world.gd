extends Node3D
var noise=FastNoiseLite.new()
var batches={}
var traffic_nodes=[]
var cars=[]
var region=0
var quality=2
var woods=[]
var ambient=ProceduralSkyMaterial.new()

func set_quality(value):
 quality=value
 for node in woods:
  node.visibility_range_end=forest_range()

func forest_range():
 return [620.,920.,1400.,1750.,2200.][quality] if OS.has_feature("mobile") else [620.,920.,1400.,1950.,3000.][quality]

var rng=RandomNumberGenerator.new()
var dome
var solar=DirectionalLight3D.new()
var env=Environment.new()
var sky_mat=ShaderMaterial.new()
var grain
# Match sky.gdshader's UV drift and the dome's camera offset.
const CLOUD_DRIFT=Vector2(.0008,.0003)
const CLOUD_SCALE=.00017
var ground_surfaces=[]
var sunlight={}
var sock=Node3D.new()

var daylight=1.0
var storm=0.0

var elapsed=0.0
var finishes={}
var night=0.
var beacon_energy=0.
var details=Node3D.new()
var radar
var rotors=[]
var ridge_mat=ShaderMaterial.new()
const LAMPS={"ffbb44":2.15,"ff4825":3.4,"ffc354":2.8,"f8e3ad":1.75,
 "fff1cc":2.35,"26383c":.98,"234554":.73,"a3b1b6":1.05,"2b4248":.61}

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
 if finishes.has(col):return finishes[col]
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(col)
 m.roughness=.92
 match col:
  "243b43","4a6468","253943","233841","57727b","294558","205064","234554","2b4248","2c434d","344256","26383c","a3b1b6","586977":
   m.albedo_color=Color(col).darkened(.26)
   m.metallic=.43
   m.metallic_specular=.78
   m.roughness=.16
  "657478","57666b","9ea093","c6c3ad","b15636","384951","343c41","344349","333e42","a34326","1b535b","595b52","b45132","506878","39404b","e7e1cf":
   m.metallic=.66
   m.roughness=.36
  "913920","c9c0a6","d0ad55","486358","bd4124","ddd5be","f3cb85","b23827":
   m.metallic=.41
   m.roughness=.235
  "87837a","54504c","635e55","ede2c8","d4c7a9":m.roughness=.81
  "544633","986b42","ae8752","6f5334":m.roughness=.88
  "ffffff","fefefe":
   m.vertex_color_use_as_albedo=true
   m.roughness=.97
   if col=="fefefe":m.cull_mode=BaseMaterial3D.CULL_DISABLED
 finishes[col]=m
 if LAMPS.has(col):
  m.emission_enabled=true
  m.emission=Color("ffbd75") if LAMPS[col]<1.1 else Color(col)
  light_level(col)
 return m

func light_level(col):
 var strength=LAMPS[col]
 var energy=lerpf(.024 if strength<1.1 else .21,strength,night)
 finishes[col].emission_energy_multiplier=energy
 if col=="ff4825":beacon_energy=energy

func part(p,size,c,rot=Vector3.ZERO,shape=0):
 # Batch foliage by silhouette and cell, not by individual tint.
 var tinted=shape in [2,4,5,6]
 var key=str(shape) if tinted else str(shape)+c
 if c=="544633" or shape in [2,4,5]:
  key+=str(Vector2i(floor(p.x/750.),floor(p.z/750.)))
 if not batches.has(key):
  var finish="fefefe" if shape==2 else ("ffffff" if tinted else c)
  batches[key]=[shape,finish,[],[]]
 batches[key][2].append(Transform3D(Basis.from_euler(rot).scaled_local(size),p))
 if tinted:batches[key][3].append(Color(c))
func beam(a,b,w,c):
 var d=b-a
 part((a+b)*.5,Vector3(w,w,d.length()),c,Basis.looking_at(d.normalized(),Vector3.UP if abs(d.normalized().y)<.99 else Vector3.RIGHT).get_euler())
var pine_meshes={}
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
    if not pine_meshes.has(item[1]):pine_meshes[item[1]]=pine()
    mesh=pine_meshes[item[1]]
   3:
    mesh=SphereMesh.new()
    mesh.height=1.
    mesh.radial_segments=10
    mesh.rings=5
   4,5:
    if not pine_meshes.has(item[0]):pine_meshes[item[0]]=nature_mesh(item[0]==5)
    mesh=pine_meshes[item[0]]
   6:
    var ends=SurfaceTool.new()
    ends.begin(Mesh.PRIMITIVE_TRIANGLES)
    for side in [-.5,.5]:
     ends.add_vertex(Vector3(-side,0,side))
     ends.add_vertex(Vector3(0,1,side))
     ends.add_vertex(Vector3(side,0,side))
    ends.generate_normals()
    mesh=ends.commit()
  var surface=material(item[1])
  if mesh is ArrayMesh:
   if not mesh.surface_get_material(0):mesh.surface_set_material(0,surface)
  else:mesh.material=surface
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=not item[3].is_empty()
  mm.mesh=mesh
  mm.instance_count=item[2].size()
  for i in mm.instance_count:
   mm.set_instance_transform(i,item[2][i])
   if mm.use_colors:mm.set_instance_color(i,item[3][i])
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  if (LAMPS.has(item[1]) and LAMPS[item[1]]>1.1) or item[1]=="777238":node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if item[0] in [2,4,5] or item[1]=="544633":
   woods.append(node)
   node.visibility_range_end=forest_range()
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
 # Slice after normal generation to keep shared edges identical.
 var data=st.commit_to_arrays()
 # SurfaceTool reindexes vertices in first-use order. Recover the grid
 # from the original triangle corners before slicing into tiles.
 var order:PackedInt32Array=data[Mesh.ARRAY_INDEX]
 for attr in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
  var src:PackedVector3Array=data[attr]
  var grid=PackedVector3Array()
  grid.resize(l*l)
  for row in l:
   var offset=maxi(row-1,0)*(l-1)*6
   grid[row*l]=src[order[offset+(0 if row==0 else 5)]]
   for col in range(1,l):
    grid[row*l+col]=src[order[offset+(1 if row==0 else 2)]]
    offset+=6
  data[attr]=grid
 ground_surfaces.clear()
 var land=ground_material(false)
 var indices=PackedInt32Array()
 const SIDE=70
 for row in SIDE:
  for col in SIDE:
   var k=row*(SIDE+1)+col
   indices.append_array(PackedInt32Array([k,k+1,k+SIDE+2,k,k+SIDE+2,k+SIDE+1]))
 for z0 in range(0,l-1,SIDE):
  for x0 in range(0,l-1,SIDE):
   var tile=ArrayMesh.new()
   var arrays=[]
   arrays.resize(Mesh.ARRAY_MAX)
   for attr in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
    var values=PackedVector3Array()
    for row in SIDE+1:
     var start=(z0+row)*l+x0
     values.append_array(data[attr].slice(start,start+SIDE+1))
    arrays[attr]=values
   arrays[Mesh.ARRAY_INDEX]=indices
   tile.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   ground_instance(tile,land)
 var ocean=PlaneMesh.new()
 ocean.size=Vector2.ONE*16000
 # One segment per four terrain intervals, plus a skirt at each edge.
 ocean.subdivide_width=71
 ocean.subdivide_depth=71
 var water=ground_material(true)
 water.set_shader_parameter("coast_height",coast_texture(data[Mesh.ARRAY_VERTEX],l))
 ground_instance(ocean,water).position.y=-12

func coast_texture(vertices:PackedVector3Array,side:int):
 # Filterable RG8 metres in two bytes. Reuse the rendered grid, no height resampling.
 var bytes=PackedByteArray()
 bytes.resize(vertices.size()*2)
 for i in vertices.size():
  var value=clampi(roundi((vertices[i].y+256.)*32.),0,65535)
  bytes[2*i]=value>>8
  bytes[2*i+1]=value&255
 var img=Image.create_from_data(side,side,false,Image.FORMAT_RG8,bytes)
 return ImageTexture.create_from_image(img)

func ground_material(sea):
 var mat=ShaderMaterial.new()
 mat.shader=preload('res://land.gdshader')
 mat.set_shader_parameter('grain',grain)
 mat.set_shader_parameter('sea',sea)
 mat.set_shader_parameter('zone',region)
 mat.set_shader_parameter('cloud_drift',CLOUD_DRIFT)
 mat.set_shader_parameter('cloud_scale',CLOUD_SCALE)
 ground_surfaces.append(mat)
 sync_surface(mat)
 return mat

func sync_surface(mat):
 for key in sunlight:
  mat.set_shader_parameter(key,sunlight[key])

func ground_instance(mesh,mat):
 var inst=MeshInstance3D.new()
 inst.mesh=mesh
 inst.material_override=mat
 inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(inst)
 return inst
var obstacles=[]
var scenery={}
func obstacle(p,half,msg):
 obstacles.append([p,half,msg])
func add_scenery(p,half):
 var key=Vector2i(floor(p.x/40.),floor(p.z/40.))
 if not scenery.has(key):scenery[key]=[]
 scenery[key].append([p,half])
func collision(p):
 for a in obstacles:
  var d=(p-a[0]).abs()
  if d.x<a[1].x and d.y<a[1].y and d.z<a[1].z:return a[2]
 var k=Vector2i(floor(p.x/40.),floor(p.z/40.))
 for dx in [-1,0,1]:
  for dz in [-1,0,1]:
   var key=k+Vector2i(dx,dz)
   if not scenery.has(key):continue
   for o in scenery[key]:
    var delta=(p-o[0]).abs()
    if delta.x<o[1].x and delta.y<o[1].y and delta.z<o[1].z:return "Engele çarptın"
 return ""
func arch(p,u,z):
 return p+Vector3(u*12.,5.2+4.9*sqrt(maxf(0.,1.-u*u)),z)
func hangar(x,z):
 var p=Vector3(x,0,z)
 var trim="a34326" if x>0 else "1b535b"
 obstacle(p+Vector3.UP*4.4,Vector3(13.2,5.65,11.5),"Hangara çarptın")
 part(p,Vector3(28,.22,31),"87837a")
 part(p+Vector3(0,2.6,-10),Vector3(24,5.21,.28),"44483e")
 for j in 34:
  var u=sin(PI*(j/34.-.5))
  var v=sin(PI*((j+1)/34.-.5))
  var a=arch(p,u,0)
  var b=arch(p,v,0)
  var angle=atan2(b.y-a.y,b.x-a.x)
  part((a+b)*.5,Vector3(a.distance_to(b)+.067,.14,21.3),"657478" if j%4 else "57666b",Vector3(0,0,angle))
  for sign_ in [-1,1]:
   var h=(a.y+b.y)*.5-5.2
   part(p+Vector3((u+v)*6.,5.2+h*.5,sign_*10.),Vector3((v-u)*12+.074,h+.02,.14),"bdb199")
   part((a+b)*.5+Vector3(0,0,sign_*10.6),Vector3(a.distance_to(b)+.1,.36,.28),trim,Vector3(0,0,angle))
  part(a,Vector3(.052,.19,21.4),"9ea093",Vector3(0,0,angle))
  for k in 5:
   var mid=(a+b)*.5+Vector3(0,-.21,10.-k*5)
   part(mid,Vector3(a.distance_to(b)+.05,.31,.16),"333e42",Vector3(0,0,angle))
 for side in [-1,1]:
  var east=p+Vector3(side*12,0,0)
  part(east+Vector3.UP*2.56,Vector3(.21,5.2,20.3),"ada78e")
  part(east+Vector3.UP*.61,Vector3(.38,1.22,20.6),trim)
  for j in 12:
   var q=east+Vector3(side*.145,3.54,-9.25+j*1.68)
   part(q,Vector3(.14,1.64,1.5),"243b43")
   part(q+Vector3(side*.071,.26,0),Vector3(.03,.82,1.35),"4a6468")
   part(q+Vector3(side*.11,0,0),Vector3(.034,1.63,.06),"d6ceb6")
   part(q+Vector3(side*.117,0,0),Vector3(.051,.058,1.47),"d6ceb6")
   var leg=east+Vector3(side*.14,2.64,-10.+j*1.81)
   part(leg,Vector3(.28,5.28,.16),"595b52")
  for j in 21:
   var pos=p+Vector3(side*(6.05+j*.3),2.64,10.29)
   part(pos,Vector3(.302,5.26,.16),trim)
   part(pos+Vector3(.13,0,.1),Vector3(.031,5.25,.06),"393b38")
  for j in 3:
   var q=p+Vector3(side*(7.27+1.74*j),3.92,10.46)
   part(q,Vector3(1.56,.91,.11),"253943")
   part(q+Vector3.FORWARD*-.09,Vector3(.065,.91,.07),"e3d6c3")
  for j in 5:
   var q=p+Vector3(0,5.26,j*5-10)
   beam(q,q+Vector3(side*12,0,0),.22,"313b39")
   for k in 5:
    beam(q+Vector3(side*2.2*k,0,0),arch(p,side*(k+1)*.177,j*5-10),.087,"404c48")
  for j in 9:
   part(p+Vector3((j-4)*1.56,6.49,side*10.14),Vector3(1.39,1.42,.15),"233841")
   part(p+Vector3((j-4)*1.56,6.85,side*10.23),Vector3(1.25,.5,.05),"57727b")
  part(p+Vector3(0,7.55,side*10.32),Vector3(14.7,.19,.39),trim)
  part(p+Vector3(0,5.39,side*10.39),Vector3(24.25,.29,.57),"3d4140")
  for j in 3:
   var k=p+Vector3(side*(7.05+1.85*j),.82,4)
   part(k,Vector3.ONE*1.6,"986b42")
   beam(k+Vector3(-.74,-.74,.81),k+Vector3(.74,.74,.81),.094,"d9ab79")
 for j in 6:
  var v=p+Vector3(-8+3.25*j,8.73,10.23)
  if abs(v.x-x)<5.2:part(v,Vector3(2.91,.18,.23),trim)
 # scale cues and a two-tone trainer inside the open bay
 part(p+Vector3(0,1.65,1),Vector3(1.18,1.3,9.22),"bd4124",Vector3.ZERO,3)
 part(p+Vector3(0,2.28,.74),Vector3(1.,1.19,2.3),"294558",Vector3.ZERO,3)
 part(p+Vector3(0,1.63,1.71),Vector3(13,.23,1.94),"f3cb85",Vector3.ZERO,3)
 part(p+Vector3(0,2.2,-2.8),Vector3(.19,2.31,1.41),"b23827",Vector3.ZERO,3)
 for side in [-1,1]:
  beam(p+Vector3(0,1.38,2),p+Vector3(side,.37,2),.11,"3e4548")
  part(p+Vector3(side,.49,2),Vector3(.8,.29,.8),"191e24",Vector3(0,0,PI*.5),1)
func tower(p):
 obstacle(p+Vector3.UP*10,Vector3(4.9,10.5,4.9),"Kuleye çarptın")
 for k in 10:part(p+Vector3.UP*(k*1.44+.72),Vector3(6.5-k*.26,1.45,6.5-k*.26),"b45132" if k in [3,4,8] else "ede2c8",Vector3.ZERO,1)
 for j in 16:
  var a=TAU*j/16.
  var d=Vector3(sin(a),0,cos(a))
  var edge=p+d*4.41+Vector3.UP*14.5
  var e=p+d.rotated(Vector3.UP,TAU/16)*4.41+Vector3.UP*14.5
  part(edge,Vector3(.063,1.26,.063),"343c41")
  for h in [.12,.5]:beam(edge+Vector3.UP*h,e+Vector3.UP*h,.05,"343c41")
  part(p+Vector3.UP*16+d*3.35,Vector3(1.38,3.12,.16),"205064",Vector3(-.18,a,0))
  beam(p+d*3.05+Vector3.UP*14.4,p+d*3.69+Vector3.UP*17.55,.15,"eee2ce")
 for h in [14.,17.61]:part(p+Vector3.UP*h,Vector3(9.3,.53,9.3),"384951",Vector3.ZERO,1)
 for j in 4:part(p+Vector3.UP*(19+j*2.),Vector3(.24,2.1,.24),"df5021" if j%2 else "f1e4c6",Vector3.ZERO,1)
 part(p+Vector3.UP*26,Vector3(.53,.54,.53),"ff4825",Vector3.ZERO,3)
 var mount=p+Vector3(2.45,19.6,0)
 part(mount-Vector3.UP,Vector3(.29,2.1,.29),"343c41",Vector3.ZERO,1)
 radar=Node3D.new()
 details.add_child(radar)
 radar.position=mount
 var dish=SurfaceTool.new()
 dish.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in 18:
  var a=TAU*j/18.
  var b=TAU*(j+1)/18.
  for v in [Vector3.ZERO,Vector3(1.55*cos(a),.83*sin(a),.48),Vector3(1.55*cos(b),.83*sin(b),.48)]:
   dish.add_vertex(v)
 dish.generate_normals()
 var bowl=MeshInstance3D.new()
 bowl.mesh=dish.commit()
 bowl.material_override=material("e7e1cf").duplicate()
 bowl.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
 bowl.rotation.x=-.34
 radar.add_child(bowl)

func office(j):
 var p=Vector3(-38,0,82+j*19)
 var w=[12.,17.,14.,16.][j]
 var h=[3.3,5.8,4.2,3.55][j]
 var d=[8.,10.,11.,8.5][j]
 var rise=[1.8,0.,1.25,.72][j]
 add_scenery(p+Vector3.UP*(h+rise)*.5,Vector3(w*.5,(h+rise)*.5,d*.5))
 var wall=["d4c7a9","ede2c8","ada78e","bdb199"][j]
 part(p+Vector3.UP*h*.5,Vector3(w,h,d),wall)
 var roof=["8b442d","57666b","657478","1b535b"][j]
 if rise==0.:
  part(p+Vector3.UP*h,Vector3(w+1.3,.38,d+1.2),roof)
  part(p+Vector3(2,h+.66,1),Vector3(3.1,1.,2.),"9ea093")
 elif j==2:
  part(p+Vector3.UP*(h+rise*.5),Vector3(w+1.4,.29,d+1.4),roof,Vector3(atan2(rise,d),0,0))
  part(p+Vector3(0,h+rise*.46,-d*.5),Vector3(w,rise,.18),"ada78e")
 else:
  part(p+Vector3.UP*h,Vector3(d,rise,w),wall,Vector3(0,PI*.5,0),6)
  for s in [-1,1]:
   part(p+Vector3(0,h+rise*.5,s*d*.25),Vector3(w+1.1,.3,Vector2(d*.5,rise).length()+.76),roof,Vector3(s*atan2(rise,d*.5),0,0))
 for s in [-1,1]:
  for level in (2 if j==1 else 1):
   var y=1.94+level*2.55
   for k in 4+j:
    part(p+Vector3(w*((k+.5)/(4.+j)-.5),y,s*(d*.5+.03)),Vector3(w/(4.+j)*.68,1.32,.11),"234554")
   for k in [-1,1]:
    part(p+Vector3(s*(w*.5+.03),y,k*d*.31),Vector3(.11,1.31,d*.23),"2b4248")
 part(p+Vector3(w*.5,1.23,0),Vector3(.18,2.46,1.55),"344349")
 part(p+Vector3(w*.5+.65,2.64,0),Vector3(1.76,.16,3.25),roof)

func services():
 for z in [-126,144,310]:
  hangar(-47 if z!=144 else 47,z)
 tower(Vector3(38,0,39))
 for s in [-1,1]:
  for j in 18:
   var z=j*68-582
   var p=Vector3(s*17,0,z)
   part(p+Vector3.UP*.22,Vector3(.19,.44,.19),"344349",Vector3.ZERO,1)
   part(p+Vector3.UP*.49,Vector3(.32,.21,.32),"ffbb44",Vector3.ZERO,3)
  for j in 8:
   var p=Vector3(s*52,0,76+j*3.5)
   add_scenery(p+Vector3.UP*1.83,Vector3(4,1.92,1.62))
   part(p+Vector3.UP*.6,Vector3(7.7,.36,1.38),"54504c")
   part(p+Vector3.UP*2.15,Vector3(3.08,7.26,3.08),"c6c3ad",Vector3(0,0,PI*.5),1)
   for k in [-1,1]:part(p+Vector3(2*k,2.15,0),Vector3(3.16,.25,3.16),"b15636",Vector3(0,0,PI*.5),1)
  for j in 12:
   var p=Vector3(s*54,0,-258+j*6.4)
   part(p+Vector3.UP*.51,Vector3(1.29,1.05,6.21),"e0d5b8")
   for k in 5:part(p+Vector3(0,1.6+k*.75,0),Vector3(.92,.748,6.36),"9e4935" if (k+j)%2 else "f3dbae",Vector3.ZERO)
 for j in 4:office(j)
 for s in [-1,1]:
  for j in 6:
   var p=Vector3(s*26,0,-45-j*6.66)
   part(p+Vector3.UP*.75,Vector3(2.05,1.24,4.29),"d0ad55" if j%2 else "486358")
   part(p+Vector3(0,1.67,.29),Vector3(1.94,.84,2.2),"2c434d")
   part(p+Vector3(0,2.13,.29),Vector3(2.12,.13,2.38),"ddd5be")
   for a in [-1,1]:
    part(p+Vector3(.58*a,.87,-2.15),Vector3(.39,.24,.1),"f8e3ad")
    part(p+Vector3(a,1.71,.59),Vector3(.06,.75,.085),"eee1c0")
    for b in [-1,1]:part(p+Vector3(a*1.01,.44,b*1.24),Vector3(.75,.28,.75),"1a2023",Vector3(0,0,1.571),1)
func village(x,z):
 var kind=rng.randi_range(0,3)
 var w=[9.,12.,8.,14.][kind]
 var d=[13.,9.,10.,11.][kind]
 var h=[4.7,6.8,8.6,5.6][kind]
 var yaw=rng.randf_range(-.67,.67)+.35*sin(z*.032)
 var basis_y=Basis(Vector3.UP,yaw)
 var high=height(x,z)
 var low=high
 for side in [-1,1]:
  for end in [-1,1]:
   var v=basis_y*Vector3(side*w*.5,0,end*d*.5)
   var y=height(x+v.x,z+v.z)
   low=minf(low,y)
   high=maxf(high,y)
 if low< -10. or high-low>3.1:return
 var center=Vector3(x,high,z)
 var half=Vector3(absf(cos(yaw))*w+absf(sin(yaw))*d,h+high-low+2.,absf(sin(yaw))*w+absf(cos(yaw))*d)*.5
 add_scenery(Vector3(x,low+half.y,z),half)
 var rise=high-low+1.
 var wall=["dcc69f","ede2c8","bdb199","ada78e"][rng.randi_range(0,3)]
 var roof=["92432b","57666b","8b442d","44483e"][rng.randi_range(0,3)]
 part(center+Vector3.UP*(h-rise)*.5,Vector3(w,h+rise,d),wall,Vector3(0,yaw,0))
 part(center+Vector3.UP*h,Vector3(w,2.,d),wall,Vector3(0,yaw,0),6)
 for side in [-1,1]:
  var pitch=atan2(2.,w*.5)
  part(center+basis_y*Vector3(side*w*.25,h+1.,0),Vector3(Vector2(w*.5,2.).length()+.72,.35,d+.86),roof,Vector3(0,yaw,-side*pitch))
  for k in [-1,0,1]:
   part(center+basis_y*Vector3(side*(w*.5+.04),h-2.,k*d*.31),Vector3(.16,1.48,1.64),"26383c",Vector3(0,yaw,0))
  part(center+basis_y*Vector3(0,h*.49,side*(d*.5+.04)),Vector3(w*.46,1.48,.16),"26383c",Vector3(0,yaw,0))

func city_block(x,z):
 var h=rng.randf_range(25,185)
 var base=Vector3(x,height(x,z)-2,z)
 var w=rng.randf_range(20,28)
 var d=rng.randf_range(18,28)
 add_scenery(base+Vector3.UP*h*.5,Vector3(w,h,d)*.5)
 part(base+Vector3.UP*h*.5,Vector3(w,h,d),"586977")
 for k in range(1,int(h*.2)):
  var lit=rng.randf()<.64
  part(base+Vector3.UP*k*5.,Vector3(w+.28,1.28,d+.28),"a3b1b6" if lit else "233841")
 part(base+Vector3.UP*h,Vector3(w*.54,2.6,d*.52),"384951")

func airport():
 obstacles.clear()
 scenery.clear()
 add_child(details)
 services()
 for x in [-43,43]:hangar(x,-28)
 for j in range(-6,7):
  for s in [-1,1]:
   part(Vector3(s*14,.03,j*100),Vector3(.28,.06,50),'eee9cf')
   part(Vector3(s*15,.26,j*100),Vector3(.25,.52,.25),'cb4023')
  part(Vector3(0,.042,j*100),Vector3(.4,.07,16),'f8edcc')
 for s in [-1,1]:
  for j in 5:
   for end in [-1,1]:part(Vector3(s*(2+j*2),.035,end*635),Vector3(1,.07,22),'f4eed9')
  for j in 10:
   var reach=4 if j==4 else 1
   for k in range(-reach,reach+1):
    part(Vector3(k*2.4,.135,s*(668+j*23)),Vector3(.62,.23,.52),"fff1cc")
  for z in [-293,-170,-93,16,173,256]:
   var base=Vector3(s*59,0,z)
   add_scenery(base+Vector3.UP*4.5,Vector3(.18,4.5,.18))
   part(base+Vector3.UP*4.5,Vector3(.18,9.,.18),"344349",Vector3.ZERO,1)
   part(base+Vector3(-s*.79,9.,0),Vector3(1.83,.23,.82),"343c41")
   part(base+Vector3(-s*1.16,8.84,0),Vector3(.92,.13,.71),"fff1cc")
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
# Faceted boulders and rounded crowns share the same cell/visibility rules as pine.
func nature_mesh(rock):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count=6 if rock else 8
 var bottom=[]
 var top=[]
 for j in count:
  var a=TAU*j/count
  var axis=Vector3(sin(a),0,cos(a))
  bottom.append(axis*(.48+.066*sin(j*12.7+1.))+Vector3.DOWN*.23)
  top.append(axis*(.31+.08*cos(j*4.)) + Vector3(.08 if rock else 0.,.25+.09*sin(j*3.6),0))
 for j in count:
  var k=(j+1)%count
  var peak=Vector3(.09,.41,.08) if rock else Vector3(0,.54,0)
  for v in [bottom[j],top[j],bottom[k],bottom[k],top[j],top[k],top[j],peak,top[k],bottom[j],bottom[k],Vector3.DOWN*.46]:
   st.add_vertex(v)
 st.generate_normals()
 return st.commit()

func grove_member(x,z):
 if absf(x)<68 or absf(x-81)<7:return
 if x>278 and x<789 and z> -1337 and z< -844:return
 var y=height(x,z)
 if y< -11.6:return
 var slope=maxf(absf(height(x+5,z)-y),absf(height(x,z+5)-y))
 var p=Vector3(x,y,z)
 var spin=rng.randf_range(0,TAU)
 var arid=region in [5,7]
 if arid or y< -6. or slope>1.8 or y>395. or rng.randf()<(.32 if region==3 else .056):
  var tint=["706c5f","828892","827c6e","958369","736e66","b87c46","616659","bdd6e4"][region]
  var size=rng.randf_range(1.6,6.8)*(1.54 if arid else 1.)
  var scale_v=Vector3(size,size*rng.randf_range(.48,1.1),size*.81)
  part(p,scale_v,tint,Vector3(.13*sin(spin),spin,.12*cos(spin)),5)
  add_scenery(p,scale_v*.43)
  return
 var bush=region==3 or rng.randf()<.12
 var h=rng.randf_range(1.3,3.4) if bush else rng.randf_range(7.,18.)
 var broad=bush or rng.randf()<[.39,.11,.57,1.,.4,0.,.69,0.][region]
 var shade=rng.randi_range(0,3)
 if not bush:
  part(p+Vector3.UP*(.33*h-.43),Vector3(.46,h*.73+.9,.46),"544633",Vector3.ZERO,1)
 if broad:
  var width=h*(1.5 if bush else .61)
  var tint=["426334","617537","677d47","375538"][shade] if region!=3 else "8f8441"
  part(p+Vector3.UP*h*(.38 if bush else .69),Vector3(width,h*(.87 if bush else .71),width*.92),tint,Vector3(0,spin,0),4)
  add_scenery(p+Vector3.UP*h*.46,Vector3(width*.36,h*.47,width*.36))
 else:
  part(p+Vector3.UP*h*.54,Vector3.ONE*h,["243e32","385137","263d34","4a5a37"][shade],Vector3(0,spin,0),2)
  add_scenery(p+Vector3.UP*h*.51,Vector3(1.65,h*.52,1.65))

func forest():
 var groups=[177,123,132,64,97,56,127,61][region]
 for j in groups:
  var near_field=j<groups*.21
  var x=rng.randf_range(89,245)*(-1 if j%2 else 1) if near_field else rng.randf_range(-1560,2140)
  var z=rng.randf_range(-660,520) if near_field else rng.randf_range(-2650,2250)
  var radius=44. if near_field else rng.randf_range(38.,151.)
  for k in (7 if region in [3,5,7] else 11):
   var a=rng.randf_range(0.,TAU)
   var dist=radius*rng.randf()
   grove_member(x+cos(a)*dist,z+sin(a)*dist)
 # Focus smaller outcrops on the actual shoreline.
 for j in 24:
  var z=rng.randf_range(-2130,2050)
  var x=-120.
  while x> -1900. and height(x,z)>-8.:x-=32.
  if height(x,z)<-11.9:x+=16.
  if height(x,z)>-5.:continue
  for k in 5:grove_member(x+rng.randf_range(-13,13),z+rng.randf_range(-18,18))
 for j in 128:
  var x=310+40*(j%12)
  var z=-1300+42*floor(j/12.)
  if height(x,z)<-9.:continue
  if region==4:city_block(x,z)
  else:village(x+rng.randf_range(-8,8),z+rng.randf_range(-9,9))
 for i in 1580:
  var x=rng.randf_range(15.6,29.)*(1 if i%2 else -1)
  var z=rng.randf_range(-72,53) if i<1130 else rng.randf_range(-460,460)
  part(Vector3(x,.11,z),Vector3(.034,rng.randf_range(.16,.39),.034),"777238",Vector3(.3,i,.46))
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
 env.ambient_light_color=Color('abc5e7')
 env.fog_enabled=true
 env.fog_sky_affect=0.
 we.environment=env
 add_child(we)
 add_child(solar)
 solar.shadow_enabled=true
 solar.directional_shadow_max_distance=93
 solar.shadow_bias=.038
 solar.shadow_normal_bias=.83
 solar.directional_shadow_blend_splits=true
 solar.directional_shadow_split_1=.065
 solar.directional_shadow_split_2=.2
 solar.directional_shadow_split_3=.48
 var sky=Sky.new()
 ambient.ground_bottom_color=Color('665439')
 sky.sky_material=ambient
 env.sky=sky
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 dome=MeshInstance3D.new()
 dome.mesh=SphereMesh.new()
 dome.mesh.radius=12200
 dome.mesh.height=24400
 dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sky_mat.shader=preload('res://sky.gdshader')
 sky_mat.set_shader_parameter('grain',grain)
 dome.material_override=sky_mat
 add_child(dome)
 # The far ridge uses the same fog colour, with controlled extinction at 8–11 km.
 ridge_mat.shader=Shader.new()
 ridge_mat.shader.code="""
shader_type spatial;
render_mode cull_disabled,fog_disabled;
uniform vec3 haze;
uniform vec3 rock;
uniform float storm;
varying float elevation;
void vertex(){elevation=VERTEX.y;}
void fragment(){
 float distance_fade=smoothstep(5800.,12200.,length(VERTEX));
 float visibility=mix(.46,.065,distance_fade)*(1.-.86*storm);
 vec3 base=mix(rock,vec3(.81,.86,.91),smoothstep(1190.,1860.,elevation));
 ALBEDO=base*visibility;
 ROUGHNESS=1.;
 EMISSION=haze*(1.-visibility);
}
"""
 weather(1,0)
 terrain()
 airport()
 forest()
 waterways()
 traffic()
func weather(day,rain):
 daylight=day
 storm=rain
 night=clampf(1.-smoothstep(.07,.63,day)+rain*.86,0.,1.)
 for col in LAMPS:
  if finishes.has(col):light_level(col)
 var s=Vector3(.56,.14+day*.59,-.69).normalized()
 solar.look_at(-s)
 solar.light_energy=(.64+day*.115)*(1.-rain*.65)
 solar.light_color=Color('ffa561').lerp(Color('ffebce'),day)
 env.tonemap_exposure=.89-.085*day+.04*rain
 env.ambient_light_sky_contribution=.56+.14*day
 env.ambient_light_energy=.245+.085*day+.035*rain
 env.fog_density=.00038+rain*.00139
 env.fog_sun_scatter=(.12+.15*(1.-day))*(1.-.8*rain)
 # ProceduralSkyMaterial reads the same DirectionalLight3D as the dome.
 var horizon=Color(.96,.68,.46).lerp(Color(.84,.89,.91),day)
 var zenith=Color(.082,.16,.30).lerp(Color(.052,.246,.46),day)
 var overcast=Color(.28,.35,.43)
 sky_mat.set_shader_parameter("horizon",Vector3(horizon.r,horizon.g,horizon.b))
 sky_mat.set_shader_parameter("zenith",Vector3(zenith.r,zenith.g,zenith.b))
 sky_mat.set_shader_parameter("overcast",Vector3(overcast.r,overcast.g,overcast.b))
 ambient.sky_top_color=zenith.lerp(overcast,rain*.52)
 ambient.sky_horizon_color=horizon.lerp(overcast,rain*.52)
 ambient.ground_horizon_color=ambient.sky_horizon_color
 env.fog_light_color=ambient.sky_horizon_color.lerp(Color('85acce'),.21+.32*s.y).lerp(Color('627687'),rain*.52)
 ridge_mat.set_shader_parameter("haze",rgb(env.fog_light_color))
 ridge_mat.set_shader_parameter("storm",rain)
 sunlight={
  "sun":s, "sun_color":rgb(solar.light_color),
  "horizon":rgb(ambient.sky_horizon_color), "zenith":rgb(ambient.sky_top_color),
  "storm":rain, "cloud_shift":Vector2(s.x,s.z)*(.095/(.075+s.y))
 }
 for mat in ground_surfaces:sync_surface(mat)
 sky_mat.set_shader_parameter('sun',s)
 sky_mat.set_shader_parameter('daylight',day)
 sky_mat.set_shader_parameter('storm',rain)

func rgb(c:Color):
 return Vector3(c.r,c.g,c.b)
func tick(dt,cam,wind):
 elapsed+=dt
 radar.rotation.y=fmod(elapsed*.54,TAU)
 var speed=clampf(wind.length()*.17,.32,1.52)
 for rotor in rotors:rotor.rotate_z(dt*speed)
 if finishes.has("ff4825"):
  finishes["ff4825"].emission_energy_multiplier=beacon_energy*(1. if fmod(elapsed,1.4)<.19 else .105)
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
 sky_mat.set_shader_parameter('offset',Vector2(cam.x,cam.z)*CLOUD_SCALE)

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
 # Retain every third branch at distance via Godot mesh LOD.
 var arrays=st.commit_to_arrays()
 var full=PackedInt32Array()
 var far_indices=PackedInt32Array()
 for i in arrays[Mesh.ARRAY_VERTEX].size():
  full.append(i)
  if (i/18)%3==0:far_indices.append(i)
 arrays[Mesh.ARRAY_INDEX]=full
 var tree=ArrayMesh.new()
 tree.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{0.023:far_indices})
 return tree
func sector(i):
 if i==region:return
 region=i
 woods.clear()
 rotors.clear()
 details.queue_free()
 details=Node3D.new()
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

func skyline():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var relief=[1120.,2020.,785.,655.,960.,840.,1110.,1530.][region]
 var tint=["566d72","8394ab","587e88","98795e","566278","be8056","426c69","b3c9e1"][region]
 ridge_mat.set_shader_parameter("rock",rgb(Color(tint)))
 var first=[]
 var previous=[]
 for j in 193:
  var angle=TAU*j/192.
  var dir=Vector3(cos(angle),0,sin(angle))
  var edge=dir*(7560./maxf(absf(dir.x),absf(dir.z)))
  var h=height(edge.x,edge.z)
  var crest=relief*(.52+.28*sin(angle*7.+region)+.34*absf(noise.get_noise_2d(dir.x*8320.,dir.z*8320.))+.23*sin(j*17.1))
  var rim=dir*11500.
  var row=[edge-Vector3.UP*530.,edge+dir*94.+Vector3.UP*maxf(-16.,h-21.),edge.lerp(rim,.48)+Vector3.UP*(.24*crest),rim+Vector3.UP*crest]
  if j==0:first=row
  if j==192:row=first
  if j>0:
   for k in 3:
    for v in [previous[k],previous[k+1],row[k],row[k],previous[k+1],row[k+1]]:
     st.add_vertex(v)
  previous=row
 st.generate_normals()
 var ridge=MeshInstance3D.new()
 ridge.mesh=st.commit()
 ridge.material_override=ridge_mat
 ridge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 details.add_child(ridge)

func wind_farm():
 for j in 3:
  var foot=Vector3(0,-INF,0)
  for a in 7:
   for b in 7:
    var x=960+a*83+j*207
    var z=-1710+j*1080+b*97
    var y=height(x,z)
    if y>foot.y:foot=Vector3(x,y,z)
  if foot.y<4:continue
  var hub=foot+Vector3.UP*24.
  part(foot+Vector3.UP*11.,Vector3(1.44,26.,1.44),"e7e1cf",Vector3.ZERO,1)
  part(hub,Vector3(1.7,1.62,4.),"e7e1cf")
  add_scenery(foot+Vector3.UP*12.,Vector3(.88,12.,.88))
  var rotor=Node3D.new()
  details.add_child(rotor)
  rotor.position=hub+Vector3.BACK*2.24
  rotor.rotation.z=j*1.4
  rotors.append(rotor)
 flush()
 for rotor in rotors:
  for j in 3:
   var angle=TAU*j/3.
   var d=Vector3(-sin(angle),cos(angle),0)
   part(d*5.9,Vector3(1.14,11.8,.34),"e7e1cf",Vector3(0,0,angle))
   part(d*12.45,Vector3(.94,1.34,.3),"b45132",Vector3(0,0,angle))
  part(Vector3.ZERO,Vector3(2.38,2.38,1.82),"e7e1cf",Vector3.ZERO,3)
  flush(rotor)

func waterways():
 # position-independent ocean traffic, coastal marker and road
 for i in 6:
  var p=Vector3(-2130-245*(i%3),-12,390-750*i)
  part(p,Vector3(18,6,75),"1e313f")
  part(p+Vector3(0,6,21),Vector3(16,11,16),"e7e1cf")
  for j in 6:part(p+Vector3(0,5,-31+j*7),Vector3(15,6,6),'c25a29' if (j+i)%2 else '506878')
 for j in 2:
  var x=-160.
  var z=-690+j*1100
  while height(x,z)>-10 and x> -2080:x-=10
  if height(x,z)>-10:continue
  while height(x,z)<-10 and x<0:x+=2.
  var p=Vector3(x,height(x,z)-1,z)
  for k in 6:part(p+Vector3.UP*(k*5+2.5),Vector3(7.-k*.44,5.,7.-k*.44),'e7e3d1' if k%2==0 else 'ba4226',Vector3.ZERO,1)
  part(p+Vector3.UP*31,Vector3(6,3,6),'ffc354',Vector3.ZERO,1)
  part(p+Vector3.UP*33,Vector3(7,.64,7),'39404b',Vector3.ZERO,1)
  add_scenery(p+Vector3.UP*16,Vector3(3.5,17,3.5))
  var pier=Vector3(x-20.,-9.5,z+6.)
  part(pier,Vector3(44.,.58,5.4),"986b42")
  part(pier-Vector3.RIGHT*20.,Vector3(6.,.62,18.),"986b42")
  for k in 8:
   for side in [-1,1]:
    var pile=pier+Vector3(21-k*6,-2.55,side*2.34)
    part(pile,Vector3(.53,6.8,.53),"6f5334",Vector3.ZERO,1)
  add_scenery(pier,Vector3(22.,.58,2.7))
 for i in 128:
  var z=i*22-1620
  if height(81,z)<-10:continue
  var a=Vector3(81,height(81,z),z)
  var b=Vector3(81,height(81,z+22),z+22)
  part((a+b)*.5,Vector3(7,.29,a.distance_to(b)+.08),"635e55",Vector3(-atan2(b.y-a.y,22.),0,0))
 flush()
 skyline()
 wind_farm()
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
   part(Vector3(s*.61,.79,2.32),Vector3(.44,.24,.09),"f8e3ad")
   for t in [-1,1]:part(Vector3(s*.95,.37,t*1.5),Vector3(.72,.25,.72),"252529",Vector3(0,0,1.571),1)
  flush(car)
