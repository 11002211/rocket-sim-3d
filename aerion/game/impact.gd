extends Node3D
# main.gd preloads this script before launch. Bind only the main scene,
# including when a SceneTree test adds it after the preload.
static func _static_init():
 if not Engine.is_editor_hint():_install.call_deferred()

static func _install():
 var tree=Engine.get_main_loop() as SceneTree
 if not tree:return
 tree.root.child_entered_tree.connect(_attach)
 for child in tree.root.get_children():_attach(child)

static func _attach(node):
 var script=node.get_script()
 if script and script.resource_path=="res://main.gd":
  node.add_child.call_deferred(SkyLink.new())

class Plume:
 static func illuminate(mat,w):
  for key in ["sun","sun_color","storm"]:
   mat.set_shader_parameter(key,w.sunlight[key])

 static func card(parent,quad,w,kind,seed_value,tint_value):
  var p=MeshInstance3D.new()
  p.mesh=quad
  p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var m=ShaderMaterial.new()
  m.shader=preload("res://plume.gdshader")
  m.set_shader_parameter("noise_tex",w.grain)
  m.set_shader_parameter("seed",seed_value)
  m.set_shader_parameter("mode",kind)
  m.set_shader_parameter("tint",tint_value)
  illuminate(m,w)
  if kind==1:m.render_priority=1
  p.material_override=m
  parent.add_child(p)
  return p

# One instanced batch of narrow solid streaks, independent of the billboard budget.
class Sparks extends MultiMeshInstance3D:
 var jets=[]
 var rising=false
 func setup(direction:Vector3,embers:bool):
  rising=embers
  cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var mesh=BoxMesh.new()
  var mat=StandardMaterial3D.new()
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.vertex_color_use_as_albedo=true
  mesh.material=mat
  multimesh=MultiMesh.new()
  multimesh.transform_format=MultiMesh.TRANSFORM_3D
  multimesh.use_colors=true
  multimesh.mesh=mesh
  multimesh.instance_count=24 if rising else 38
  var random=RandomNumberGenerator.new()
  random.seed=7351
  for i in multimesh.instance_count:
   var v=Vector3(random.randf_range(-1.,1.),random.randf_range(.22,1.),random.randf_range(-1.,1.))
   if rising:v=v*Vector3(4.,11.,4.)+Vector3.UP*4.
   else:v=v*Vector3(8.,9.,8.)+direction*random.randf_range(6.,24.)
   jets.append([v,random.randf(),random.randf_range(.46,1.12)])
  advance(0.)

 func advance(t):
  if not rising and t>1.4:
   visible=false
   return
  for i in jets.size():
   var jet=jets[i]
   var u=fposmod(t*.53+jet[1],1.) if rising else (t-.19*jet[1])/jet[2]
   if u<0. or u>=1.:
    multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO))
    continue
   var v:Vector3=jet[0]
   var age=u*(1.9 if rising else jet[2])
   var pos=v*age
   if rising:
    pos.x+=1.5*sin(i+age*3.)+age*1.3
   else:
    pos.y-=9.8*age*age
    v.y-=19.6*age
   var width=(.086 if rising else .043)*(1.-.7*u)
   var size=Vector3(width,width,(.46 if rising else 1.12)*(1.-.83*u))
   var axis=Vector3.RIGHT if absf(v.normalized().y)>.98 else Vector3.UP
   var basis=Basis.looking_at(v,axis).scaled_local(size)
   multimesh.set_instance_transform(i,Transform3D(basis,pos))
   multimesh.set_instance_color(i,Color(1.,.91,.42).lerp(Color(.86,.095,.009),u))

class SkyLink extends Node:
 var lighting
 var source
 var cards=[]
 var embers
 var elapsed=0.
 func _ready():
  process_priority=10
  print_verbose("AERION sky and fire link ready")

 func _process(dt):
  var g=get_parent()
  var w=g.world
  if not is_same(lighting,w.sunlight):
   lighting=w.sunlight
   for key in lighting:w.sky_mat.set_shader_parameter(key,lighting[key])
   w.sky_mat.set_shader_parameter("cloud_drift",w.CLOUD_DRIFT)
   w.sky_mat.set_shader_parameter("cloud_scale",w.CLOUD_SCALE)
   var fog=w.env.fog_light_color
   w.sky_mat.set_shader_parameter("fog_color",Vector3(fog.r,fog.g,fog.b))
   w.sky_mat.set_shader_parameter("fog_scatter",w.env.fog_sun_scatter)
   if is_instance_valid(source):
    for p in cards:Plume.illuminate(p.material_override,w)
  var contract=g.contract
  if not is_instance_valid(contract) or contract.kind!=2 or contract.targets.is_empty():return
  var target=contract.targets[0]
  if not is_instance_valid(target):return
  if not is_instance_valid(source) or source!=target:ignite(target,w)
  if g.state!="fly":return
  elapsed+=dt
  embers.advance(elapsed)
  for i in cards.size():
   var p=cards[i]
   var flame=i<9
   var u=fposmod(elapsed*(1.16 if flame else .176)+i*.618034,1.)
   var angle=i*2.4
   var radius=9. if flame else 6.+u*3.
   var pos=Vector3(cos(angle)*radius,0.,sin(angle)*radius)
   if flame:
    pos.y=3.+9.*u
    pos.x+=sin(elapsed*11.+i)*.84
    p.scale=Vector3(11.,19.,1.)*(1.-.28*u+.083*sin(elapsed*19.+i))
   else:
    pos+=Vector3(19.*u*u+2.*sin(i+u*7.),8.+83.*u,4.*u)
    p.scale=Vector3.ONE*(19.+42.*u)
   p.position=pos
   var m=p.material_override
   m.set_shader_parameter("age",u)
   m.set_shader_parameter("power",smoothstep(0.,.12,u)*(1.-smoothstep(.62,1.,u))*(1. if flame else .77))

 func ignite(target,w):
  source=target
  cards.clear()
  elapsed=0.
  # Only the decorative meshes on the smoke-line target. Keep the ring and target.
  for part in target.get_children():
   if part is MeshInstance3D and part.mesh is SphereMesh:
    part.hide()
    part.queue_free()
  var quad=QuadMesh.new()
  quad.size=Vector2.ONE
  for i in 21:
   var p=Plume.card(target,quad,w,1 if i<9 else 0,i*.137,Vector3(.175,.182,.202))
   p.extra_cull_margin=4.
   cards.append(p)
  embers=Sparks.new()
  target.add_child(embers)
  embers.setup(Vector3.ZERO,true)

var sparks
var clock=0.
var pieces=[]
var puffs=[]
var flash=OmniLight3D.new()
var origin
var water
var fire
var rng=RandomNumberGenerator.new()
var follow
var focus
var cam_start
var offset
var force
func start(g):
 var f=g.f
 origin=f.pos
 focus=origin
 water=f.crash.begins_with("Suya")
 var velocity=f.impact.limit_length(68.)
 force=clampf(velocity.length()/41.+absf(velocity.y)/25.,.35,1.75)
 fire=not water and f.fuel>.04 and f.frame>0 and (force>.67 or f.crash.contains("çarptın"))
 cam_start=g.cam.position
 var track=Vector3(velocity.x,0,velocity.z).normalized()
 if track.length()<.01:track=Vector3.FORWARD
 offset=(track.cross(Vector3.UP)*.8-track*.67)*12.+Vector3.UP*5.5
 if cam_start.distance_to(origin)<6:cam_start=origin+offset
 rng.seed=int(f.t*840.)+28
 var shell=Node3D.new()
 add_child(shell)
 shell.global_transform=g.plane.global_transform
 follow=shell
 var drift=velocity*.52
 drift.y=maxf(.8,-velocity.y*.13)
 pieces.append([shell,drift,Vector3(.67,.24,.54)*force,.57])
 var chip=BoxMesh.new()
 chip.size=Vector3(.09,.045,.42)
 var upper
 for part in g.plane.get_children():
  if not part is MeshInstance3D or not part.visible:continue
  var n=str(part.name)
  if n.begins_with("Needle") or n.begins_with("Blur") or n in ["Burner","Pilot"]:continue
  var loose=n in ["Upper","Wheel0","Wheel1","Wheel2","Twin","Prop","Struts","Tail","Radial","Tint","Canopy","Rudder","Fairing"] or n.begins_with("Motor") or n.begins_with("Rotor")
  var copy=MeshInstance3D.new()
  copy.mesh=part.mesh
  for j in part.mesh.get_surface_count():
   var mat=part.get_surface_override_material(j)
   if mat:copy.set_surface_override_material(j,mat)
  if n=="Upper":upper=copy
  if n.begins_with("Mark") and upper:
   upper.add_child(copy)
   copy.global_transform=part.global_transform
   continue
  if loose or n.begins_with("Span") or n=="Delta":
   add_child(copy)
   copy.global_transform=part.global_transform
   launch(copy,velocity,false)
  else:
   shell.add_child(copy)
   copy.transform=part.transform
 for i in (32 if g.preset>0 else 14):
  var item=MeshInstance3D.new()
  item.mesh=chip
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(["a73723","15232c","e2cfaa","c7c7bb","ff8024"][i%5])
  item.material_override=m
  add_child(item)
  item.position=origin+Vector3(rng.randf_range(-2,2),.41,rng.randf_range(-1,1))
  item.scale=Vector3.ONE*rng.randf_range(.5,2.3)
  launch(item,velocity,true)
 g.plane.visible=false
 var quad=QuadMesh.new()
 quad.size=Vector2.ONE
 var cards=32 if g.preset>1 else 18
 var tint=Vector3(.91,.97,1.) if water else (Vector3(.19,.18,.18) if fire else Vector3(.67,.56,.42))
 for i in cards:
  var flame=fire and i%3==0
  var p=Plume.card(self,quad,g.world,2 if water else (1 if flame else 0),rng.randf(),tint)
  p.visible=false
  var delay=0. if i<13 else rng.randf_range(.1,2.6)
  var duration=rng.randf_range(.33,.83) if flame else rng.randf_range(1.15,2.65)
  var v=Vector3(rng.randf_range(-1.,1.),rng.randf_range(.38,1.7),rng.randf_range(-1.,1.))
  if i<13:v*=3.7*force
  if water:v.y*=2.4
  puffs.append([p,delay,duration,v,flame,origin])
 if not water:
  sparks=Sparks.new()
  add_child(sparks)
  sparks.position=origin+Vector3.UP*.54
  sparks.setup(track,false)
 add_child(flash)
 flash.shadow_enabled=false
 flash.light_color=Color("ff9437")
 flash.omni_range=17.
 flash.position=origin+Vector3.UP*2.
 flash.light_energy=0.
 if not g.muted and AudioServer.get_driver_name()!="Dummy":bang()
func launch(p,v,small):
 var d=Vector3(rng.randf_range(-1.,1.),rng.randf_range(.26,1.1),rng.randf_range(-1.,1.))
 var kick=v*rng.randf_range(.12,.65)+d*(10. if small else 5.)*force
 kick.y=absf(kick.y)*.65
 pieces.append([p,kick,d*rng.randf_range(2.,7.),.13 if small else .32])
func tick(g,dt):
 clock+=dt
 if sparks and sparks.visible:sparks.advance(clock)
 var step=dt*(.45 if clock<.66 else 1.)
 for item in pieces:
  var node=item[0]
  var v=item[1]
  v.y-=step*12.
  node.position+=step*v
  var floor_y=maxf(-12.,g.world.height(node.position.x,node.position.z))+item[3]
  if node.position.y<floor_y:
   node.position.y=floor_y
   v.y=absf(v.y)*.28 if v.y< -1.3 else 0.
   v*=exp(-step*(5. if water else 2.2))
   item[2]*=exp(-step*3.4)
  node.rotation+=item[2]*step
  item[1]=v
 focus=focus.lerp(follow.position,.13)
 for puff in puffs:
  var p=puff[0]
  var u=(clock-puff[1])/puff[2]
  p.visible=u>=0 and u<1.
  if not p.visible:
   if u<0:puff[5]=follow.position
   continue
  var m=p.material_override
  var size=(2.+sqrt(u)*6.)*minf(1.45,force)
  if puff[4]:size*=.76
  p.scale=Vector3.ONE*size
  p.position=puff[5]+puff[3]*u*puff[2]+Vector3.UP*(2.2*u)+Vector3.RIGHT*u
  m.set_shader_parameter("age",u)
  m.set_shader_parameter("power",(1.-u)*(.94 if puff[4] else .43))
 flash.position=follow.position+Vector3.UP*2
 if fire:
  var flicker=.5+.29*sin(clock*25.)+.21*sin(clock*43.+.8)
  flash.light_color=Color("ff641b").lerp(Color("ffdf84"),flicker)
  flash.light_energy=(14.*exp(-clock*4.2)+1.44+2.62*flicker)*(1.-smoothstep(2.78,3.55,clock))
 var target=cam_start.lerp(focus+offset*(1.+clock*.08),smoothstep(0.,.98,clock))
 target.y=maxf(g.world.height(target.x,target.z)+1.4,target.y)
 g.cam.position=target+Vector3(cos(clock*71),sin(clock*56),0)*.21*exp(-clock*3.)
 g.cam.look_at(focus+Vector3.UP*.7)
 if clock>=3.55:g.state='end'
func bang():
 var wav=AudioStreamWAV.new()
 wav.format=AudioStreamWAV.FORMAT_16_BITS
 wav.mix_rate=22050
 var bytes=PackedByteArray()
 bytes.resize(22050*5)
 var bass=0.
 for i in 55125:
  var t=i/22050.
  var noise=rng.randf_range(-1,1)
  bass+=.075*(noise-bass)
  var x=1.85*bass*exp(-t*1.42)+.68*noise*exp(-t*13.)
  if not water:x+=.48*sin(206*t+16*(1.-exp(-t*28.)))*exp(-t*4.)
  for hit in [.123,.33,.51,.72]:
   if t>hit:x+=noise*.39*exp(-(t-hit)*35.)
  bytes.encode_s16(i*2,int(clampf(x,-.93,.93)*32000))
 wav.data=bytes
 var a=AudioStreamPlayer.new()
 a.stream=wav
 add_child(a)
 a.play()
