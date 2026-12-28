extends Node3D
const Flight=preload("res://flight.gd")
const TYPES=["Martı","Kırlangıç","Turna","Kuzgun","Alaca","Poyraz","Şimşek","Anka"]
const ERAS=["Planör","Çift kanat","Radyal motor","Tek kanat","Yarış uçağı","Turbojet","Süpersonik","Delta jet"]
const JOBS=[
 ["Yerden kesil","Pistten kalk ve 20 m yüksekliğe ulaş.",500],
 ["İlk sefer","Havada 800 m yol al.",550],
 ["Bulut yolu","Deniz seviyesinden 160 m yüksekliğe tırman.",600],
 ["Posta hattı","Üç altın halkadan sırayla geç.",750],
 ["Alçak geçiş","Yerden 8–45 m yüksekte toplam 450 m uç.",800],
 ["Yamaç rüzgârı","Yan rüzgârda üç halkadan geç.",850],
 ["Sessiz kanat","Martı planörüyle 1.500 m süzül.",950],
 ["Son yaklaşma","Havadan başla ve çim piste in.",1000],
 ["Sabah ekspresi","Düz uçuşta 210 km/sa hıza ulaş.",1200],
 ["Dağ postası","Dört halkadan geçerek dağ hattını tamamla.",1300],
 ["Kırık pusula","Fırtınada 400 m irtifaya ulaş.",1400],
 ["Güvenli dönüş","Motor kapalıyken piste yumuşak iniş yap.",1500],
 ["Jet çağı","500 km/sa hıza ulaş.",1600],
 ["Göğe doğru","1.200 m irtifaya tırman.",1800],
 ["Fırtına hattı","Fırtınada 3 km uç ve gövdeyi koru.",1900],
 ["Ufuk çizgisi","Düz uçuşta 950 km/sa hıza ulaş.",2300]]
const COST=[0,0,850,1450,2100,2900,3650,4600]
const LABELS=["Motor","Kanat","Gövde","Depo","Kaplama","Kumanda","Amortisör"]
const DESC=["Daha fazla itki • daha ağır","Alan artar • kanat genişler","Daha hafif iskelet","Ek yakıt • daha ağır","Daha az sürükleme","Daha hızlı tepki","Daha sert inişlere dayanır"]
var world=preload("res://world.gd").new()
var plane=preload("res://Swift.glb").instantiate()
var cam=Camera3D.new()
var hud=preload("res://hud.gd").new()
var sound=preload("res://sound.gd").new()
var f=Flight.new()
const Contract=preload("res://contracts.gd")
var contract
var completed=[]
var task=0
var state='home'
var job=0
var can_resume=true
var unlocked=0
var fleet=[0,1]
var frame=1
var parts=[0,0,0,0,0,0,0]
var cash=450
var best=0
var stats=[]
var mode=0
var preset=2
var muted=false
var camera_id=0
var orbit=.96
var elevation=.242
var radius=11.9
var stick=Vector2.ZERO
var sim_time=0.
var flying_dist=0.
var low_dist=0.
var gate=0
var gates=[]
var win=false
var earned=0
var result=''
var notice=''
var notify_left=0.
var timeline=[]
var playback=0.
var prev_air=false
var weather_id=0
const ZONES=["Çam Vadisi","Kar Sırtı","Kıyı Şeridi","Bozkır","Kuleler","Kum Denizi","Adalar","Buz Burnu"]
var zone=0
var gyro=false
var events=0
var target_gear=1.
var blades=[]
var burner
var glass_surfaces=[]
func bind_aircraft_surfaces():
 burner=plane.get_node("Burner")
 for node in plane.get_children():
  if node is MeshInstance3D and node.mesh:
   for slot in node.mesh.get_surface_count():
    var mat=node.mesh.surface_get_material(slot)
    if mat and mat.resource_name=="Glass":
     glass_surfaces.append([node,slot])

func set_glass_override(material:Material):
 for surface in glass_surfaces:
  surface[0].set_surface_override_material(surface[1],material)

func bind_rotor(rotor):
 active_rotor=plane.get_node(rotor)
 for blade in blades:
  blade.mesh=active_rotor.mesh
  blade.position=active_rotor.position

func update_burner():
 burner.visible=frame==7 and f.rpm>.86
 burner.scale.z=1.+.046*sin(sim_time*80.)

func _ready():
 for j in 8:stats.append([0,0,0])
 load_state()
 add_child(world)
 add_child(plane)
 prepare_surfaces()
 bind_aircraft_surfaces()
 var prop=plane.get_node("Prop")
 for j in 7:
  var ghost=MeshInstance3D.new()
  ghost.mesh=prop.mesh
  ghost.position=prop.position
  ghost.name="Blur"+str(j)
  ghost.visible=false
  ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var translucent=StandardMaterial3D.new()
  translucent.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  translucent.albedo_color=Color(.74,.54,.33,.102)
  ghost.material_override=translucent
  blades.append(ghost)
  plane.add_child(ghost)
 add_child(cam)
 cam.far=12800.
 cam.near=.045
 cam.current=true
 hud.game=self
 add_child(hud)
 add_child(sound)
 alert=preload("res://alerts.gd").new()
 add_child(alert)
 apply_settings()
 world.sector(zone)
 configure()
 home_camera()
 if OS.has_feature("mobile"):DisplayServer.screen_set_keep_on(true)
func prepare_surfaces():
 var grain=FastNoiseLite.new()
 grain.frequency=.116
 grain.fractal_octaves=3
 var img=grain.get_seamless_image(256,256)
 img.generate_mipmaps()
 var surface=ImageTexture.create_from_image(img)
 for part in plane.get_children():
  if not part is MeshInstance3D:continue
  for i in part.mesh.get_surface_count():
   var m=part.mesh.surface_get_material(i)
   if not m or m.resource_name in ['Glass','Burn','Black']:continue
   m.uv1_triplanar=true
   m.uv1_scale=Vector3(1.5,1.5,1.5)
   if m.resource_name in ['Oak','Maple']:m.uv1_scale=Vector3(8,.46,1.4)
   m.roughness_texture=surface
   m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
   m.roughness=minf(1.,m.roughness*1.64)
   if m.resource_name in ["Canvas","Oak","Maple","Leather","Tyre"]:
    m.ao_enabled=true
    m.ao_texture=surface
    m.ao_light_affect=.21
func load_state():
 var c=ConfigFile.new()
 if c.load('user://aerion.cfg')!=OK:return
 for k in ['cash','unlocked','fleet','frame','parts','best','mode','preset','muted','stats','palette','weather_id','gyro','zone','completed','can_resume']:
  set(k,c.get_value('profile',k,get(k)))
 job=unlocked
func save():
 var c=ConfigFile.new()
 for k in ['cash','unlocked','fleet','frame','parts','best','mode','preset','muted','stats','palette','weather_id','gyro','zone','completed','can_resume']:
  c.set_value('profile',k,get(k))
 if c.save('user://aerion.cfg')!=OK:toast('Kayıt yazılamadı')
func toast(msg):
 notice=msg
 notify_left=2.6
func apply_settings():
 var vp=get_viewport()
 var mobile=OS.has_feature("mobile")
 vp.scaling_3d_scale=[.46,.55,.64,.71,.78][preset] if mobile else [.57,.71,.9,1.,1.][preset]
 vp.msaa_3d=[0,0,0,1,1][preset] if mobile else [0,0,1,1,2][preset]
 world.set_quality(preset)
 world.solar.shadow_enabled=preset>0
 if preset>0:
  world.solar.directional_shadow_max_distance=([0,55,85,112,145] if mobile else [0,67,115,170,225])[preset]
 Engine.max_fps=30 if preset<=2 and OS.has_feature("mobile") else 60
func set_weather(i):
 world.weather([.84,.07,.54][i],[0.,0.,.88][i])
const PAINT=["a51f18","0e4874","236247","eaa325","26343e","e9dfbb","ff531b","146470","562637","e3e6ed","655487","155cb4","90ad3e","b46930","323268","9c1849","63bccc","1e2024"]
const LIVERY=["Mercan","Okyanus","Orman","Kehribar","Grafit","Fildişi","Volkan","Lagün","Bordo","Kutup","Lavanta","Kobalt","Fıstık","Bakır","Gece","Vişne","Buz","Karbon"]
var preview=1
var swatch=0
var palette=[5,0,1,2,6,9,4,17]
var confirm=false
var motor_demo=false
var active_rotor
var alert
var breakdown
var damage_note=""
var at_impact=[]
func price(i):
 return 90+35*(i%6)
func configure():
 var idx=preview if state=='fleet' else frame
 var color=swatch if state=='paintshop' else palette[idx]
 f=Flight.new()
 var mods=parts.duplicate()
 if motor_demo and state=='garage':mods[0]=mini(5,mods[0]+1)
 if idx==0:mods[0]=0
 f.setup(idx,mods)
 plane.visible=true
 plane.position=Vector3(0,1.425,0)
 plane.rotation=Vector3(.135,0,0)
 var lv=mods[0]
 var rotor=["Prop","Prop","Rotor3","Rotor3","Rotor4","Rotor5"][lv]
 bind_rotor(rotor)
 for p in plane.get_children():
  var n=str(p.name)
  p.visible=false
  match n:
   'Cockpit':p.visible=idx<5
   'Keel','Upper','Lower','Port','Starboard','Tail','Mark','Mark_001','Mark.001':p.visible=idx==1
   'Elevator','Rudder':p.visible=idx in [1,3,4]
   'Radial':p.visible=idx>0 and idx<5
   'Cowl':p.visible=idx in [2,4]
   'Canopy':p.visible=idx==4
   'Fairing':p.visible=idx in [3,4]
   'JetHull','Twin','Delta','Fin':p.visible=idx==7
   'Tint':p.visible=idx>=5
   'Tank':p.visible=parts[3]>0 and idx>0
   'Pilot':p.visible=idx<4
   'Struts','Wheel0','Wheel1':p.visible=idx!=0
   'Wheel2':p.visible=true
  if n==rotor:p.visible=idx>0 and idx<5
  if n.begins_with('Body') or n.begins_with('Span'):p.visible=n.ends_with(str(idx))
  if n.begins_with("Needle"):p.visible=idx<5
  if n.begins_with('Motor'):p.visible=idx in [1,2,3,4] and int(n.right(1))<=lv
  if n.begins_with('Boost'):p.visible=idx>=5 and int(n.right(1))<=lv
  if n in ['Upper','Lower','Delta','Fin','Mark','Mark_001'] or n.begins_with('Span'):
   p.scale.x=1.+mods[1]*.069
  if n in ['Port','Starboard']:p.position.x=sign(p.position.x)*3.18*(1.+mods[1]*.069)
  if p.visible and p is MeshInstance3D:
   for j in p.mesh.get_surface_count():
    var mat=p.mesh.surface_get_material(j)
    if not mat:continue
    if mat.resource_name=='Lacquer' or (mat.resource_name=='Alloy' and idx>=5 and n in ['JetHull','Delta','Body5','Body6','Span5','Span6','Twin']):
     var m=mat.duplicate()
     m.albedo_color=Color(PAINT[color])
     m.roughness=.67-mods[4]*.057
     if idx>=5:m.metallic=.36
     p.set_surface_override_material(j,m)
 active_rotor.scale=Vector3.ONE*(1.+lv*.014)
 active_rotor.rotation.z=.42
 target_gear=1.
 plane.get_node('Struts').scale.y=1.
 for j in 3:plane.get_node('Wheel'+str(j)).position.y=-1.16 if j<2 else -.55
 set_weather(weather_id)
func home_camera():
 var idx=preview if state=='fleet' else frame
 var focus=Vector3(0,1.74,.47 if idx<5 else -.12)
 var d=Vector3(sin(orbit)*cos(elevation),sin(elevation),cos(orbit)*cos(elevation))
 var side=state in ['garage','fleet','paintshop']
 var dist=radius*(1.22 if idx==0 else 1.)*(1.14 if side else 1.)
 if motor_demo:
  dist=6.6
  focus=Vector3(0,1.5,-1.5 if idx<5 else .7)
 cam.position=focus+d*dist
 cam.position.y=maxf(.39,cam.position.y)
 cam.fov=46
 cam.look_at(focus)
 if side:cam.position-=cam.basis.x*dist*.237
func clear_wreck():
 if breakdown:
  breakdown.queue_free()
  breakdown=null
 alert.reset()
 plane.visible=true
func clear_contract():
 clear_wreck()
 if contract:
  contract.queue_free()
  contract=null
func menu(which='home'):
 clear_contract()
 state=which
 preview=frame
 swatch=palette[frame]
 confirm=false
 motor_demo=false
 if state in ['fleet','garage','paintshop']:
  orbit=2.38
  elevation=.36
  radius=12.5
 world.sector(zone)
 hud.release()
 for g in gates:g.queue_free()
 gates.clear()
 configure()
 home_camera()
func resume_profile():
 if not can_resume:return
 can_resume=false
 fleet=[0,1,3]
 frame=3
 palette[3]=2
 parts=[4,0,0,0,0,0,0]
 cash=1118
 job=3
 unlocked=3
 best=800
 menu()
 save()
 toast("Kuzgun hazır   •   4. görev açıldı")
func launch():
 clear_contract()
 for g in gates:g.queue_free()
 gates.clear()
 if job==6:frame=0
 if job>=0:world.sector([0,0,1,0,3,0,2,0,3,1,4,0,5,1,6,7][job])
 else:world.sector(zone)

 if frame==0 and job not in [-1,6,7,11]:frame=1
 configure()
 state='fly'
 stick=Vector2.ZERO
 gate=0
 flying_dist=0
 low_dist=0
 timeline.clear()
 camera_id=0
 win=false
 earned=0
 events=0
 prev_air=f.airborne
 f.throttle=1. if frame else 0.
 if job in [7,11]:
  set_weather(0)
  f.pos=Vector3(0,54,875)
  f.vel.z=-maxf(32.,sqrt(f.mass*9.81/(f.area*.62))*1.38)
  f.airborne=true
  f.pitch=-.07
  f.throttle=0.
  prev_air=true
 if job==-2:
  contract=Contract.new()
  add_child(contract)
  contract.begin(self)
  if task==11:set_weather(2)
 if job in [5,10,14]:set_weather(2)
 if job in [8,9]:set_weather(1)
 if job in [3,5,9]:
  for i in (4 if job==9 else 3):
   var g=MeshInstance3D.new()
   g.mesh=TorusMesh.new()
   g.mesh.inner_radius=41.
   g.mesh.outer_radius=43.
   g.rotation.x=PI/2
   var m=StandardMaterial3D.new()
   m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   m.albedo_color=Color('ffb52d')
   g.material_override=m
   add_child(g)
   var z=-200-i*346
   var x=0 if job==3 else [0,52,-36,-150][i]
   g.position=Vector3(x,maxf(world.height(x,z)+70,57+i*41),z)
   gates.append(g)
 sync_camera(.1,true)
 toast("Gaz tam • Kalkış için sağ çubuğu yukarı it" if not f.airborne else 'Burnu hafif aşağıda tut')
func finish(reason,ok=false):
 if state!='fly':return
 can_resume=false
 result=reason
 win=ok
 state='end'
 at_impact=[f.pos,f.pitch,f.roll,f.heading]
 alert.reset()
 damage_note=""
 if f.crash!="" and f.pos.is_finite() and f.crash!="Uçuş kesildi":
  state='impact'
  breakdown=preload('res://impact.gd').new()
  add_child(breakdown)
  breakdown.start(self)
  var tip="Daha erken düzleş"
  if f.stall or f.loss>.18:tip="Tutunma kaybı • Hızını koru"
  elif absf(f.roll)>.38:tip="Yere yakın yatışı azalt"
  elif f.gear<.88:tip="İniş takımını aç"
  elif f.crash.contains("çarptın"):tip="Engelden daha erken uzaklaş"
  damage_note="%d km/sa   •   %.1f m/sn düşüş   •   "%[f.speed*3.6,maxf(0,-f.impact.y)]+tip
 hud.release()
 best=maxi(best,int(flying_dist))
 stats[frame][0]+=int(f.t)
 stats[frame][1]+=int(flying_dist)
 stats[frame][2]+=int(not f.crash.is_empty())
 earned=mini(975,int(flying_dist*.135))
 if ok and contract:
  earned+=contract.reward()
 elif ok:
  earned+=JOBS[job][2]
  unlocked=mini(15,maxi(unlocked,job+1))
 cash+=earned
 save()
func mission(dt):
 if f.airborne:
  flying_dist+=f.vel.length()*dt
  if f.agl>8 and f.agl<45:low_dist+=f.vel.length()*dt
 if f.crash!='':
  finish(f.crash)
  return
 if maxf(absf(f.pos.x),absf(f.pos.z))>5900:
  finish('Bölge sınırı')
  return
 if f.agl<28 or (world.region==4 and f.agl<210):
  var hit=world.collision(f.pos)
  if hit!="":
   f.crash=hit
   finish(hit)
   return
 if contract:
  contract.tick(self,dt)
  return
 var done=false
 match job:
  0:done=f.agl>20
  1:done=flying_dist>800
  2:done=f.pos.y>=160
  3,5,9:
   if gate<gates.size() and f.pos.distance_to(gates[gate].position)<41:
    gates[gate].visible=false
    gate+=1
    done=gate==gates.size()
    toast("Halka %d / %d"%[gate,gates.size()])
  4:done=low_dist>450
  6:done=flying_dist>=1500
  7,11:
   if prev_air and not f.airborne:
    done=absf(f.pos.x)<15 and absf(f.pos.z)<650 and (job==7 or f.touch_speed<3.8)
    if not done:finish('Pist dışı veya sert iniş')
  8,15:done=f.speed*3.6>=(210 if job==8 else 950) and absf(f.vel.y)<8 and f.airborne
  10:done=f.pos.y>=400
  12:done=f.speed*3.6>=500 and f.airborne
  13:done=f.pos.y>=1200
  14:done=flying_dist>3000 and f.health>.8
 prev_air=f.airborne
 if done:finish("Görev tamamlandı",true)
func animate_aircraft(dt):
 plane.global_transform=Transform3D(f.orientation(),f.pos)
 var vib=.004*f.rpm+.062*f.buffet+.012*world.storm
 plane.position.y+=sin(sim_time*87)*vib-f.compression
 plane.rotate_object_local(Vector3.BACK,f.buffet*.024*sin(sim_time*36))
 var prop=active_rotor
 prop.rotate_z(dt*(3.+f.rpm*123.))
 for j in blades.size():
  var blade=blades[j]
  blade.visible=prop.visible and f.rpm>.25 and preset>=1
  blade.rotation.z=prop.rotation.z+(j+1)*.39
  blade.scale=prop.scale
 var displays=[f.fuel,f.speed/90.,f.pos.y/1100.,f.rpm,(f.vel.y+22.)/44.]
 for j in 5:plane.get_node('Needle'+str(j)).rotation.z=2.44-clampf(displays[j],0.,1.)*4.88
 update_burner()
 plane.get_node('Pilot').rotation.z=-f.control.x*.32
 plane.get_node('Elevator').rotation.x=f.control.y*.41
 plane.get_node('Rudder').rotation.y=-f.control.x*.4
 for i in 2:plane.get_node(['Port','Starboard'][i]).rotation.x=f.control.x*(.48 if i else -.48)+.45*f.flap_position
 for i in 3:
  var w=plane.get_node('Wheel'+str(i))
  w.rotation.x=-f.tire
  w.visible=f.gear>.12 and (frame!=0 or i==2)
  w.position.y=lerpf(-.18,-1.16 if i<2 else -.55,f.gear)
 plane.get_node("Struts").scale.y=maxf(.03,f.gear)
 plane.get_node("Struts").visible=f.gear>.12 and frame!=0
 plane.get_node("Pilot").visible=camera_id!=1 and frame<4
 plane.get_node("Canopy").visible=camera_id!=1 and frame==4
 plane.get_node("Tint").visible=camera_id!=1 and frame>=5
func sync_camera(dt,snap=false):
 var b=Basis.from_euler(Vector3(f.pitch*.57,f.heading,0))
 var dst=f.pos+b*Vector3(0,3.15,13.4)
 var aim=f.pos-b.z*4.+Vector3.UP*.78
 cam.fov=59.+clampf(f.speed*.067,0.,13.)
 match camera_id:
  1:
   cam.global_transform=plane.global_transform*Transform3D(Basis(Vector3.RIGHT,-.13),Vector3(0,1.19,.48) if f.jet else Vector3(0,.973,.91))
   cam.fov=81
   return
  2:
   dst=plane.to_global(Vector3(5.7,1.48,2.22))
   aim=f.pos-plane.basis.z*1.22
  3:
   dst=f.pos+Vector3(sin(orbit),.26,cos(orbit))*radius
   aim=f.pos
  4:
   dst=f.pos+b*Vector3(0,12,31)
 dst.y=maxf(world.height(dst.x,dst.z)+.72,dst.y)
 cam.position=cam.position.lerp(dst,1. if snap or camera_id in [2,3] else 1.-exp(-dt*9.))
 cam.look_at(aim)
 if camera_id==0:cam.rotate_object_local(Vector3.BACK,f.roll*.19)
func end_replay():
 state='end'
 if at_impact.is_empty():return
 f.pos=at_impact[0]
 f.pitch=at_impact[1]
 f.roll=at_impact[2]
 f.heading=at_impact[3]
 animate_aircraft(0.)
 sync_camera(.1,true)
func _physics_process(dt):
 if state=='impact':
  breakdown.tick(self,dt)
  return
 if state=='replay':
  playback+=dt*24
  if playback>=timeline.size():
   end_replay()
   return
  var t=timeline[int(playback)]
  f.pos=t[0]
  f.pitch=t[1]
  f.roll=t[2]
  f.heading=t[3]
  animate_aircraft(dt)
  sync_camera(dt,true)
  return
 if state!='fly':return
 var keys=Input
 var ctrl=stick+Vector2(float(keys.is_key_pressed(KEY_RIGHT) or keys.is_key_pressed(KEY_D))-float(keys.is_key_pressed(KEY_LEFT) or keys.is_key_pressed(KEY_A)),float(keys.is_key_pressed(KEY_UP) or keys.is_key_pressed(KEY_W))-float(keys.is_key_pressed(KEY_DOWN) or keys.is_key_pressed(KEY_S)))
 if not Input.get_connected_joypads().is_empty():
  var pad=Input.get_connected_joypads()[0]
  var vector=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),-Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
  if vector.length()>.14:ctrl+=vector
  f.throttle=clampf(f.throttle+dt*(Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)),0.,1.)
 if gyro:
  var v=Input.get_gravity()
  if v.length()>2:ctrl+=Vector2(v.x*.18,(v.y+6.)*.14)
 ctrl=ctrl.limit_length()
 f.yaw=float(keys.is_key_pressed(KEY_E))-float(keys.is_key_pressed(KEY_Q))
 f.throttle=clampf(f.throttle+dt*(float(keys.is_key_pressed(KEY_SHIFT))-float(keys.is_key_pressed(KEY_CTRL))),0.,1.)
 if job==11 or frame==0:f.throttle=0.
 if f.brake or keys.is_key_pressed(KEY_SPACE):f.throttle=0.
 f.control=ctrl
 f.gear=move_toward(f.gear,target_gear,dt*.64)
 var wind=Vector3((.23 if mode==0 else 1.)+world.storm*(4.+sin(f.t)*2.),world.storm*sin(f.t*2.3)*1.7,1.6)
 f.step(dt,ctrl,maxf(-12,world.height(f.pos.x,f.pos.z)),wind,mode)
 if not f.pos.is_finite():
  finish("Uçuş kesildi")
  return
 events+=1
 if events%2==0:
  timeline.append([f.pos,f.pitch,f.roll,f.heading])
  if timeline.size()>450:timeline.pop_front()
 alert.tick(self,dt)
 animate_aircraft(dt)
 sync_camera(dt)
 mission(dt)
func _process(dt):
 sim_time+=dt
 notify_left-=dt
 if state in ['home','garage','fleet','jobs','settings','contracts','paintshop']:
  home_camera()
 if motor_demo and state=='garage':active_rotor.rotate_z(dt*2.)
 if state=='fly' and job==-1:
  if events%6==0:world.weather(.5+.46*cos(f.t*.011+(PI if weather_id==1 else 0.)),[0.,0.,.85][weather_id])
 if state=='impact':notify_left=0.
 if state!='pause':
  world.tick(dt,cam.position,Vector3(3,0,1))
 sound.update(f,not muted and state=='fly',camera_id==1)
 hud.queue_redraw()
func _notification(what):
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and state!="home":
  if state=="fly":hud.action("pause")
  elif state=="pause":hud.action("resume")
  else:menu()
 elif what==NOTIFICATION_WM_GO_BACK_REQUEST:get_tree().quit()
 if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  if state=='fly':
   state='pause'
   hud.release()
