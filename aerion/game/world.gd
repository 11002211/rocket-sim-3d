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
 return [6000.,6400.,6800.,7200.,7500.][quality]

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

# Use the same diagonal as the tile index buffer, even where the outer cells span hundreds of metres.
var grid_axis=PackedFloat32Array()
var ground_grid=PackedVector3Array()
const FARM=Vector2(4260.,3960.)
const WORKS=Vector2(10200.,-6240.)
const PORT=Vector2(-1020.,7380.)

func height(x,z):
 if absf(x)<60. and absf(z)<700.:return 0.
 if ground_grid.is_empty() or absf(x)>grid_axis[-1] or absf(z)>grid_axis[-1]:
  return elevation(x,z)
 var n=grid_axis.size()
 var i=clampi(grid_axis.bsearch(x)-1,0,n-2)
 var j=clampi(grid_axis.bsearch(z)-1,0,n-2)
 var u=inverse_lerp(grid_axis[i],grid_axis[i+1],x)
 var v=inverse_lerp(grid_axis[j],grid_axis[j+1],z)
 var k=j*n+i
 var a=ground_grid[k].y
 var d=ground_grid[k+n+1].y
 if u>v:return a*(1.-u)+ground_grid[k+1].y*(u-v)+d*v
 return a*(1.-v)+ground_grid[k+n].y*(v-u)+d*u

func highway_x(z):
 return 81.+smoothstep(1700.,4400.,absf(z))*(335.+230.*sin(z*.00084))

func elevation(x,z):
 var y=regional_height(x,z)
 var apron=1.-smoothstep(0.,105.,maxf(absf(x+65.)-71.,absf(z)-364.))
 y*=1.-apron
 if maxf(absf(x),absf(z))<1510.:return y
 # Grade the road corridor, then blend the town sites into their surrounding foothills.
 var q=Vector2(x,z)
 var along=smoothstep(1510.,2600.,absf(z))
 var verge=1.-smoothstep(54.,480.,absf(x-highway_x(z)))
 y=lerpf(y,19.+9.*sin(z*.00068),verge*along)
 for site in [FARM,WORKS,PORT]:
  var delta=(q-site).abs()
  var level=82. if site==FARM else (146. if site==WORKS else 1.5)
  var entry=highway_x(site.y)
  var across=inverse_lerp(entry,site.x,x)
  if across>0. and across<1.:
   var road=lerpf(19.+9.*sin(site.y*.00068),level,smoothstep(.0,.91,across))
   y=lerpf(y,road,1.-smoothstep(145.,690.,delta.y))
  if site==PORT:
   var quay=lerpf(-37.,level,smoothstep(-1450.,-1170.,x))
   y=lerpf(y,quay,1.-smoothstep(400.,760.,maxf(delta.x*.58,delta.y)))
  else:
   y=lerpf(y,level,1.-smoothstep(590.,1150.,maxf(delta.x,delta.y)))
 return y

func regional_height(x,z):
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
  key+=str(Vector2i(floor(p.x/1380.),floor(p.z/1380.)))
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
 var coords=PackedFloat32Array()
 for i in range(-140,141):
  coords.append(sign(i)*(abs(i)*7.+pow(abs(i)/140.,3.)*22000.))
 var l=coords.size()
 for j in l:
  for i in l:
   var x=coords[i]
   var z=coords[j]
   st.add_vertex(Vector3(x,elevation(x,z),z))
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
 grid_axis=coords
 ground_grid=data[Mesh.ARRAY_VERTEX]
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
 ocean.size=Vector2.ONE*48000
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
func hangar(z,opened):
 var bay=Node3D.new()
 details.add_child(bay)
 bay.position=Vector3(-91,0,z)
 bay.rotation.y=PI*.5
 var p=Vector3.ZERO
 var trim="1b535b" if opened else "506878"
 if opened:
  for s in [-1,1]:
   add_scenery(bay.position+Vector3(0,3,s*12),Vector3(10,3,.25))
   add_scenery(bay.position+Vector3(10,2.6,s*9),Vector3(.25,2.6,3))
  add_scenery(bay.position+Vector3(-10,3,0),Vector3(.3,3,12))
  add_scenery(bay.position+Vector3(0,7.4,0),Vector3(11,2.35,12))
  add_scenery(bay.position,Vector3(5,2.8,6.6))
 else:obstacle(bay.position+Vector3.UP*4.4,Vector3(11.5,5.65,13.2),"Hangara çarptın")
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
  if absf(v.x)<5.2:part(v,Vector3(2.91,.18,.23),trim)
 if opened:
  trainer(bay)
  for k in [-6,0,6]:
   part(Vector3(k,5.03,6),Vector3(3.7,.1,.31),"fff1cc")
   part(Vector3(k,5.03,-5),Vector3(3.7,.1,.31),"fff1cc")
 else:
  for j in 8:
   var x=-5.25+1.5*j
   part(Vector3(x,2.6,10.31),Vector3(1.47,5.18,.23),"d8dcd9")
   part(Vector3(x,3.78,10.45),Vector3(1.36,1.16,.08),"294558")
   part(Vector3(x,.54,10.46),Vector3(1.46,.55,.09),"1b535b")
  for y in [1.25,2.25,4.6]:part(Vector3(0,y,10.46),Vector3(12,.055,.04),"657478")
 flush(bay)
 signboard(Vector3(-80.1,8.64,z),"01   BAKIM" if opened else "02   HANGAR",.68)

func signboard(p,title,size,yaw=PI*.5):
 var label=Label3D.new()
 label.text=title
 label.font_size=64
 label.pixel_size=size/64.
 label.outline_size=5
 label.position=p
 label.rotation.y=yaw
 label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 details.add_child(label)

func trainer(bay):
 # Octagonal cross sections taper from the tail to the propeller hub.
 var body=SurfaceTool.new()
 body.begin(Mesh.PRIMITIVE_TRIANGLES)
 var previous=[]
 for section in [Vector3(-4.7,1.85,.12),Vector3(-.8,1.61,.56),Vector3(2.6,1.53,.64),Vector3(4.1,1.55,.43),Vector3(4.55,1.55,.035)]:
  var ring=[]
  for i in 8:
   var a=TAU*i/8.
   ring.append(Vector3(cos(a)*section.z,section.y+sin(a)*section.z,section.x))
  if not previous.is_empty():
   for i in 8:
    var j=(i+1)%8
    for v in [previous[i],ring[i],ring[j],previous[i],ring[j],previous[j]]:body.add_vertex(v)
  previous=ring
 body.generate_normals()
 var hull=MeshInstance3D.new()
 hull.mesh=body.commit()
 hull.material_override=material("bd4124")
 bay.add_child(hull)
 part(Vector3(0,2.23,.4),Vector3(1.03,.78,2.14),"294558")
 part(Vector3(0,2.24,1.72),Vector3(1.02,1.02,.13),"205064",Vector3(-.64,0,0))
 part(Vector3(0,2.67,.35),Vector3(1.12,.12,2.38),"ddd5be")
 part(Vector3(0,2.44,-4.09),Vector3(.15,1.64,1.28),"b23827",Vector3(-.29,0,0))
 part(Vector3(0,1.94,-3.85),Vector3(4.16,.12,.88),"ede2c8")
 part(Vector3(0,1.55,4.32),Vector3(.14,2.57,.065),"313b39",Vector3(0,0,.58))
 for s in [-1,1]:
  part(Vector3(s*3.26,1.43,.91),Vector3(6.16,.19,1.73),"f3cb85",Vector3(0,s*.07,s*.04))
  part(Vector3(s*6.27,1.56,.7),Vector3(.62,.2,1.66),"bd4124")
  part(Vector3(s*.53,1.78,1.08),Vector3(.05,.13,3.74),"f4e9cd")
  beam(Vector3(0,1.33,1.65),Vector3(s*1.13,.41,1.65),.12,"3e4548")
  part(Vector3(s*1.13,.49,1.65),Vector3(.78,.24,.78),"191e24",Vector3(0,0,PI*.5),1)
 beam(Vector3(0,1.7,-4.),Vector3(0,.3,-4.3),.09,"3e4548")
 part(Vector3(0,.31,-4.3),Vector3(.4,.18,.4),"191e24",Vector3(0,0,PI*.5),1)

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

func terminal():
 var p=Vector3(-94,0,35)
 add_scenery(p+Vector3.UP*5,Vector3(12,5,34))
 part(p+Vector3.UP*.28,Vector3(28,.56,73),"b7b8af")
 part(p+Vector3(-3,4.9,0),Vector3(18,9.4,68),"e2ded1")
 for i in 17:
  var z=-32+i*4
  var front=p+Vector3(11.8,0,z)
  for level in 2:
   var pane=front+Vector3(0,2.65+level*4.2,0)
   part(pane,Vector3(.31,4.,3.89),"234554" if (i+level)%4 else "2b4248")
   part(pane+Vector3(.17,1.64,0),Vector3(.04,.08,3.43),"f8e3ad")
  part(front+Vector3(.28,4.8,1.99),Vector3(.55,9.3,.14),"657478")
  if i%2==0:
   beam(front+Vector3(1.,.35,0),front+Vector3(5.,10.8,0),.27,"ddd5be")
   beam(front+Vector3(1.,.35,0),front+Vector3(.6,9.9,0),.25,"ddd5be")
 part(p+Vector3(1,9.98,0),Vector3(35,.74,73),"384951",Vector3(0,0,.074))
 part(p+Vector3(18.4,11.22,0),Vector3(.3,.88,73),"f2ece1")
 part(p+Vector3(12.1,4.74,0),Vector3(.68,.28,68),"b7b8af")
 part(p+Vector3(17,4.32,0),Vector3(10,.44,23),"57666b")
 part(p+Vector3(22,4.3,0),Vector3(.17,1.31,23),"1b535b")
 signboard(p+Vector3(22.14,4.33,0),"A E R I O N    /    TERMINAL",.86)
 for s in [-1,1]:
  part(p+Vector3(21.3,2.1,s*10),Vector3(.32,4.2,.32),"ede2c8")
  part(p+Vector3(12.5,2,s*1.48),Vector3(.16,3.,2.8),"57727b")
  part(p+Vector3(15,.29,s*17),Vector3(6,.58,24),"87837a")
  for j in 3:
   var seat=p+Vector3(16,1.1,s*(13+j*4.6))
   part(seat,Vector3(.65,.13,3.6),"986b42")
   part(seat+Vector3(-.3,.36,0),Vector3(.11,.68,3.6),"986b42")
   for k in [-1,1]:part(seat+Vector3(0,-.28,k*1.28),Vector3(.45,.55,.13),"344256")
 for j in 5:
  var cart=Vector3(-67,.53,48+j*3.6)
  part(cart,Vector3(1.68,.19,2.91),"d0ad55")
  part(cart+Vector3.UP*.55,Vector3(1.43,.91,2.56),"48596a" if j%2 else "ad7345")
  beam(cart,cart+Vector3.FORWARD*2.,.07,"344256")
  for s in [-1,1]:
   for t in [-1,1]:part(cart+Vector3(s*.74,-.27,t*.91),Vector3(.49,.14,.49),"252529",Vector3(0,0,PI*.5),1)

func fire_engine():
 part(Vector3(0,.95,0),Vector3(2.55,1.1,7.5),"b9211c")
 part(Vector3(0,2.05,-2.41),Vector3(2.54,1.69,2.65),"df3226")
 part(Vector3(0,2.22,-3.77),Vector3(2.31,.92,.08),"163559")
 part(Vector3(0,1.86,1.35),Vector3(2.42,1.68,4.79),"ba271c")
 part(Vector3(0,2.98,-2.61),Vector3(2.35,.21,.48),"ff4825")
 part(Vector3(0,2.92,1.23),Vector3(1.27,.18,4.85),"bac2c0")
 for s in [-1,1]:
  part(Vector3(s*1.225,2.,1.32),Vector3(.085,1.1,4.18),"a6b0b4")
  part(Vector3(s*1.29,1.31,0),Vector3(.08,.21,7.26),"fff1cc")
  part(Vector3(s*.87,1.,-3.79),Vector3(.55,.29,.12),"f8e3ad")
  for z in [-2.44,1.17,2.57]:
   part(Vector3(s*1.21,.56,z),Vector3(1.13,.39,1.13),"252529",Vector3(0,0,PI*.5),1)

func rescue_station():
 var p=Vector3(-91,0,177)
 part(p+Vector3.UP*4,Vector3(20,8,37),"b42c25")
 add_scenery(p+Vector3.UP*4,Vector3(10,4,18.5))
 for y in [1.,6.86,8.]:
  part(p+Vector3.UP*y,Vector3(20.7,.52,37.6),"e7e1cf")
 for i in 3:
  var door=p+Vector3(10.5,0,(i-1)*11)
  part(door+Vector3.UP*3,Vector3(.32,6,8.8),"b9c0bf")
  for j in 6:part(door+Vector3(.18,1.+j*.84,0),Vector3(.08,.065,8.8),"4b5760")
  for j in 4:part(door+Vector3(.21,3.9,j*2.-3.),Vector3(.09,.76,1.71),"233841")
  part(door+Vector3(1.4,.03,0),Vector3(19,.05,9.),"87837a")
  signboard(door+Vector3(.33,6.38,0),"R 0"+str(i+1),.52)
 signboard(p+Vector3(10.1,7.46,0),"İTFAİYE    /    RESCUE",.64)
 flush()
 fire_engine()
 var truck=assembly(details)
 truck.position=Vector3(-71,.07,166)
 truck.rotation.y=-PI*.5
 add_scenery(truck.position+Vector3.UP*1.5,Vector3(3.85,1.5,1.32))

func fuel_depot():
 var center=Vector3(-91,0,-230)
 for s in [-1,1]:
  for i in 3:
   var p=center+Vector3(12*s,0,(i-1)*22.)
   add_scenery(p+Vector3.UP*6.2,Vector3(8.,6.2,8.))
   part(p+Vector3.UP*6,Vector3(16,12,16),"e3e5e1" if i%2 else "aeb7bd",Vector3.ZERO,1)
   for y in [1.,9.8,11.9]:
    part(p+Vector3.UP*y,Vector3(16.21,.53,16.21),"b15636" if y==9.8 else "657478",Vector3.ZERO,1)
   part(p+Vector3.UP*12.42,Vector3(3.24,.84,3.24),"57666b",Vector3.ZERO,1)
   part(p+Vector3(-s*6,1.25,0),Vector3(.72,12,.72),"b15636",Vector3(0,0,PI*.5),1)
   for j in 15:part(p+Vector3(8.04,j*.78+.41,0),Vector3(.25,.1,1.06),"56666c")
  part(center+Vector3(s*.48,1.25,0),Vector3(.61,60,.61),"657478",Vector3(PI*.5,0,0),1)
 for corner in 4:
  var a=center+Vector3([-25,25,25,-25][corner],0,[-37,-37,37,37][corner])
  var b=center+Vector3([25,25,-25,-25][corner],0,[-37,37,37,-37][corner])
  for j in 16:part(a.lerp(b,j/16.)+Vector3.UP*1.12,Vector3(.13,2.24,.13),"657478")
  for y in [.4,1.,1.6,2.15]:beam(a+Vector3.UP*y,b+Vector3.UP*y,.055,"595b52")
 part(center+Vector3(25.1,1.4,0),Vector3(.16,1.12,6),"b45132")
 signboard(center+Vector3(25.23,1.37,0),"JET A-1",.68)

func weather_station():
 var p=Vector3(-91,0,271)
 add_scenery(p+Vector3.UP*6,Vector3(11,6,8))
 part(p+Vector3.UP*2.65,Vector3(21,5.3,15),"e1e3da")
 part(p+Vector3.UP*5.56,Vector3(22,.58,16),"506878")
 for i in 6:part(p+Vector3(10.56,3.,i*2.27-5.6),Vector3(.13,2,1.85),"234554")
 part(p+Vector3.UP*7,Vector3(9,3,9),"657478",Vector3.ZERO,1)
 part(p+Vector3.UP*11,Vector3.ONE*10.4,"ededed",Vector3.ZERO,3)
 part(p+Vector3.UP*16.46,Vector3.ONE*.65,"ff4825")
 var mast=p+Vector3(0,0,18)
 part(mast+Vector3.UP*10,Vector3(.44,20,.44),"ddd5be",Vector3.ZERO,1)
 for i in 4:
  var arm=mast+Vector3.UP*(12+i*2)
  part(arm,Vector3(4,.12,.12),"b45132")
  part(arm+Vector3(1.94,.31,0),Vector3(.42,.62,.42),"eee2ce",Vector3.ZERO,1)
  part(arm+Vector3(-1.94,0,0),Vector3(.58,.56,.56),"ffbb44")

func services():
 hangar(-52,true)
 hangar(-112,false)
 terminal()
 tower(Vector3(-91,0,108))
 rescue_station()
 fuel_depot()
 weather_station()
 for s in [-1,1]:
  for j in 18:
   var p=Vector3(s*17,0,j*68-582)
   part(p+Vector3.UP*.22,Vector3(.19,.44,.19),"344349",Vector3.ZERO,1)
   part(p+Vector3.UP*.49,Vector3(.32,.21,.32),"ffbb44",Vector3.ZERO,3)
 for j in 12:
  var z=78.+j*3.28
  var p=Vector3(-55,0,z)
  part(p+Vector3(0,.035,1.59),Vector3(6.55,.05,.11),"eee9cf")
  if j in [3,8,9]:continue
  part(p+Vector3.UP*.75,Vector3(4.49,1.03,2.07),["d0ad55","486358","944432","e0e1dc"][j%4])
  part(p+Vector3(.24,1.52,0),Vector3(2.47,.78,1.94),"2c434d")
  part(p+Vector3(.24,1.94,0),Vector3(2.66,.14,1.99),"ddd5be")
  for s in [-1,1]:
   for t in [-1,1]:part(p+Vector3(s*1.36,.44,t*1.01),Vector3(.85,.85,.29),"1a2023",Vector3(PI*.5,0,0),1)
 for j in 16:
  var base=Vector3(-43,0,-306+j*40)
  add_scenery(base+Vector3.UP*5,Vector3(.19,5,.19))
  part(base+Vector3.UP*5,Vector3(.19,10,.19),"344349",Vector3.ZERO,1)
  part(base+Vector3(.94,10,0),Vector3(2.45,.23,.82),"343c41")
  part(base+Vector3(1.4,9.84,0),Vector3(1.36,.13,.71),"fff1cc")
 for j in 5:
  var pole=Vector3(-64,0,16.+j*7.)
  part(pole+Vector3.UP*4,Vector3(.115,8,.115),"ded3b5",Vector3.ZERO,1)
  part(pole+Vector3(0,6.9,1.31),Vector3(.09,1.81,2.66),"e6461c" if j%2 else "1b535b")
 for z in [-268,15,268]:
  var p=Vector3(-24,.65,z)
  part(p,Vector3(.22,1.21,4.6),"344349")
  signboard(p+Vector3(.13,0,0),"A   →   18 / 36",.46)
  for s in [-1,1]:part(p+Vector3(0,.02,s*2),Vector3(.38,1.18,.29),"ffc354")
 for z in [-112,-52,35,166,177,188]:
  part(Vector3(-58,.035,z),Vector3(38,.04,.16),"e6b84c")
  for s in [-1,1]:part(Vector3(-60,.035,z+s*5.5),Vector3(21,.04,.13),"eee9cf")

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
 if absf(x)<68. and absf(z)<1070.:return
 if x<0. and x> -145. and absf(z)<401.:return
 if absf(x-highway_x(z))<10.:return
 if x>275 and x<800 and z> -1340 and z< -840:return
 if absf(x+34.)<10. and z< -320. and z> -1140.:return
 if absf(z+1130.)<10. and x> -43. and x<91.:return
 for site in [FARM,WORKS,PORT]:
  if absf(site.x-x)<470. and absf(site.y-z)<410.:return
  if absf(site.y-z)<10. and x>minf(site.x,highway_x(site.y))-10. and x<maxf(site.x,highway_x(site.y))+10.:return
 var y=height(x,z)
 if y< -11.6:return
 var slope=maxf(absf(height(x+5,z)-y),absf(height(x,z+5)-y))
 var p=Vector3(x,y,z)
 var spin=rng.randf_range(0,TAU)
 var arid=region in [5,7]
 var shore=y< -6.
 var outcrop=slope>2.6 or shore or y>860.+180.*noise.get_noise_2d(x*.6,z*.6)
 var chance=lerpf(.36 if arid else .016,.71,smoothstep(.67,2.6,slope))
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

func warehouse(p,w,d,trim):
 var h=11.
 var size=Vector3(w,h,d)
 part(p+Vector3.UP*5.,size+Vector3.UP,"ccc5b6")
 add_scenery(p+Vector3.UP*5.,size*.5)
 for side in [-1,1]:
  part(p+Vector3(side*w*.25,h+1.,0),Vector3(w*.52,.65,d+2.),trim,Vector3(0,0,-side*atan2(5.,w)))
  for i in 6:
   var v=p+Vector3(w*side*.505,7.9,d*((i+.5)/6.-.5))
   part(v,Vector3(.38,2.,d*.146),"234554")
  for i in [-1,0,1]:
   var door=p+Vector3(w*.27*i,3.2,side*(d*.5+.19))
   part(door,Vector3(w*.21,6.4,.4),"57666b")
   part(door+Vector3.UP*3.8,Vector3(w*.24,.5,2.2),trim)
   part(door+Vector3.UP*3.46,Vector3(3.,.21,2.),"f8e3ad")

func districts():
 # Country lanes, grain elevators and farmhouses.
 for i in 28:
  var x=FARM.x+(i%7-3)*43
  var z=FARM.y+[-118.,-69.,64.,111.][i/7]
  village(x,z)
 for i in 6:
  var x=FARM.x+214.+(i%3)*25.
  var z=FARM.y-100.+floori(i/3.)*29.
  var p=Vector3(x,height(x,z),z)
  part(p+Vector3.UP*15.,Vector3(19,32,19),"b5babc",Vector3.ZERO,1)
  part(p+Vector3.UP*31.,Vector3(20,8,20),"657478",Vector3.ZERO,3)
  part(p+Vector3.UP*25.,Vector3(19.5,2.,19.5),"b45132",Vector3.ZERO,1)
  add_scenery(p+Vector3.UP*16.,Vector3(10,17,10))
 for i in 3:
  var x=FARM.x-250.+i*63.
  warehouse(Vector3(x,height(x,FARM.y+215),FARM.y+215),43.,73.,"95432c")
 # A logistics park with paired loading yards and stacks of containers.
 for i in 16:
  var x=WORKS.x-306.+(i%8)*87.
  var z=WORKS.y+(-117. if i<8 else 117.)
  warehouse(Vector3(x,height(x,z),z),68.,139.,["37617a","847165","8d4033"][i%3])
  for k in 6:
   var at=Vector3(x-22.+k*8.,height(x,z)+2.,WORKS.y+(-29. if i<8 else 29.))
   part(at,Vector3(6.4,4.4,19.),["c25a29","506878","ccc5b6"][(k+i)%3])
 for i in 3:
  var x=WORKS.x-180.+i*57.
  var z=WORKS.y+278.
  var p=Vector3(x,height(x,z),z)
  for j in 8:part(p+Vector3.UP*(6+j*12),Vector3(13.-j*.63,12.2,13.-j*.63),"b45132" if j%2 else "e1dcca",Vector3.ZERO,1)
  part(p+Vector3.UP*97,Vector3.ONE*2.2,"ff4825")
  add_scenery(p+Vector3.UP*48,Vector3(7,48,7))
 # Port sheds and cantilever cranes sit above the quay. The apron extends into deep water.
 for s in [-1,1]:
  for j in 3:
   var z=PORT.y+s*(74.+j*92.)
   warehouse(Vector3(PORT.x,height(PORT.x,z),z),101.,56.,"37617a")
   var quay=Vector3(PORT.x-241.,1.,z)
   part(quay,Vector3(382.,3.,39.),"87837a")
   for k in 12:
    var x=quay.x-177.+k*32.
    for t in [-1,1]:pier_column(x,z+t*15.,1.,3.4,"43484b")
   var crane=quay-Vector3.RIGHT*124.
   for t in [-1,1]:pier_column(crane.x,z+t*12.,53.,4.1,"d0ad55")
   part(crane+Vector3(-9,53,0),Vector3(162,6,28),"d0ad55")
   beam(crane+Vector3(0,81,0),crane+Vector3(-79,54,0),1.6,"343c41")
   beam(crane+Vector3(0,81,0),crane+Vector3(54,54,0),1.6,"343c41")
   part(crane+Vector3.UP*65.,Vector3(4,31,4),"d0ad55")
   part(crane+Vector3(39,61,0),Vector3(14,10,17),"205064")
   for k in 8:village(PORT.x+87+k*39,z+rng.randf_range(-18.,18.))

func forest():
 var groups=[177,123,132,64,97,56,127,61][region]
 # Layer dense local stands with belts following distant valleys and exposed ridges.
 for j in groups*9:
  var near_field=j<groups*.43
  var local=j<groups*2
  var x=rng.randf_range(102,380)*(-1 if j%2 else 1) if near_field else rng.randf_range(-1300,3050)
  var z=rng.randf_range(-840,840) if near_field else rng.randf_range(-3200,3200)
  if not local:
   x=rng.randf_range(-1080.,18800.)
   z=rng.randf_range(-18300.,18300.)
   # First half of the outlying groups follows travel corridors.
   if j<groups*5:
    x=highway_x(z)+rng.randf_range(-920.,2870.)
   if height(x,z)<-15.:continue
  var radius=rng.randf_range(35.,79.) if near_field else rng.randf_range(86.,185. if local else 395.)
  var axis=Vector2.from_angle(PI*noise.get_noise_2d(x*.34,z*.34))
  var across=axis.orthogonal()
  var members=28 if region in [3,5,7] else 44
  for k in members:
   var t=rng.randf_range(-1.,1.)
   var bend=.21*sin(4.*t+j)+rng.randfn(0.,.24)*(1.-.52*absf(t))
   var offset=(axis*t+across*bend)*radius
   grove_member(x+offset.x,z+offset.y)
 # Follow coves rather than scattering rocks uniformly along the map edge.
 for j in 220:
  var z=rng.randf_range(-18200,18200)
  var x=-120.
  while x> -1960. and height(x,z)>-8.:x-=48.
  for k in 6:
   x+=24./pow(2.,k)*(1. if height(x,z)<-8. else -1.)
  for k in 18:grove_member(x+rng.randf_range(-33.,33.),z+rng.randf_range(-83.,83.))
 for j in 128:
  var x=310+40*(j%12)
  var z=-1300+42*floor(j/12.)
  if height(x,z)<-9.:continue
  if region==4:city_block(x,z)
  else:village(x+rng.randf_range(-8,8),z+rng.randf_range(-9,9))
 districts()
 for i in 1580:
  var x=rng.randf_range(15.6,29.)*(1 if i%2 else -1)
  var z=rng.randf_range(-72,53) if i<1130 else rng.randf_range(-460,460)
  if x<0 and absf(z)<338. and (x< -22. or absf(z)<10. or absf(absf(z)-285.)<10.):continue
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
 solar.directional_shadow_max_distance=320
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
 dome.mesh.radius=36000
 dome.mesh.height=72000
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
 env.fog_density=lerpf(.000054,.00037,smoothstep(0.,1.,rain))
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
 const ROWS=8
 var spread=[2.35,3.,1.75,2.1,2.55,1.85,2.45,2.8][region]
 for j in SEGMENTS:
  var angle=TAU*j/SEGMENTS
  var q=Vector2(cos(angle),sin(angle))
  var dir=Vector3(q.x,0,q.y)
  var edge=dir*(22800./maxf(absf(q.x),absf(q.y)))
  var h=height(edge.x,edge.z)
  var t=q*spread
  var valley=profile.get_noise_2d(t.x,t.y)
  var ridge1=profile.get_noise_2d(t.x*2.1,t.y*2.1)
  var ridge2=profile.get_noise_2d(t.x*4.1,t.y*4.1)
  var folds=.7*(1.-sqrt(ridge1*ridge1+.025))+.3*(1.-sqrt(ridge2*ridge2+.04))
  var crest=relief*(.92+smoothstep(-.68,.58,valley)*(1.36+1.76*folds))
  var rim=dir*(33000.+410.*ridge1)
  var foot=maxf(-18.,h*.86-22.)
  var front=relief*(.63+.71*folds+.46*ridge2)
  var saddle=lerpf(front,crest,.17)*.63
  for point in [edge-dir*340.-Vector3.UP*510.,
                edge+dir*30.+Vector3.UP*foot,
                edge.lerp(rim,.15)+Vector3.UP*lerpf(foot,front,.59),
                edge.lerp(rim,.34+.04*ridge2)+Vector3.UP*front,
                edge.lerp(rim,.49)+Vector3.UP*saddle,
                edge.lerp(rim,.77+.06*ridge1)+Vector3.UP*lerpf(saddle,crest,.69),
                rim+Vector3.UP*crest,
                dir*35400.+Vector3.UP*(crest*.38)]:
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
 for farm in [Vector2(1000,-1700),Vector2(3100,2500),Vector2(7400,-4200),Vector2(1610,10600),Vector2(14800,6140)]:
  for j in 10:
   var foot=Vector3(0,-INF,0)
   for a in 4:
    for b in 4:
     var x=farm.x+(j%5)*190+a*34
     var z=farm.y+floori(j/5.)*270+b*35+sin(j*1.2)*58
     var y=height(x,z)
     if y>foot.y:foot=Vector3(x,y,z)
   if foot.y<4:continue
   turbine(foot,j)
 flush()
 for rotor in rotors:
  for j in 3:
   var angle=TAU*j/3.
   var d=Vector3(-sin(angle),cos(angle),0)
   part(d*11.,Vector3(1.54,22.,.48),"e7e1cf",Vector3(0,0,angle))
   part(d*22.45,Vector3(1.31,2.1,.4),"b45132",Vector3(0,0,angle))
  part(Vector3.ZERO,Vector3(3.41,3.41,2.9),"e7e1cf",Vector3.ZERO,3)
  flush(rotor)

func turbine(foot,j):
 var hub=foot+Vector3.UP*53.
 part(foot+Vector3.UP*25.,Vector3(2.74,56.,2.74),"e7e1cf",Vector3.ZERO,1)
 part(hub,Vector3(3.15,3.12,7.38),"e7e1cf")
 part(hub+Vector3(0,1.96,-2.),Vector3.ONE*.64,"ff4825")
 add_scenery(foot+Vector3.UP*26.,Vector3(1.5,27.,1.5))
 var rotor=Node3D.new()
 details.add_child(rotor)
 rotor.position=hub+Vector3.BACK*4.1
 rotor.rotation.z=j*1.4
 rotors.append(rotor)

func route_point(route,t):
 # Routes 1–3 branch off the north/south highway at the centre of each district.
 if route==0:
  var z=lerpf(-17500.,17500.,t)
  return Vector2(highway_x(z),z)
 if route==4:return Vector2(-34.,lerpf(-1130.,-314.,t))
 if route==5:return Vector2(lerpf(-34.,81.,t),-1130.)
 var site=[FARM,WORKS,PORT][route-1]
 var endpoint=site.x+(385. if route!=3 else -80.)
 return Vector2(lerpf(highway_x(site.y),endpoint,t),site.y)

func road_lamp(p,axis):
 part(p+Vector3.UP*5,Vector3(.24,10,.24),"526268",Vector3.ZERO,1)
 beam(p+Vector3.UP*9.5,p+Vector3.UP*10.3+axis*2.,.17,"657478")
 part(p+Vector3.UP*10.2+axis*2.,Vector3(.9,.26,.9),"fff1cc")
 add_scenery(p+Vector3.UP*5.,Vector3(.16,5.,.16))

func roads():
 var asphalt=ShaderMaterial.new()
 asphalt.shader=Shader.new()
 asphalt.shader.code="""
shader_type spatial;
render_mode cull_disabled;
void fragment(){
 float width=max(.018,fwidth(UV.x));
 float side=1.-smoothstep(.08,.08+width,abs(abs(UV.x)-4.12));
 float dash=1.-smoothstep(1.9,2.1,abs(mod(UV.y,10.)-5.));
 float middle=1.-smoothstep(.085,.085+width,abs(UV.x));
 float paint=max(side,dash*middle)*(1.-smoothstep(.25,1.,width));
 ALBEDO=mix(vec3(.123,.122,.116),vec3(.81,.77,.65),paint);
 ROUGHNESS=.83;
}
"""
 for route in 6:
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var length_m=route_point(route,1.).distance_to(route_point(route,0.))
  var steps=ceili(length_m/12.)
  for i in steps+1:
   var t=float(i)/steps
   var q=route_point(route,t)
   var ahead=(route_point(route,t+.0002)-q).normalized()
   var side=Vector2(ahead.y,-ahead.x)
   for k in 3:
    var point=q+side*((k-1)*4.62)
    st.set_uv(Vector2((k-1)*4.62,t*length_m))
    st.set_normal(Vector3.UP)
    st.add_vertex(Vector3(point.x,height(point.x,point.y)+.15+route*.012,point.y))
    if i>0 and k>0:
     var b=i*3+k
     for index in [b-4,b-3,b,b-4,b,b-1]:st.add_index(index)
   if i%12==0 and route<5 and (route!=4 or absf(q.y)<890.):
    var edge=q+side*6.4
    road_lamp(Vector3(edge.x,height(edge.x,edge.y),edge.y),Vector3(-side.x,0,-side.y))
  var road=MeshInstance3D.new()
  road.mesh=st.commit()
  road.material_override=asphalt
  details.add_child(road)
 for i in 3:
  var site=[FARM,WORKS,PORT][i]
  var x=highway_x(site.y)
  var sign_x=1. if site.x>x else -1.
  var p=Vector3(x,height(x,site.y),site.y)
  for s in [-1,1]:
   var marker=p+Vector3(-sign_x*8,0,12*s)
   part(marker+Vector3.UP*3,Vector3(.34,6,.34),"657478")
   part(marker+Vector3.UP*5.4,Vector3(7.8,2.5,.21),"1b535b")
   var title=["OVALAR","SANAYİ","LİMAN"][i]
   signboard(marker+Vector3(0,5.4,.13*s),title,.83,0. if s>0 else PI)
   for j in 5:
    part(p+Vector3((j-2)*1.56,.26,s*7.6),Vector3(.85,.055,3.2),"eee9cf")

func waterways():
 for i in 54:
  var small=i>=36
  if small:
   part(Vector3.ZERO,Vector3(5.1,2.7,16.),"f7f2e2")
   part(Vector3(0,1.2,0),Vector3(5.24,.61,16.25),"d65525")
   part(Vector3(0,2.5,1.),Vector3(4.3,2.61,6.),"1b535b")
   part(Vector3(0,4.,1.),Vector3(4.62,.39,6.34),"f7f2e2")
   part(Vector3(0,5.,1.),Vector3(.28,5,.28),"e7e1cf")
   part(Vector3(0,7.5,1.),Vector3.ONE*.43,"fff1cc")
  else:
   part(Vector3.ZERO,Vector3(18,6,75),"1e313f")
   part(Vector3(0,2.1,0),Vector3(18.28,1.,75.2),"ac3724")
   part(Vector3(0,6,21),Vector3(16,11,16),"e7e1cf")
   part(Vector3(0,10,20),Vector3(16.2,2,17),"163559")
   part(Vector3(0,14,22),Vector3(3.4,7,4),"ac3724")
   for j in 6:
    for k in [-1,1]:
     var h=3.+3.*((j+i+k+2)%3)
     part(Vector3(k*4.,3.+h*.5,-31+j*7),Vector3(7.7,h,6.6),["c25a29","506878","a19b86","315456"][(j+i+k+2)%4])
  var ship=assembly(details)
  sea_ships.append(ship)
  ribbon(ship,Vector3(0,.28,8 if small else 37),true)
  if small:ship.get_child(0).scale=Vector3(.29,1.,.32)
  sail_ship(ship,i)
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
 roads()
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
  var x=-61.
  z=-82.+s*30.
  person.rotation.y=-PI*.5
  if i<4:
   var t=fposmod(elapsed*1.45+[87.,151.,355.,394.][i],520.)
   z=140.-absf(260.-t)
   x=-47.-i*1.16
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
 for i in 18:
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
 for i in 66:
  if i in [54,60]:
   fire_engine()
   cars.append(traffic_body())
   continue
  var tanker=i in [56,59,63,65] or (i<54 and i%9==0)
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
  cars.append(traffic_body())
 move_traffic()

func sail_ship(ship,i):
 var small=i>=36
 var near_port=i>=48
 var speed=12. if small else 3.8+i*.11
 var run=5200. if near_port else 38000.
 var dir=1. if i%2 else -1.
 var z=fposmod(i*10331.+dir*elapsed*speed,run)-run*.5
 var x=-2140.-(i%6)*465.-(i%4)*41.
 if i<24:x-=floori(i/6.)*3680.
 if near_port:
  x=-1640.-(i-48)*73.
  z+=PORT.y
 ship.position=Vector3(x,-12.+(.17 if small else .06)*sin(elapsed*1.79+i),z)
 ship.rotation=Vector3(.022*sin(elapsed*2.+i) if small else 0.,PI if dir>0 else 0.,.022*cos(elapsed+i))
 ship.visible=height(x,z)<-12.6

func drive(car,i):
 var direction=1. if i%2 else -1.
 var q=Vector2.ZERO
 var tangent=Vector2.ZERO
 var lift=.17
 if i<54:
  var route=0 if i<36 else 1+floori((i-36)/6.)
  var distance_m=route_point(route,1.).distance_to(route_point(route,0.))
  var speed=19. if route==0 else 12.
  var t=fposmod((i>>1)/(18. if i<36 else 3.)+direction*elapsed*speed/distance_m,1.)
  q=route_point(route,t)
  tangent=(route_point(route,t+.0001)-q).normalized()*direction
  q+=Vector2(tangent.y,-tangent.x)*2.1
  lift+=route*.012
 else:
  # Round the ends of the two-way service loop at walking speed.
  var radius=2.04
  var length_m=594.
  var lap=2.*(length_m+PI*radius)
  var dist=fposmod(elapsed*4.6+(i-54)*lap/12.,lap)
  var side=1. if dist<lap*.5 else -1.
  var u=fposmod(dist,lap*.5)
  var a=maxf(0.,u-length_m)/radius
  tangent=Vector2(-sin(a),cos(a))*side
  q=Vector2(-34.,0.)+Vector2(radius*cos(a),minf(u,length_m)-length_m*.5+radius*sin(a))*side
  lift=.025
 var nose=q+tangent*2.
 var tail=q-tangent*2.
 var pitch=atan2(height(nose.x,nose.y)-height(tail.x,tail.y),4.)
 car.position=Vector3(q.x,height(q.x,q.y)+lift,q.y)
 car.rotation=Vector3(pitch,atan2(-tangent.x,-tangent.y),0.)

func move_traffic():
 fleet_material.set_shader_parameter("flash",1. if fmod(elapsed,1.2)<.085 else 0.)
 fleet_material.set_shader_parameter("beacon",1. if fmod(elapsed,1.4)<.19 else .08)
 for i in traffic_nodes.size():
  var level=i>>1
  var direction=-1. if level%2 else 1.
  var rx=[330.,1220.,3240.,5220.,8520.,10800.,13200.,15700.,18200.][level]
  var rz=[1150.,1660.,3610.,6480.,7820.,12300.,13700.,16900.,18400.][level]
  var a=elapsed*direction*(63.+level*17.)/rz+i*PI+level*.76
  var x=rx*cos(a)
  var z=rz*sin(a)
  var h=230.+level*315.+(54.+level*38.)*sin(2.*a)
  var plane=traffic_nodes[i]
  plane.position=Vector3(x,maxf(h,height(x,z)+159.),z)
  plane.rotation=Vector3(0,atan2(direction*rx*sin(a),-direction*rz*cos(a)),direction*.095)
 for i in cars.size():drive(cars[i],i)
 for i in sea_ships.size():sail_ship(sea_ships[i],i)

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
