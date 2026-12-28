extends Node3D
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
  if not part.visible:continue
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
 var cards=51 if g.preset>1 else 26
 if OS.has_feature("mobile"):cards=32 if g.preset>1 else 18
 for i in cards:
  var p=MeshInstance3D.new()
  p.mesh=quad
  p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var m=ShaderMaterial.new()
  m.shader=preload("res://plume.gdshader")
  m.set_shader_parameter("noise_tex",g.world.grain)
  m.set_shader_parameter("seed",rng.randf())
  p.material_override=m
  add_child(p)
  p.visible=false
  var flame=fire and i%3==0
  if flame:m.render_priority=1
  var delay=0. if i<13 else rng.randf_range(.1,2.6)
  var duration=rng.randf_range(.33,.83) if flame else rng.randf_range(1.15,2.65)
  var v=Vector3(rng.randf_range(-1.,1.),rng.randf_range(.38,1.7),rng.randf_range(-1.,1.))
  if i<13:v*=3.7*force
  if water:v.y*=2.4
  puffs.append([p,delay,duration,v,flame,origin])
 add_child(flash)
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
  var color=Color('edfaff') if water else (Color('382f2b') if fire else Color('a79070'))
  if puff[4]:color=Color(1.8,1.35,.58).lerp(Color("db390c"),u)
  m.set_shader_parameter("age",u)
  m.set_shader_parameter("tint",Vector3(color.r,color.g,color.b))
  m.set_shader_parameter("power",(1.-u)*(.94 if puff[4] else .43))
 flash.position=follow.position+Vector3.UP*2
 flash.light_energy=(7.*exp(-clock*3.6)+.78*(1.+sin(clock*26.))) if fire else 0.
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
