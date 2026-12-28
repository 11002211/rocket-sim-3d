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
var facade=ShaderMaterial.new()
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
 var tinted=shape in [2,4,5,6,7]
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
   0,7: mesh=BoxMesh.new()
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
  var surface=facade if item[0]==7 else material(item[1])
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

# Layer IDs are shared with land.gdshader. Keep all three arrays across sector changes.
const GROUND_SETS=["grass_ground","rocky_terrain","dense_sand","snow_02","asphalt_02","brushed_concrete_2"]
var ground_maps={}

func ground_array(channel:String,side:int) -> Texture2DArray:
 var images:Array[Image]=[]
 for layer in GROUND_SETS:
  var path="res://textures/%s_%s_1k.jpg" % [layer,channel]
  if not ResourceLoader.exists(path):
   push_warning("Missing terrain texture %s, using procedural terrain." % path)
   return null
  var texture=load(path) as Texture2D
  var image=texture.get_image() if texture else null
  if not image or image.is_empty():
   push_error("Cannot read terrain texture "+path)
   return null
  if image.is_compressed() and image.decompress()!=OK:
   push_error("Cannot decompress "+path)
   return null
  image.clear_mipmaps()
  image.convert(Image.FORMAT_RGB8)
  if image.get_width()!=side or image.get_height()!=side:
   image.resize(side,side,Image.INTERPOLATE_BILINEAR)
  if image.generate_mipmaps()!=OK:
   push_error("Cannot generate terrain mipmaps for "+path)
   return null
  images.append(image)
 var result=Texture2DArray.new()
 var err=result.create_from_images(images)
 if err!=OK:
  push_error("Terrain array %s failed: %s" % [channel,error_string(err)])
  return null
 return result

func cache_ground_maps():
 var channels={"albedo_arr":"diff","normal_arr":"nor_gl","rough_arr":"rough"}
 for key in channels:
  var maps=ground_array(channels[key],512 if key=="rough_arr" else 1024)
  if not maps:
   ground_maps.clear()
   return
  ground_maps[key]=maps

func bind_ground_maps(mat:ShaderMaterial):
 for key in ground_maps:
  mat.set_shader_parameter(key,ground_maps[key])
 mat.set_shader_parameter("pbr_ready",not ground_maps.is_empty())

func ground_material(sea):
 var mat=ShaderMaterial.new()
 mat.shader=preload('res://land.gdshader')
 mat.set_shader_parameter('grain',grain)
 mat.set_shader_parameter('sea',sea)
 mat.set_shader_parameter('zone',region)
 mat.set_shader_parameter('cloud_drift',CLOUD_DRIFT)
 mat.set_shader_parameter('cloud_scale',CLOUD_SCALE)
 if not sea:bind_ground_maps(mat)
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

# Draw the window grid on each instanced wall instead of batching individual panes.
func setup_facade():
 facade.shader=Shader.new()
 facade.shader.code="""
shader_type spatial;
uniform float night;
varying vec2 grid;
varying float wall;
varying float seed;
void vertex(){
 vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 wall=1.-abs(NORMAL.y);
 bool side=abs(NORMAL.x)>.5;
 vec2 span=vec2(side ? size.z : size.x,size.y);
 vec2 uv=vec2(side ? VERTEX.z : VERTEX.x,VERTEX.y)+.5;
 grid=uv*max(vec2(1.),round(span/vec2(3.45,4.)));
 seed=dot(MODEL_MATRIX[3].xz,vec2(.17,.39))+dot(NORMAL,vec3(5.,0.,11.));
}
void fragment(){
 vec2 aa=clamp(fwidth(grid)*.5,vec2(.01),vec2(.48));
 vec2 border=abs(fract(grid)-.5);
 vec2 pane=1.-smoothstep(vec2(.32,.29)-aa,vec2(.32,.29)+aa,border);
 float fade=smoothstep(.32,.95,max(aa.x,aa.y)*2.);
 float glass=wall*mix(pane.x*pane.y,.37,fade);
 vec2 cell=floor(grid)+seed;
 float room=fract(sin(dot(cell,vec2(12.9898,78.233)))*4375.5453);
 float lit=mix(step(.48,room),.52,fade);
 ALBEDO=mix(COLOR.rgb,vec3(.04,.092,.13),glass);
 ROUGHNESS=mix(.84,.26,glass);
 EMISSION=vec3(1.,.54,.22)*night*glass*lit*1.65;
}
"""

func city_block(x,z):
 var style=rng.randi_range(0,3)
 var wall=["b5aa97","778f9c","a37360","c6c6b7"][style]
 var w=[30.,21.,26.,23.][style]*rng.randf_range(.91,1.08)
 var d=[21.,25.,28.,19.][style]*rng.randf_range(.92,1.08)
 var h=4.*rng.randi_range(7,[17,46,24,35][style])
 var base=Vector3(x,height(x,z)-2,z)
 var upper=4.*maxi(1,roundi(h*.037))
 var body=h-upper
 var inset=[.78,.69,.83,.73][style]
 var roof=base+Vector3.UP*h
 part(base+Vector3.UP*body*.5,Vector3(w,body,d),wall,Vector3.ZERO,7)
 part(roof-Vector3.UP*upper*.5,Vector3(w*inset,upper,d*inset),wall,Vector3.ZERO,7)
 add_scenery(base+Vector3.UP*body*.5,Vector3(w,body,d)*.5)
 add_scenery(roof-Vector3.UP*upper*.5,Vector3(w*inset,upper,d*inset)*.5)
 for side in [-1,1]:
  var unit=roof+Vector3(side*w*.16,1.15,d*.09)
  var size=Vector3(w*.19,2.3,d*.26)
  part(unit,size,"384951")
  add_scenery(unit,size*.5)
 if style in [1,3]:
  var mast=roof+Vector3(0,4.,-d*.19)
  part(mast,Vector3(.24,8.,.24),"657478")
  part(mast+Vector3.UP*4.,Vector3.ONE*.42,"ff4825")
  add_scenery(mast,Vector3(.18,4.,.18))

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
 ground_crew()
# Faceted boulders and rounded crowns share the same cell/visibility rules as pine.
func nature_mesh(rock):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 if not rock:
  # Three overlapping crowns in one instanced mesh, with separate smooth normals.
  var leaf=SphereMesh.new()
  leaf.height=2.
  leaf.radius=1.
  leaf.radial_segments=8
  leaf.rings=3
  var centers=[Vector3(-.2,-.08,.07),Vector3(.19,-.03,-.09),Vector3(.025,.18,.08)]
  var radii=[Vector3(.35,.32,.4),Vector3(.34,.36,.36),Vector3(.365,.39,.35)]
  for i in 3:
   var basis=Basis(Vector3.UP,.81*i).scaled_local(radii[i])
   st.append_from(leaf,0,Transform3D(basis,centers[i]))
  return st.commit()
 # Unequal ledges and a tilted polygonal cap, with flat fracture faces.
 st.set_smooth_group(-1)
 var layer=[]
 const SIDES=10
 for j in SIDES:
  var a=TAU*j/SIDES
  var axis=Vector3(sin(a),0,cos(a))
  var r=.51+.053*sin(4.*a+.7)+.047*cos(3.*a)
  layer.append([
   axis*r+Vector3.DOWN*.13,
   axis*(r-.035+.045*sin(3.*a))+Vector3(.025,.48+.12*cos(2.*a),-.03),
   axis*(r*.65)+Vector3(-.055,.82+.095*sin(a)+.046*cos(3.*a),.045)])
 for j in SIDES:
  var u=layer[j]
  var v=layer[(j+1)%SIDES]
  for k in 2:
   for point in [u[k],u[k+1],v[k],v[k],u[k+1],v[k+1]]:st.add_vertex(point)
  if j>0 and j<SIDES-1:
   for point in [layer[0][2],v[2],u[2],layer[0][0],u[0],v[0]]:st.add_vertex(point)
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
 var shore=y< -6.
 var outcrop=slope>1.8 or shore or y>395.
 var chance=lerpf(.12 if arid else .012,.79,smoothstep(.45,1.8,slope))
 if outcrop or rng.randf()<chance:
  if absf(x)<120.:return
  var tint=["706c5f","828892","827c6e","958369","736e66","b87c46","616659","89939e"][region]
  var size=rng.randf_range(.85,3.1 if arid or shore else 4.8)
  var rise=size*rng.randf_range(.38,.66)
  var scale_v=Vector3(size,rise,size*rng.randf_range(.64,.92))
  part(Vector3(x,y-rise*.25,z),scale_v,tint,Vector3(.09*sin(spin),spin,.08*cos(spin)),5)
  add_scenery(p+Vector3.UP*rise*.21,scale_v*Vector3(.5,.42,.5))
  return
 if arid:return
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
 # Terrain and distant rock use one shader and the same Environment fog as buildings.
 cache_ground_maps()
 ridge_mat.shader=preload("res://land.gdshader")
 # Older installations have the original land shader without the ridge branch.
 if ridge_mat.shader.code.contains("uniform bool ridge"):
  bind_ground_maps(ridge_mat)
 else:
  ridge_mat.shader=Shader.new()
  ridge_mat.shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 ridge_tint;
varying float y;
void vertex(){y=VERTEX.y;}
void fragment(){
 ALBEDO=mix(ridge_tint*(.92+.08*sin(y*.085)),vec3(.81,.86,.91),smoothstep(1190.,1860.,y));
 ROUGHNESS=.94;
}
"""
 ridge_mat.set_shader_parameter("ridge",true)
 ridge_mat.set_shader_parameter("grain",grain)
 ridge_mat.set_shader_parameter("cloud_scale",CLOUD_SCALE)
 ridge_mat.set_shader_parameter("cloud_drift",CLOUD_DRIFT)
 setup_facade()
 prepare_fleet()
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
 facade.set_shader_parameter("night",night)
 for col in LAMPS:
  if finishes.has(col):light_level(col)
 var s=Vector3(.56,.14+day*.59,-.69).normalized()
 solar.look_at(-s)
 solar.light_energy=(.64+day*.115)*(1.-rain*.65)
 solar.light_color=Color('ffa561').lerp(Color('ffebce'),day)
 env.tonemap_exposure=.89-.085*day+.04*rain
 env.ambient_light_sky_contribution=.56+.14*day
 env.ambient_light_energy=.245+.085*day+.035*rain
 env.fog_density=lerpf(.000215,.00088,smoothstep(0.,1.,rain))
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
 # The dome receives linear vectors, while Environment takes an sRGB colour.
 var haze=horizon.lerp(overcast,smoothstep(0.,1.,rain)*.82)
 env.fog_light_color=haze.linear_to_srgb()
 sunlight={
  "sun":s, "sun_color":rgb(solar.light_color),
  "horizon":rgb(ambient.sky_horizon_color), "zenith":rgb(ambient.sky_top_color),
  "storm":rain, "cloud_shift":Vector2(s.x,s.z)*(.095/(.075+s.y))
 }
 sync_surface(ridge_mat)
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
 move_traffic()
 if absf(cam.x)<165. and absf(cam.z)<265. and cam.y<125.:update_crew()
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
 crew.clear()
 sea_ships.clear()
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
 ridge_mat.set_shader_parameter("zone",region)
 ridge_mat.set_shader_parameter("ridge_tint",rgb(Color(tint)))
 # Sample a closed circle, using explicit octaves to avoid fine terrain noise.
 var profile=noise.duplicate()
 profile.fractal_type=FastNoiseLite.FRACTAL_NONE
 profile.frequency=1.
 const SEGMENTS=192
 const ROWS=5
 var spread=[2.35,3.,1.75,2.1,2.55,1.85,2.45,2.8][region]
 for j in SEGMENTS:
  var angle=TAU*j/SEGMENTS
  var q=Vector2(cos(angle),sin(angle))
  var dir=Vector3(q.x,0,q.y)
  var edge=dir*(7680./maxf(absf(q.x),absf(q.y)))
  var h=height(edge.x,edge.z)
  var t=q*spread
  var valley=profile.get_noise_2d(t.x,t.y)
  var ridge1=profile.get_noise_2d(t.x*2.1,t.y*2.1)
  var ridge2=profile.get_noise_2d(t.x*4.1,t.y*4.1)
  var folds=.7*(1.-sqrt(ridge1*ridge1+.025))+.3*(1.-sqrt(ridge2*ridge2+.04))
  var crest=relief*(.19+smoothstep(-.68,.58,valley)*(.47+.65*folds))
  var rim=dir*(11520.+240.*ridge1)
  var foot=maxf(-18.,h*.78-35.)
  var shoulder=lerpf(foot,crest,.58+.15*ridge2)
  for point in [edge-dir*280.-Vector3.UP*420.,
                edge+dir*55.+Vector3.UP*foot,
                edge.lerp(rim,.52+.09*ridge1)+Vector3.UP*shoulder,
                rim+Vector3.UP*crest,
                dir*12100.+Vector3.UP*(crest*.38)]:
   st.add_vertex(point)
 for j in SEGMENTS:
  for k in ROWS-1:
   var a=j*ROWS+k
   var b=((j+1)%SEGMENTS)*ROWS+k
   for idx in [a,a+1,b,b,a+1,b+1]:st.add_index(idx)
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
 for i in 6:
  part(Vector3.ZERO,Vector3(18,6,75),"1e313f")
  part(Vector3(0,6,21),Vector3(16,11,16),"e7e1cf")
  for j in 6:part(Vector3(0,5,-31+j*7),Vector3(15,6,6),'c25a29' if (j+i)%2 else '506878')
  var ship=assembly(details)
  ship.position=Vector3(-2130-245*(i%3),-12,100-750*i)
  sea_ships.append(ship)
  ribbon(ship,Vector3(0,.28,37),true)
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
 landmarks()

# Merge rigid parts into one surface per moving body. UV.x selects lamp behaviour.
var crew=[]
var sea_ships=[]
var fleet_material=ShaderMaterial.new()
var primitives={}
var ribbons={}

func prepare_fleet():
 fleet_material.shader=Shader.new()
 fleet_material.shader.code="""
shader_type spatial;
uniform float flash;
uniform float beacon;
void fragment(){
 float lamp=UV.x;
 float power=lamp>2.5 ? beacon : (lamp>1.5 ? flash : lamp);
 ALBEDO=COLOR.rgb;
 EMISSION=COLOR.rgb*power*2.4;
 ROUGHNESS=mix(.78,.19,UV.y);
 METALLIC=UV.y*.52;
}
"""
 var tube=CylinderMesh.new()
 tube.height=1.
 tube.radial_segments=8
 tube.rings=0
 var oval=SphereMesh.new()
 oval.radial_segments=8
 oval.rings=3
 oval.height=1.
 var meshes={0:BoxMesh.new(),1:tube,3:oval}
 for kind in meshes:primitives[kind]=meshes[kind].surface_get_arrays(0)

func assembly(parent,limit=0.):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for batch in batches.values():
  var src=primitives[batch[0]]
  var color=batch[1]
  var lamp=1. if LAMPS.has(color) or color=="38d970" else 0.
  if color=="fffefe":lamp=2.
  if color=="ff3020":lamp=3.
  st.set_color(Color(color).srgb_to_linear())
  st.set_uv(Vector2(lamp,1. if color=="163559" else 0.))
  for xf in batch[2]:
   var normals=xf.basis.inverse().transposed()
   for index in src[Mesh.ARRAY_INDEX]:
    st.set_normal((normals*src[Mesh.ARRAY_NORMAL][index]).normalized())
    st.add_vertex(xf*src[Mesh.ARRAY_VERTEX][index])
 batches.clear()
 st.index()
 var node=MeshInstance3D.new()
 node.mesh=st.commit()
 node.material_override=fleet_material
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end=limit
 parent.add_child(node)
 return node

func ground_crew():
 for i in 6:
  var worker=Node3D.new()
  details.add_child(worker)
  var vest="f2a900" if i%2 else "e65c00"
  part(Vector3(0,1.16,0),Vector3(.46,.68,.285),vest)
  part(Vector3(0,1.13,0),Vector3(.47,.079,.30),"ecefd0")
  part(Vector3(0,1.66,0),Vector3(.29,.33,.29),"af7351",Vector3.ZERO,3)
  part(Vector3(0,1.81,-.03),Vector3(.36,.13,.39),"ffce44",Vector3.ZERO,1)
  assembly(worker,110.)
  var limbs=[]
  for s in [-1,1]:
   part(Vector3(0,-.31,0),Vector3(.145,.63,.16),vest)
   if i>=4:
    part(Vector3(0,-.83,0),Vector3(.067,.47,.067),"ffbb44")
    part(Vector3(0,-1.07,0),Vector3.ONE*.11,"ffc354")
   var arm=assembly(worker,110.)
   arm.position=Vector3(s*.3,1.43,0)
   limbs.append(arm)
   part(Vector3(0,-.41,0),Vector3(.18,.82,.2),"252b34")
   part(Vector3(0,-.8,-.04),Vector3(.19,.13,.3),"151920")
   var leg=assembly(worker,110.)
   leg.position=Vector3(s*.12,.87,0)
   limbs.append(leg)
  crew.append([worker,limbs])
 update_crew()

func update_crew():
 for i in crew.size():
  var person=crew[i][0]
  var limbs=crew[i][1]
  var s=1. if i%2 else -1.
  var z=-25.
  var x=s*21.
  if i<4:
   var t=fposmod(elapsed*1.45+[87.,151.,355.,394.][i],520.)
   z=140.-absf(260.-t)
   x=s*(35.8-3.6*(1.-smoothstep(12.,21.,absf(z+28.))))
   x=lerpf(x,s*32.1,smoothstep(95.,105.,absf(z)))
   person.rotation.y=PI*(1.-smoothstep(259.,261.,t)+smoothstep(518.,520.,t))
  person.position=Vector3(x,height(x,z),z)
  var swing=sin(elapsed*(6. if i<4 else 2.6)+i)
  if i<4:
   limbs[0].rotation.x=swing*.48
   limbs[2].rotation.x=-swing*.48
   limbs[1].rotation.x=-swing*.42
   limbs[3].rotation.x=swing*.42
  else:
   limbs[0].rotation.z=-2.15-.73*swing
   limbs[2].rotation.z=2.15+.73*swing

func ribbon(parent,at,wake):
 if not ribbons.has(wake):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var length_m=141. if wake else 185.
  for k in [0,1,2,2,1,3]:
   var far_end=k>=2
   var w=(23. if far_end else 7.) if wake else (2.1 if far_end else .43)
   st.set_color(Color(1.,1.,1.,0. if far_end else .42))
   st.add_vertex(Vector3(w*(-1 if k%2 else 1),0,length_m if far_end else 0.))
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.emission_enabled=true
  mat.emission=Color(.22,.25,.29)
  st.set_material(mat)
  ribbons[wake]=st.commit()
 var trace=MeshInstance3D.new()
 trace.mesh=ribbons[wake]
 trace.position=at
 trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(trace)

func traffic_body(limit=0.):
 var body=Node3D.new()
 add_child(body)
 assembly(body,limit)
 return body

func traffic():
 for i in 6:
  part(Vector3.ZERO,Vector3(2.65,2.85,24),"e5e5db",Vector3.ZERO,3)
  part(Vector3(0,.56,-9.2),Vector3(1.82,1.1,3.8),"163559",Vector3.ZERO,3)
  part(Vector3(0,2.,9.2),Vector3(.44,4.8,3.25),"ca4828",Vector3(-.38,0,0))
  for s in [-1,1]:
   part(Vector3(s*6,0,.34),Vector3(13.,.41,3.15),"ccd2d4",Vector3(0,-s*.34,0))
   part(Vector3(s*2.5,1.,9.),Vector3(5.3,.28,1.8),"d5dde1",Vector3(0,-s*.28,0))
   part(Vector3(s*4.6,-.92,-1.),Vector3(1.6,1.64,4.4),"436382",Vector3.ZERO,3)
   part(Vector3(s*12.2,0,2.48),Vector3.ONE*.62,"ff4825" if s<0 else "38d970")
  part(Vector3(0,4.25,10.15),Vector3.ONE*.68,"fffefe")
  var plane=traffic_body()
  traffic_nodes.append(plane)
  for s in [-1,1]:ribbon(plane,Vector3(s*4.6,-.9,1.),false)
 for i in 12:
  var tanker=i>=10
  var color=["ae4527","eee3cc","48769a","543b38","d9a038","568166"][i%6]
  var length_m=3.7 if tanker else 2.3
  part(Vector3(0,.69,0),Vector3(1.96,.72,length_m*2.),"ed7524" if tanker else color)
  if tanker:
   part(Vector3(0,1.64,-2.67),Vector3(2.,1.52,1.96),"f7f5eb")
   part(Vector3(0,1.9,-3.67),Vector3(1.84,.65,.08),"163559")
   part(Vector3(0,1.83,.95),Vector3(2.,5.1,2.),"f8f6ef",Vector3(PI*.5,0,0),1)
   for z in [-.8,2.7]:part(Vector3(0,1.83,z),Vector3(2.06,.34,2.06),"ed7524",Vector3(PI*.5,0,0),1)
  else:
   part(Vector3(0,1.32,.31),Vector3(1.71,.71,2.34),"163559",Vector3(-.07,0,0))
   part(Vector3(0,1.29,-.96),Vector3(1.69,.88,.31),"163559",Vector3(.65,0,0))
   part(Vector3(0,1.72,.26),Vector3(1.78,.12,2.22),color)
  for s in [-1,1]:
   part(Vector3(s*.64,.8,-length_m),Vector3(.42,.24,.12),"f8e3ad")
   part(Vector3(s*.64,.8,length_m),Vector3(.39,.22,.12),"ff4825")
   for t in [-1,1]:part(Vector3(s*.96,.39,t*length_m*.69),Vector3(.78,.25,.78),"252529",Vector3(0,0,PI*.5),1)
  cars.append(traffic_body(900.))
 move_traffic()

func move_traffic():
 fleet_material.set_shader_parameter("flash",1. if fmod(elapsed,1.2)<.085 else 0.)
 fleet_material.set_shader_parameter("beacon",1. if fmod(elapsed,1.4)<.19 else .08)
 for i in traffic_nodes.size():
  var level=i>>1
  var direction=-1. if level==1 else 1.
  var a=elapsed*[.058,.047,.032][level]*direction+i*PI+level*.76
  var rx=[330.,1220.,3240.][level]
  var rz=[1150.,1660.,3610.][level]
  var h=[230.,600.,1350.][level]+[54.,110.,190.][level]*sin(2.*a)
  var plane=traffic_nodes[i]
  plane.position=Vector3(rx*cos(a),h,rz*sin(a))
  plane.rotation=Vector3(0,atan2(direction*rx*sin(a),-direction*rz*cos(a)),direction*.095)
 for i in cars.size():
  var main=i<8
  var sign_z=1. if i%2 else -1.
  var x=81.+sign_z*1.65 if main else sign_z*30.9
  var z=fposmod((i>>1)*694.+sign_z*elapsed*18.,2794.)-1620. if main else fposmod((i-8)*130.+sign_z*elapsed*4.,520.)-240.
  var y=height(x,z)
  cars[i].position=Vector3(x,y+(.14 if main else .025),z)
  cars[i].rotation=Vector3(atan2(height(x,z+sign_z*2.)-height(x,z-sign_z*2.),4.),PI if sign_z>0. else 0.,0.)
  cars[i].visible=y>-10.
 for i in sea_ships.size():
  var ship=sea_ships[i]
  ship.position.z=fposmod(4500.-750.*i-elapsed*(3.1+i*.24),8800.)-4400.
  ship.visible=height(ship.position.x,ship.position.z)<-13.

func pier_column(x,z,top,w,color):
 var bottom=height(x,z)-4.
 var center=Vector3(x,(bottom+top)*.5,z)
 var size=Vector3(w,maxf(1.,top-bottom),w)
 part(center,size,color)
 add_scenery(center,size*.5)

func helipad(p):
 part(p,Vector3(30,1.,30),"444e50",Vector3.ZERO,1)
 for s in [-1,1]:part(p+Vector3(s*4,.58,0),Vector3(1.6,.16,14),"fff1cc")
 part(p+Vector3.UP*.58,Vector3(8,.16,1.6),"fff1cc")
 for i in 12:
  var a=i*TAU/12
  part(p+Vector3(13*cos(a),1,13*sin(a)),Vector3.ONE*.85,"ffbb44")

func lookout(x,z,h):
 var top=height(x,z)+h
 var p=Vector3(x,top,z)
 for s in [-1,1]:
  for t in [-1,1]:
   pier_column(x+s*6,z+t*6,top,1.7,"586674")
   for k in 5:
    beam(p+Vector3(s*6,-k*h*.2,t*6),p+Vector3(-s*6,-(k+1)*h*.2,t*6),1.1,"778492")
 part(p,Vector3(23,2,23),"48545e")
 part(p+Vector3.UP*5,Vector3(16,8,16),"163559")
 part(p+Vector3.UP*10,Vector3(20,2,20),"ce5126")
 add_scenery(p+Vector3.UP*5,Vector3(11,6,11))
 part(p+Vector3.UP*12,Vector3.ONE*2,"ff3020")

func span_bridge(arch):
 var z=1540. if arch else -1810.
 var west=-1530.
 var east=-450.
 var deck=28.
 for j in 37:deck=maxf(deck,height(west+j*30,z)+9.)
 var steel="ac472d" if arch else "d9dcd1"
 for j in 36:
  var c=Vector3(west+15+j*30,deck,z)
  part(c,Vector3(30.1,6,24),"5a6065")
  add_scenery(c,Vector3(15,3,12))
 for side in [-1,1]:
  var line=z+side*11
  for j in 7:
   var x=west+j*180
   var tower=not arch and j in [1,5]
   pier_column(x,line,deck+(127. if tower else 0.),7,steel)
   if tower:
    part(Vector3(x,deck+119,z),Vector3(8,7,30),steel)
    part(Vector3(x,deck+130,line),Vector3.ONE*3,"ff3020")
  var prev=Vector3.ZERO
  for j in 49:
   var u=j/48.
   var t=clampf((u-.166667)*1.5,0.,1.)
   var rise=12.+110.*pow(2.*t-1.,2.)
   if arch:rise=5.+118.*absf(sin(2.*PI*u))
   elif j<8 or j>40:rise=5.+117.*minf(u,1.-u)*6.
   var point=Vector3(lerpf(west,east,u),deck+rise,line)
   if j>0:beam(prev,point,5. if arch else 2.8,steel)
   beam(point,Vector3(point.x,deck,line),1.45,steel)
   prev=point

func landmarks():
 var peak=Vector3(0,-INF,0)
 for i in 13:
  for j in 11:
   var x=1350.+i*85.
   var z=940.+j*95.
   var y=height(x,z)
   if y>peak.y:peak=Vector3(x,y,z)
 match region:
  0:
   lookout(peak.x,peak.z,86.)
   var prev=Vector3.ZERO
   for i in 8:
    var x=peak.x-140.
    var z=peak.z-i*112.
    var p=Vector3(x,height(x,z)+57,z)
    pier_column(x,z,p.y,4,"65717b")
    part(p,Vector3(32,4,5),"48545e")
    if i>0:
     for s in [-1,1]:
      var off=Vector3.RIGHT*s*12
      beam(prev+off,p+off,1.1,"454852")
      part((prev+p)*.5+off-Vector3.UP*6,Vector3(7,10,8),"cf3e21")
    prev=p
  1:
   pier_column(peak.x,peak.z,peak.y+31,36,"acb7bf")
   var center=peak+Vector3.UP*40
   part(center,Vector3.ONE*56,"f1f6f9",Vector3.ZERO,3)
   add_scenery(center,Vector3.ONE*25)
   for i in 8:
    var a=i*TAU/8
    for j in 2:
     var b=a+(.3927 if j==0 else -.3927)
     var point=center+Vector3(28*cos(a),0,28*sin(a))
     var high=center+Vector3(19*cos(b),20.,19*sin(b))
     beam(point,high,.85,"abbcc7")
     beam(high,center+Vector3.UP*28,.85,"abbcc7")
     if j==0:beam(high,center+Vector3(19*cos(b+TAU/8),20.,19*sin(b+TAU/8)),.85,"abbcc7")
   part(center+Vector3.UP*29,Vector3.ONE*3,"ff3020")
   pier_column(peak.x+49,peak.z,peak.y+3,22,"758593")
   helipad(peak+Vector3(49,3,0))
  2:
   span_bridge(false)
   var p=Vector3(-1840,37,1450)
   for s in [-1,1]:
    for t in [-1,1]:pier_column(p.x+s*39,p.z+t*31,p.y,11,"ec7425")
   part(p,Vector3(105,9,82),"e37823")
   part(p+Vector3(21,15,0),Vector3(39,24,57),"f5d560")
   pier_column(p.x+20,p.z,p.y+91,6,"ea8721")
   beam(p+Vector3(20,82,0),p+Vector3(69,96,0),4,"ffc354")
   helipad(p+Vector3(-27,6,0))
  3:
   var x=1490.
   var z=-1980.
   var floor_y=-INF
   for i in 31:floor_y=maxf(floor_y,height(x-150+i*10,z))
   var prev=Vector3.ZERO
   for i in 17:
    var a=PI*i/16.
    var point=Vector3(x+139*cos(a),floor_y+56+119*sin(a),z)
    if i>0:
     beam(prev,point,53,"ad5031")
     add_scenery((prev+point)*.5,Vector3(30,30,26))
    if i in [0,16]:pier_column(point.x,z,point.y+12,66,"b35c38")
    part(point,Vector3(68,61,76),"ba6139" if i%2 else "ac4e31",Vector3.ZERO,3)
    prev=point
   var h=height(x+241,z)+123
   pier_column(x+241,z,h,5,"ce4529")
   for i in 5:part(Vector3(x+241,h-i*16,z),Vector3(7,8,7),"f1eada")
   part(Vector3(x+241,h+6,z),Vector3.ONE*3,"ff3020")
  4:
   for i in 4:
    var x=834.+i*87.
    var z=-1190.+(i%2)*104
    var h=height(x,z)+[198,274,242,213][i]
    pier_column(x,z,h-32,61,"455e70")
    pier_column(x,z,h,44,"163559")
    for k in 5:part(Vector3(x-28+k*14,h-104,z+31),Vector3(2,144,2),"aabec4")
    helipad(Vector3(x,h+1,z))
    part(Vector3(x+18,h+14,z),Vector3(2,28,2),"c44833")
    part(Vector3(x+18,h+29,z),Vector3.ONE*3,"ff3020")
   var center=Vector3(910,height(910,-690),-690)
   for i in 32:
    var a=TAU*i/32
    var p=center+Vector3(169*cos(a),0,124*sin(a))
    var foot=height(p.x,p.z)-5
    var roof=center.y+56+11*cos(a*2)
    part(Vector3(p.x,(roof+foot)*.5,p.z),Vector3(33,roof-foot,35),"8b9eaa",Vector3(0,-a,0))
    part(Vector3(p.x,roof,p.z),Vector3(61,6,37),"ebebdf",Vector3(0,-a,0))
  5:
   var x=1550.
   var z=1510.
   for i in range(-10,11):
    for j in range(-7,8):
     if abs(i)+abs(j)<2:continue
     var p=Vector3(x+i*24,0,z+j*24)
     p.y=height(p.x,p.z)+7.
     part(p,Vector3(21,1.3,15),"163559",Vector3(.39,.13,0))
     part(p-Vector3.UP*5,Vector3(2,11,2),"747772")
   var top=height(x,z)+170
   pier_column(x,z,top,18,"dcd6c5")
   part(Vector3(x,top,z),Vector3(26,34,26),"fff1cc")
  6:
   span_bridge(true)
   var x=-1240.
   var z=1200.
   part(Vector3(x,-10,z),Vector3(168,4,24),"976444")
   for i in 5:pier_column(x+i*32-64,z,-10,5,"5d6265")
   lookout(x+47,z,91.-height(x+47,z))
  7:
   var x=1480.
   var z=-1660.
   for i in 8:
    var px=x+(i%4)*58.
    var pz=z+floori(i/4.)*84.
    var p=Vector3(px,height(px,pz)+6,pz)
    pier_column(px,pz,p.y,24,"494e53")
    part(p,Vector3(49,17,30),"ef6820")
    part(p+Vector3.UP*9,Vector3(51,2,32),"f0f2ed")
    part(p+Vector3(0,2,15),Vector3(41,4,1),"163559")
   for i in 4:
    var px=x-58
    var pz=z+i*28
    part(Vector3(px,height(px,pz)+8,pz),Vector3(23,23,23),"e0e7ea",Vector3.ZERO,1)
   var hub=Vector3(x+75,height(x+75,z-64)+54,z-64)
   pier_column(hub.x,hub.z,hub.y,7,"a4b5c1")
   var dish=Basis(Vector3.RIGHT,.74)
   for i in 16:
    var a=TAU*i/16
    var rim=hub+dish*Vector3(24*cos(a),7,24*sin(a))
    beam(hub,rim,8.5,"ebf1f4")
    beam(rim,hub+dish.y*22,.62,"adb5bd")
   pier_column(x+240,z,height(x+240,z)+4,25,"565c64")
   helipad(Vector3(x+240,height(x+240,z)+4,z))
 assembly(details)
