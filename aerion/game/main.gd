extends Node3D
const Flight=preload("res://flight.gd")
const TYPES=["Martı","Kırlangıç","Turna","Kuzgun","Alaca","Poyraz","Şimşek","Anka","Kartal","Atmaca","Gergedan","Bora"]
const ERAS=["Planör","Çift kanat","Radyal motor","Tek kanat","Yarış uçağı","Turbojet","Süpersonik","Delta jet","Amfibik","Akrobasi","Kargo jet","Hayalet jet"]
const JOBS=[
 ["Yerden kesil","Pistten kalk ve yerden 35 m’yi aş.",500],
 ["İlk sefer","Havada 1.600 m’yi aş.",550],
 ["Bulut yolu","Deniz seviyesinden 260 m yüksekliğe tırman.",600],
 ["Posta hattı","Üç altın halkadan sırayla geç.",750],
 ["Alçak geçiş","Yerden 8–45 m yüksekte 900 m’den fazla uç.",800],
 ["Yamaç rüzgârı","Yan rüzgârda üç halkadan geç.",850],
 ["Sessiz kanat","Martı planörüyle 2.400 m süzül.",950],
 ["Son yaklaşma","Havadan başla ve çim piste in.",1000],
 ["Sabah ekspresi","2,5 sn en az 210 km/sa, dikey hız 6 m/sn altında.",1200],
 ["Dağ postası","Dört halkadan geçerek dağ hattını tamamla.",1300],
 ["Kırık pusula","Fırtınada 400 m irtifaya ulaş.",1400],
 ["Güvenli dönüş","Motor kapalıyken piste yumuşak iniş yap.",1500],
 ["Jet çağı","Havada 620 km/sa hıza ulaş.",1600],
 ["Göğe doğru","1.200 m irtifaya tırman.",1800],
 ["Fırtına hattı","Fırtınada 4.500 m’yi aş, gövde %85’in üstünde kalsın.",1900],
 ["Ufuk çizgisi","Takımı topla. 3 sn en az 950 km/sa, dikey hız 6 m/sn altında.",2300],
 ["Liman devriyesi","Liman koridorundaki 4 halkadan geç.",1950],
 ["Su üstü iniş","Kartal ile denize yumuşak in ve 2 sn süzül.",2400],
 ["Akrobasi turu","Atmaca • 4 halka, en az 180 km/sa ve 30° yatış.",2700],
 ["Ağır ikmal","Gergedan ile 5 km uç, en az %60 yakıt koru.",3100],
 ["Kanyon koşusu","Yerden 60 m altında 2.200 m uç.",3400],
 ["Ses duvarı","Takım kapalı, 3 sn 1.230 km/sa üstünde düz uç.",3800],
 ["Fırtına köprüsü","Fırtınada 5 dağ halkası • Gövde %80 üstünde.",4200],
 ["Zirve ve Mach","2.200 m’ye çık, ardından 1.350 km/sa hıza ulaş.",5000]]
const MIN_FRAME=[1,1,1,1,1,1,0,0,2,2,2,0,5,5,5,7,3,8,9,10,9,7,10,11]
const JOB_REGIONS=[0,0,1,0,3,0,2,0,3,1,4,0,5,1,6,7,2,2,0,5,3,7,1,1]
const EXACT_FRAME=[17,18,19]
const COST=[0,0,1100,2100,3400,5200,7600,10800,14500,18500,24000,32000]
const LABELS=["Motor","Kanat","Gövde","Depo","Kaplama","Kumanda","Amortisör","Flap/Fren","Aviyonik","Enjektör"]
const DESC=["Daha fazla itki • daha ağır","Alan artar • kanat genişler","Daha hafif iskelet","Ek yakıt • daha ağır","Daha az sürükleme","Daha hızlı tepki","Daha sert inişlere dayanır","Kısa iniş • güçlü fren","Daha hassas seyir & ikaz","Ek itki • az yakıt"]
var world=preload("res://world.gd").new()
const ExtendedAircraft=preload("res://aircraft_ext.gd")
var aircraft_ext
var extra_mounts
var audio_profile={}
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
var parts=[0,0,0,0,0,0,0,0,0,0]
var cash=450
var best=0
var stats=[]
var mode=0
var preset=2
var muted=false
var engine_volume=80
var effects_volume=80
var voice_enabled=true
var touch_sensitivity=1
var show_fps=true
var final_complete=false
const BADGES={
 "first_land":["İlk temiz iniş",200],
 "mach1":["Ses duvarını aş",500],
 "altitude":["1.500 m üstüne çık",350],
 "long_haul":["Tek uçuşta 10 km uç",400],
 "night_fly":["Gece 1 dakika uç",300],
 "storm_pilot":["Fırtınada görevi %85 üstü gövdeyle bitir",450],
 "water_touch":["Kartal ile suya in",400],
 "collector":["Filoya 5 uçak kat",600],
 "master_tech":["Bir parçayı 5/5 yap",450],
 "ace":["Tüm kariyer görevlerini tamamla",1500]
}
var badges=[]
var badge_messages=[]
var badge_time=0.
var night_time=0.
var voice_level=0.
var camera_id=0
var orbit=.96
var elevation=.242
var radius=11.9
var stick=Vector2.ZERO
var sim_time=0.
var flying_dist=0.
var low_dist=0.
var summit_reached=false
var hold_t=0.
var gear_warned=false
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
var weather_id=1
var active_weather=1
var servicing=false
var smoke_on=false
var smoke_timer=0.
var smoke_color=Vector3.ONE
const ZONES=["Çam Vadisi","Kar Sırtı","Kıyı Şeridi","Bozkır","Kuleler","Kum Denizi","Adalar","Buz Burnu"]
var zone=0
var gyro=false
var events=0
var target_gear=1.
var blades=[]
var burner
var glass_surfaces=[]
var glazing=ShaderMaterial.new()
var flame=ShaderMaterial.new()
var exhaust_light=OmniLight3D.new()
var burner_rest:Transform3D
var nozzle:Vector3
var lamps=Node3D.new()
var lamp_mesh=SphereMesh.new()
var lamp_positions={}
var lamp_materials=[]
var lamp_gain=-1.
var air_fx=FlightFX.new()
var rotor_disc=MeshInstance3D.new()
var blur_finish=StandardMaterial3D.new()
var instruments=[]
var readings=PackedFloat32Array([0.,0.,0.,0.,0.])
var controls=Vector3.ZERO
var pilot_lean=Vector2.ZERO
var last_speed=0.
var wing_load=0.
var touchdown=0.
var in_air=false
var boost_mix=0.
var sail
var sail_rest:Transform3D
var wheel_sizes=[]
var fittings=Fittings.new()
var shown_parts=[]
var shown_fleet=0
var shown_cash=0
var highlight_start=-10.
var highlight_surfaces=[]

func bind_aircraft_surfaces():
 burner=plane.get_node("Burner")
 for node in plane.get_children():
  if node is MeshInstance3D and node.mesh:
   for slot in node.mesh.get_surface_count():
    var mat=node.mesh.surface_get_material(slot)
    if mat and mat.resource_name=="Glass":
     glass_surfaces.append([node,slot])
 glazing.shader=Shader.new()
 glazing.shader.code="""
shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform float jet;
void fragment(){
 vec3 n=FRONT_FACING ? NORMAL : -NORMAL;
 float edge=pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
 vec3 base=mix(vec3(.31,.61,.78),vec3(.085,.092,.104),jet);
 vec3 tint=mix(vec3(.68,.87,1.),vec3(.92,.68,.32),jet);
 NORMAL=n;
 ALBEDO=mix(base,tint,edge*.47);
 ROUGHNESS=.085;
 SPECULAR=.87;
 METALLIC=.09;
 ALPHA=mix(.18+.23*jet,.78,edge);
}
"""
 bind_exhaust()
 bind_lamps()

func set_glass_override(material:Material):
 for surface in glass_surfaces:
  surface[0].set_surface_override_material(surface[1],material)

func bind_rotor(rotor):
 active_rotor=plane.get_node(rotor)
 var bounds=active_rotor.get_aabb()
 var radius=maxf(maxf(absf(bounds.position.x),absf(bounds.end.x)),maxf(absf(bounds.position.y),absf(bounds.end.y)))
 rotor_disc.mesh.size=Vector2.ONE*radius*2.
 rotor_disc.position=active_rotor.position
 for blade in blades:
  blade.mesh=active_rotor.mesh
  blade.position=active_rotor.position

func prepare_rotor():
 blur_finish.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 rotor_disc.name="BlurDisc"
 rotor_disc.mesh=QuadMesh.new()
 rotor_disc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var disc=ShaderMaterial.new()
 disc.shader=Shader.new()
 disc.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float spin;
void fragment(){
 float r=length(UV-.5)*2.;
 float mask=smoothstep(.12,.32,r)*(1.-smoothstep(.93,1.,r));
 float edge=smoothstep(.72,.91,r);
 ALBEDO=mix(vec3(.23,.19,.15),vec3(.87,.73,.46),edge);
 ALPHA=spin*mask*(.048+.068*edge+.012*sin(41.*r));
}
"""
 rotor_disc.material_override=disc
 rotor_disc.hide()
 plane.add_child(rotor_disc)

func bind_exhaust():
 burner_rest=burner.transform
 var bounds=burner.get_aabb()
 nozzle=bounds.get_center()
 nozzle.z=bounds.position.z
 # The two mouths share the same radius and local Z plane as the flame.
 var offset=Vector3.RIGHT*(bounds.size.x-bounds.size.y)*.5
 air_fx.left_mouth=burner_rest*(nozzle-offset)
 air_fx.right_mouth=burner_rest*(nozzle+offset)
 flame.shader=Shader.new()
 flame.shader.code="""
shader_type spatial;
render_mode cull_disabled,depth_draw_never;
uniform vec3 origin;
uniform vec3 extent;
uniform float heat;
uniform float idle;
varying vec3 local_pos;
void vertex(){local_pos=VERTEX-origin;}
void fragment(){
 float t=clamp(local_pos.z/extent.z,0.,1.);
 float radius=extent.y*.5;
 vec2 delta=vec2(abs(local_pos.x)-(extent.x*.5-radius),local_pos.y);
 float radial=length(delta)/radius;
 float axis=1.-smoothstep(.06,.64,radial);
 float side=smoothstep(.12,.9,abs(dot(NORMAL,VIEW)));
 float core=axis*side*(1.-smoothstep(.5,.94,t));
 vec3 shell=vec3(1.,.28,.05);
 vec3 amber=vec3(1.48,.78,.16);
 vec3 violet=vec3(.38,.32,1.34);
 float cell=abs(fract(t*(4.1-.55*heat))-.5)*2.;
 float ring=abs(cell-.82*radial);
 float shock=(1.-smoothstep(.035,.16+fwidth(ring),ring))*heat*(1.-smoothstep(.58,.98,t));
 vec3 jet=mix(shell,amber,core);
 jet=mix(jet,mix(amber,violet,smoothstep(.02,.36,t)),shock);
 ALBEDO=vec3(0.);
 SPECULAR=0.;
 EMISSION=jet*mix(.36+.38*idle,1.,heat);
 float opacity=mix(.48*idle,.59+.21*core+.17*shock,heat);
 ALPHA=opacity*(1.-smoothstep(.6,1.,t));
}
"""
 flame.set_shader_parameter("origin",nozzle)
 flame.set_shader_parameter("extent",bounds.size)
 burner.material_override=flame
 burner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 exhaust_light.shadow_enabled=false
 exhaust_light.visible=false
 plane.add_child(exhaust_light)

func update_burner():
 var rpm=clampf(f.rpm,0.,1.)
 var twin=frame==7
 var single=frame==5 or frame==6
 burner.visible=twin and rpm>.50
 exhaust_light.visible=burner.visible or (single and rpm>.08)
 if not exhaust_light.visible:return
 var pulse=1.+.035*sin(sim_time*48.)+.018*sin(sim_time*79.)
 if single:
  exhaust_light.position=air_fx.jet_outlet
  exhaust_light.omni_range=1.18
  exhaust_light.light_color=Color("ff883d")
  exhaust_light.light_energy=.74*smoothstep(.08,1.,rpm)*pulse
  return
 var idle=smoothstep(.50,.86,rpm)
 var heat=.78+.22*smoothstep(.86,1.,rpm) if rpm>.86 else 0.
 var length_factor=(.025+.055*idle+1.12*heat)*pulse
 # Stretch about the nozzle mouths, not the aircraft origin.
 var pose=burner_rest
 pose.basis.z*=length_factor
 pose.origin+=burner_rest.basis.z*nozzle.z*(1.-length_factor)
 burner.transform=pose
 flame.set_shader_parameter("heat",heat)
 flame.set_shader_parameter("idle",idle)
 exhaust_light.position=burner_rest*nozzle+Vector3(0,.12,.28)
 exhaust_light.omni_range=2.35
 exhaust_light.light_color=Color("ff7028").lerp(Color("ffab56"),heat)
 exhaust_light.light_energy=(.43*idle+1.04*heat)*pulse

func bind_lamps():
 lamp_mesh.radius=.047
 lamp_mesh.height=.094
 lamp_mesh.radial_segments=8
 lamp_mesh.rings=3
 plane.add_child(lamps)
 for color in [Color("ff1610"),Color("14ff78"),Color.WHITE]:
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(color*.18,1.)
  mat.metallic_specular=0.
  mat.emission_enabled=true
  mat.emission=color
  lamp_materials.append(mat)
  var point=MeshInstance3D.new()
  point.mesh=lamp_mesh
  point.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  lamps.add_child(point)

func lamp_anchor(part,tail:bool):
 # Cache in mesh space so wing upgrades still move both tips.
 if not lamp_positions.has(part):
  var box=part.get_aabb()
  var anchor=box.get_center()
  var best=-INF
  for slot in part.mesh.get_surface_count():
   var vertices=part.mesh.surface_get_arrays(slot)[Mesh.ARRAY_VERTEX]
   for v in vertices:
    var score=v.z+.45*v.y if tail else v.x-.04*absf(v.z-box.get_center().z)
    if score>best:
     best=score
     anchor=v
  lamp_positions[part]=anchor
 return part.transform*lamp_positions[part]

func place_lamps(idx):
 lamps.visible=idx!=0
 var wing=plane.get_node(["Span0","Upper","Span2","Span3","Span4","Span5","Span6","Delta"][idx])
 air_fx.tip=fittings.wing_tip(idx,parts[1],lamp_anchor(wing,false))
 if idx==0:return
 var tail=plane.get_node(["","Rudder","Body2","Rudder","Rudder","Body5","Body6","JetHull"][idx])
 var tip=air_fx.tip+Vector3(.018,.018,0)
 lamps.get_child(0).position=Vector3(-tip.x,tip.y,tip.z)
 lamps.get_child(1).position=tip
 lamps.get_child(2).position=lamp_anchor(tail,true)+Vector3(0,.018,.02)
 lamps.get_child(2).material_override=lamp_materials[0]
 update_lamps()

func update_lamps():
 if aircraft_ext:
  var flash_time=fmod(sim_time,1.35)
  var strobe=flash_time<.065 or (flash_time>.16 and flash_time<.225)
  for point in aircraft_ext.nav:
   point.material_override.emission_energy_multiplier=5. if strobe else (2.6 if active_weather==3 else 1.6)
  return
 if not lamps.visible:return
 var gain=.85+.49*(1.-world.daylight)+.44*world.storm
 if active_weather==3:gain=2.6
 if absf(gain-lamp_gain)>.015:
  lamp_gain=gain
  for mat in lamp_materials:mat.emission_energy_multiplier=gain
 var phase=fmod(sim_time,1.35)
 var flash=phase<.065 or (phase>.16 and phase<.225)
 for i in 2:
  var point=lamps.get_child(i)
  var mat=lamp_materials[2 if flash else i]
  if point.material_override!=mat:
   point.material_override=mat
   point.scale=Vector3.ONE*(1.46 if flash else 1.)
 lamps.get_child(2).visible=phase>.65 and phase<.83

func _ready():
 for j in TYPES.size():stats.append([0,0,0])
 load_state()
 if check_profile_badges():save()
 add_child(world)
 add_child(plane)
 prepare_surfaces()
 bind_aircraft_surfaces()
 add_child(air_fx)
 air_fx.setup(world.grain,plane)
 plane.add_child(fittings)
 fittings.setup(plane,air_fx.wheels)
 prepare_rotor()
 for j in 5:instruments.append(plane.get_node("Needle"+str(j)))
 for wheel in air_fx.wheels:wheel_sizes.append(wheel.scale)
 sail=plane.get_node("Span0")
 sail_rest=sail.transform
 var prop=plane.get_node("Prop")
 for j in 7:
  var ghost=MeshInstance3D.new()
  ghost.mesh=prop.mesh
  ghost.position=prop.position
  ghost.name="Blur"+str(j)
  ghost.visible=false
  ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  ghost.material_override=blur_finish
  blades.append(ghost)
  plane.add_child(ghost)
 add_child(cam)
 cam.far=40000.
 cam.near=.045
 cam.current=true
 hud.game=self
 add_child(hud)
 add_child(sound)
 alert=preload("res://alerts.gd").new()
 add_child(alert)
 voice_level=alert.volume_db
 apply_audio()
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
 var prepared={}
 for part in plane.get_children():
  if not part is MeshInstance3D:continue
  for i in part.mesh.get_surface_count():
   var m=part.mesh.surface_get_material(i)
   if not m or prepared.has(m) or m.resource_name in ['Glass','Burn','Black']:continue
   prepared[m]=true
   m.uv1_triplanar=true
   m.uv1_scale=Vector3(1.5,1.5,1.5)
   if m.resource_name in ['Oak','Maple']:m.uv1_scale=Vector3(8,.46,1.4)
   m.roughness_texture=surface
   m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
   m.roughness=minf(1.,m.roughness*1.64)
   if m.resource_name in ["Nickel","Brass","Graphite","Alloy"]:
    m.roughness=.43 if m.resource_name=="Nickel" else .59
    m.rim_enabled=true
    m.rim=.27
    m.rim_tint=.18
    if m.resource_name=="Nickel":
     m.clearcoat_enabled=true
     m.clearcoat=.11
     m.clearcoat_roughness=.22
   if m.resource_name in ["Canvas","Oak","Maple","Leather","Tyre"]:
    m.roughness_texture=null
    m.roughness=.79 if m.resource_name in ["Oak","Maple"] else .94
    m.ao_enabled=true
    m.ao_texture=surface
    m.ao_light_affect=.21
func load_state():
 var c=ConfigFile.new()
 if c.load('user://aerion.cfg')!=OK:return
 for k in ['cash','unlocked','fleet','frame','parts','best','mode','preset','muted','stats','palette','weather_id','gyro','zone','completed','can_resume']:
  set(k,c.get_value('profile',k,get(k)))
 if not parts is Array:parts=[]
 if not palette is Array:palette=[]
 if not stats is Array:stats=[]
 parts.resize(LABELS.size())
 palette.resize(TYPES.size())
 stats.resize(TYPES.size())
 for i in parts.size():
  if not parts[i] is int:parts[i]=0
  parts[i]=clampi(parts[i],0,5)
 for i in TYPES.size():
  if not palette[i] is int or palette[i]<0 or palette[i]>=PAINT.size():palette[i]=DEFAULT_PALETTE[i]
  if not stats[i] is Array:stats[i]=[]
  stats[i].resize(3)
  for j in 3:
   if not stats[i][j] is int:stats[i][j]=0
 for key in ["engine_volume","effects_volume","touch_sensitivity"]:
  var value=c.get_value("settings",key,get(key))
  if value is int:set(key,clampi(value,0,2 if key=="touch_sensitivity" else 100))
 for key in ["voice_enabled","show_fps"]:
  var value=c.get_value("settings",key,get(key))
  if value is bool:set(key,value)
 weather_id=clampi(weather_id,0,4) if weather_id is int else 1
 var last_win=c.get_value("journal","final_complete",false)
 unlocked=clampi(unlocked,0,JOBS.size()-1)
 final_complete=last_win is bool and last_win and unlocked==JOBS.size()-1
 # The previous campaign ended at index 15.
 if last_win is bool and last_win and unlocked==15:unlocked=16
 var journal=c.get_value("journal","badges",[])
 badges.clear()
 if journal is Array:
  for key in BADGES:
   if key in journal:badges.append(key)
 job=unlocked

func award(key):
 if key in badges:return
 badges.append(key)
 var entry=BADGES[key]
 cash+=entry[1]
 badge_messages.append("★  %s   +%d KR"%entry)

func check_profile_badges():
 var before=badges.size()
 if fleet.size()>=5:award("collector")
 if 5 in parts:award("master_tech")
 if final_complete:award("ace")
 return before!=badges.size()

func flight_badges(dt):
 var before=badges.size()
 if f.airborne:
  if f.speed>=340.:award("mach1")
  if f.pos.y>1500.:award("altitude")
  if flying_dist>=10000.:award("long_haul")
  if active_weather==3:
   night_time+=dt
   if night_time+1e-6>=60.:award("night_fly")
 elif prev_air and f.damage_mode=="":
  if f.touch_speed<3.8:award("first_land")
  if frame==8 and world.height(f.pos.x,f.pos.z)<=-11.9:award("water_touch")
 if before!=badges.size():save()

func save():
 check_profile_badges()
 var c=ConfigFile.new()
 for k in ['cash','unlocked','fleet','frame','parts','best','mode','preset','muted','stats','palette','weather_id','gyro','zone','completed','can_resume']:
  c.set_value('profile',k,get(k))
 for key in ["engine_volume","effects_volume","touch_sensitivity","voice_enabled","show_fps"]:
  c.set_value("settings",key,get(key))
 c.set_value("journal","badges",badges)
 c.set_value("journal","final_complete",final_complete)
 if c.save('user://aerion.cfg')!=OK:toast('Kayıt yazılamadı')

func apply_audio():
 sound.set_levels(muted,engine_volume,effects_volume)
 alert.volume_db=voice_level if voice_enabled and not muted else -80.
func toast(msg):
 notice=msg
 notify_left=2.6
func apply_settings():
 var vp=get_viewport()
 vp.scaling_3d_scale=1.
 vp.msaa_3d=Viewport.MSAA_4X if preset>=3 else Viewport.MSAA_2X
 world.set_quality(preset)
 world.solar.shadow_enabled=preset>0
 world.solar.directional_shadow_max_distance=[280.,300.,320.,340.,360.][preset]
 Engine.max_fps=60
func set_weather(i):
 active_weather=clampi(i,0,4)
 world.weather([.28,.84,.09,0.,.54][active_weather],[0.,0.,0.,.05,.88][active_weather])

func contract_weather(kind):
 if kind==11:return 4
 if kind==15:return 2
 return weather_id

const PAINT=["a51f18","0e4874","236247","eaa325","26343e","e9dfbb","ff531b","146470","562637","e3e6ed","655487","155cb4","90ad3e","b46930","323268","9c1849","63bccc","1e2024"]
const LIVERY=["Mercan","Okyanus","Orman","Kehribar","Grafit","Fildişi","Volkan","Lagün","Bordo","Kutup","Lavanta","Kobalt","Fıstık","Bakır","Gece","Vişne","Buz","Karbon"]
var preview=1
var swatch=0
const DEFAULT_PALETTE=[5,0,1,2,6,9,4,17,16,3,6,4]
var palette=DEFAULT_PALETTE.duplicate()
var confirm=false
var motor_demo=false
var active_rotor
var alert
var breakdown
var damage_note=""
var at_impact=[]
func part_cost(lv):
 return [220,460,820,1350,2100][clampi(lv,0,4)]

func job_reward(n):
 var repeat_job=n<unlocked or (n==JOBS.size()-1 and final_complete)
 return int(JOBS[n][2]*.25) if repeat_job else JOBS[n][2]

func price(i):
 return 90+35*(i%6)
func configure():
 # Previews change mods, not the purchased levels or roster.
 var purchased=cash<shown_cash and (fleet.size()>shown_fleet or (state=="garage" and parts!=shown_parts))
 shown_cash=cash
 shown_fleet=fleet.size()
 shown_parts=parts.duplicate()
 highlight_start=sim_time if purchased else -10.
 highlight_surfaces.clear()
 air_fx.reset()
 sail.transform=sail_rest
 controls=Vector3.ZERO
 pilot_lean=Vector2.ZERO
 wing_load=0.
 touchdown=0.
 in_air=false
 boost_mix=0.
 last_speed=0.
 plane.get_node("Pilot").rotation=Vector3.ZERO
 plane.get_node("Elevator").rotation.x=0.
 plane.get_node("Rudder").rotation.y=0.
 plane.get_node("Port").rotation.x=0.
 plane.get_node("Starboard").rotation.x=0.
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
 if aircraft_ext:
  aircraft_ext.free()
  aircraft_ext=null
 if extra_mounts:
  extra_mounts.free()
  extra_mounts=null
 if idx>=8:
  for child in plane.get_children():
   if child is Node3D:child.visible=false
  aircraft_ext=ExtendedAircraft.new()
  plane.add_child(aircraft_ext)
  var refs=aircraft_ext.build(idx,mods,Color(PAINT[color]))
  air_fx.tip=refs.nav[1].position
  target_gear=1.
  set_weather(weather_id)
  return
 var lv=mods[0]
 var rotor=["Prop","Prop","Rotor3","Rotor3","Rotor4","Rotor5"][lv]
 bind_rotor(rotor)
 glazing.set_shader_parameter("jet",1. if idx>=5 else 0.)
 set_glass_override(glazing)
 var finishes={}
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
    var painted=mat.resource_name=='Lacquer' or (mat.resource_name=='Alloy' and idx>=5 and n in ['JetHull','Delta','Body5','Body6','Span5','Span6','Twin'])
    if not painted and mat.resource_name!='Alloy':continue
    var key=mat.resource_name+str(painted)
    if not finishes.has(key):
     var m=mat.duplicate()
     if painted:
      m.albedo_color=Color(PAINT[color])
      if idx>=5:m.metallic=.36
     var modern=idx>=4
     var polish=mods[4]*.2
     var base_rough=.49 if modern else (.76 if painted else .59)
     m.roughness=lerpf(base_rough,.22 if modern else .28,polish)
     m.metallic=lerpf(m.metallic,.61 if painted else .78,polish)
     m.rim_enabled=true
     m.rim=lerpf(.44 if modern else .17,.73 if modern else .62,polish)
     m.rim_tint=.22 if modern else .36
     m.clearcoat_enabled=modern or polish>0.
     m.clearcoat=lerpf(.22 if modern else 0.,.84 if painted else .63,polish)
     m.clearcoat_roughness=lerpf(.24,.085,polish)
     if purchased:highlight_surfaces.append([m,m.rim,m.albedo_color])
     finishes[key]=m
    p.set_surface_override_material(j,finishes[key])
 extra_mounts=ExtendedAircraft.new()
 plane.add_child(extra_mounts)
 extra_mounts.attach_new_upgrades(extra_mounts,idx,mods)
 fittings.fit(idx,mods,Color(PAINT[color]))
 place_lamps(idx)
 if idx>=5:
  if idx==7:
   air_fx.jet_outlet=burner_rest*nozzle+Vector3.BACK*1.7
  else:
   var hull=plane.get_node("Body"+str(idx))
   var bounds=hull.get_aabb()
   air_fx.jet_outlet=hull.transform*Vector3(bounds.get_center().x,0.,bounds.end.z+.18)
 active_rotor.scale=Vector3.ONE*(1.+lv*.014)
 active_rotor.rotation.z=.42
 target_gear=1.
 plane.get_node('Struts').scale.y=1.
 for j in 3:
  air_fx.wheels[j].scale=wheel_sizes[j]
  air_fx.wheels[j].position.y=-1.16 if j<2 else -.55
 update_gauges(0.,true)
 set_weather(weather_id)

func workshop_highlight():
 if highlight_surfaces.is_empty():return 0.
 var age=sim_time-highlight_start
 var pulse=smoothstep(0.,.105,age)*(1.-smoothstep(.105,.72,age))
 for entry in highlight_surfaces:
  var m=entry[0]
  m.rim=lerpf(entry[1],1.,pulse)
  m.albedo_color=entry[2].lerp(Color("fff1ce"),pulse*.19)
 if age>=.72:highlight_surfaces.clear()
 return pulse

func home_camera():
 var idx=preview if state=='fleet' else frame
 var focus=Vector3(0,1.74,.47 if idx<5 else -.12)
 var d=Vector3(sin(orbit)*cos(elevation),sin(elevation),cos(orbit)*cos(elevation))
 var side=state in ['garage','fleet','paintshop']
 var dist=radius*(1.22 if idx==0 else 1.)*(1.14 if side else 1.)
 if motor_demo:
  dist=6.6
  focus=Vector3(0,1.5,-1.5 if idx<5 else .7)
 if idx>=8:dist*=[1.25,1.,1.68,1.28][idx-8]
 dist*=1.-.067*workshop_highlight()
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
 parts=[4,0,0,0,0,0,0,0,0,0]
 cash=1118
 job=3
 unlocked=3
 best=800
 menu()
 save()
 toast("Kuzgun hazır   •   4. görev açıldı")
func job_weather(n):
 if n in [7,11,16,17,18,19,20,21,23]:return 1
 if n in [5,10,14,22]:return 4
 if n in [8,9]:return 2
 return weather_id

func launch():
 summit_reached=false
 hold_t=0.
 gear_warned=false
 if job==6:
  frame=0
 elif job in EXACT_FRAME and frame!=MIN_FRAME[job]:
  toast("Bu görev için %s gerekiyor" % TYPES[MIN_FRAME[job]])
  return
 elif job==21 and frame in [8,9,10]:
  toast("Ses duvarı için Anka veya Bora gerekiyor")
  return
 elif job>=0 and frame<MIN_FRAME[job]:
  toast("En az %s gerekiyor" % TYPES[MIN_FRAME[job]])
  return
 clear_contract()
 sound.start_flight()
 for g in gates:g.queue_free()
 gates.clear()
 if job>=0:world.sector(JOB_REGIONS[job])
 else:world.sector(zone)

 if frame==0 and job==-2:frame=1
 configure()
 night_time=0.
 servicing=false
 smoke_on=false
 smoke_timer=0.
 var paint=Color(PAINT[palette[frame]])
 smoke_color=Vector3(paint.r,paint.g,paint.b)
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
 if job==6:
  # Start the unpowered glide downwind, keeping the launch speed and altitude.
  f.heading=PI
  f.vel.z=absf(f.vel.z)
 if job>=0:set_weather(job_weather(job))
 if job in [16,17]:
  f.airborne=true
  prev_air=true
  if job==17:
   f.pos=Vector3(-1650,26,480)
   f.vel.z=-32.
   f.pitch=-.04
   f.flaps=true
   f.throttle=.24
   target_gear=0.
  else:
   f.pos=Vector3(-520,102,480)
   f.vel.z=-maxf(55.,sqrt(f.mass*9.81/(f.area*.62))*1.38)
   f.pitch=0.
 if job in [7,11]:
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
  set_weather(contract_weather(task))
 if job in [3,5,9,16,18,22]:
  var count={3:3,5:3,9:4,16:4,18:4,22:5}[job]
  for i in count:
   var g=MeshInstance3D.new()
   g.mesh=TorusMesh.new()
   g.mesh.inner_radius=20. if job==18 else 41.
   g.mesh.outer_radius=g.mesh.inner_radius+2.
   g.rotation.x=PI/2
   var m=StandardMaterial3D.new()
   m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   m.albedo_color=Color('ffb52d')
   g.material_override=m
   add_child(g)
   var z=-200-i*346
   var x=0
   match job:
    5,9:x=[0,52,-36,-150][i]
    16:
     x=[-530,-615,-710,-790][i]
     z=-190-475*i
    18:
     x=[0,96,-78,64][i]
     z=-510-425*i
    22:
     x=[0,90,210,100,-65][i]
     z=-480-630*i
   g.position=Vector3(x,maxf(world.height(x,z)+70,57+i*41),z)
   if job==16:g.position.y=94.+i*6.
   if job==22:g.position.y=maxf(world.height(x,z)+140.,125.+i*100.)
   gates.append(g)
 sync_camera(.1,true)
 toast("Gaz tam • Kalkış için sağ çubuğu yukarı it" if not f.airborne else 'Burnu hafif aşağıda tut')
func finish(reason,ok=false):
 if state!='fly':return
 air_fx.reset()
 can_resume=false
 result=reason
 win=ok
 state='end'
 at_impact=[f.pos,f.pitch,f.roll,f.heading]
 alert.reset()
 damage_note=""
 if f.crash!="" and f.pos.is_finite() and f.crash!="Uçuş kesildi":
  state='impact'
  lamps.visible=false
  exhaust_light.visible=false
  breakdown=preload('res://impact.gd').new()
  add_child(breakdown)
  breakdown.start(self)
  for player in breakdown.get_children():
   if player is AudioStreamPlayer:
    if muted or effects_volume==0:player.stop()
    else:player.volume_db+=linear_to_db(effects_volume*.01)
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
 earned=mini(240,int(flying_dist*.035)) if ok else 0
 if ok and contract:
  var key=Contract.completion_key(contract.zone,contract.kind)
  var repeated=key in completed
  earned+=contract.reward(repeated)
  if not repeated:completed.append(key)
 elif ok and job>=0:
  earned+=job_reward(job)
  unlocked=mini(JOBS.size()-1,maxi(unlocked,job+1))
  if job==JOBS.size()-1:final_complete=true
 if ok and (contract or job>=0) and active_weather==4 and f.health>.85:award("storm_pilot")
 cash+=earned
 save()
func service_runway(dt):
 if f.airborne or f.speed>=5. or absf(f.pos.x)>=18. or absf(f.pos.z)>=690.:
  servicing=false
  return
 if not servicing and f.fuel>=.98 and f.health>=.98:return
 servicing=true
 f.fuel=move_toward(f.fuel,1.,dt*.16)
 f.health=move_toward(f.health,1.,dt*.1)
 if f.fuel>=1. and f.health>=1.:
  servicing=false
  toast("İkmal ve bakım tamamlandı")

func mission(dt):
 if f.airborne:
  flying_dist+=f.vel.length()*dt
  if job==20:
   if f.agl<60.:low_dist+=f.vel.length()*dt
  elif f.agl>8 and f.agl<45:low_dist+=f.vel.length()*dt
 if f.crash!='':
  finish(f.crash)
  return
 if maxf(absf(f.pos.x),absf(f.pos.z))>18000.:
  finish('Bölge sınırı')
  return
 if f.agl<28 or (world.region==4 and f.agl<210):
  var hit=world.collision(f.pos)
  if hit!="":
   f.crash=hit
   finish(hit)
   return
 flight_badges(dt)
 service_runway(dt)
 if contract:
  prev_air=f.airborne
  contract.tick(self,dt)
  return
 var done=false
 match job:
  0:done=f.agl>35
  1:done=flying_dist>1600
  2:done=f.pos.y>=260
  3,5,9,16,18,22:
   if job==22 and f.health<=.8:
    finish("Gövde dayanımı %80’e düştü")
    return
   var eligible=job<16 or f.airborne
   if job==18:eligible=eligible and f.speed*3.6>=180. and absf(f.roll)>=PI/6.
   if job==22:eligible=eligible and world.storm>=.8
   if eligible and gate<gates.size() and f.pos.distance_to(gates[gate].position)<gates[gate].mesh.inner_radius:
    gates[gate].visible=false
    gate+=1
    done=gate==gates.size()
    toast("Halka %d / %d"%[gate,gates.size()])
  4:done=low_dist>900
  6:done=flying_dist>=2400
  7,11:
   if prev_air and not f.airborne:
    done=absf(f.pos.x)<15 and absf(f.pos.z)<650 and (job==7 or f.touch_speed<3.8)
    if not done:finish('Pist dışı veya sert iniş')
  8,15,21:
   var gear_down=job!=8 and f.gear>.2
   if gear_down and f.airborne and not gear_warned:
    toast("İniş takımını topla")
    gear_warned=true
   var steady=f.airborne and absf(f.vel.y)<6 and f.speed*3.6>=(210 if job==8 else 950)
   if job==21:steady=steady and f.speed*3.6>1230. and absf(f.roll)<.18
   hold_t=hold_t+dt if steady and not gear_down else 0.
   done=hold_t+1e-6>=(2.5 if job==8 else 3.)
  10:done=f.pos.y>=400
  12:done=f.speed*3.6>=620 and f.airborne
  13:done=f.pos.y>=1200
  14:done=flying_dist>4500 and f.health>.85
  17:
   var afloat=not f.airborne and world.height(f.pos.x,f.pos.z)<=-11.9 and f.speed>1.
   hold_t=hold_t+dt if afloat and f.touch_speed<6.5 else 0.
   done=hold_t+1e-6>=2.
  19:
   if f.fuel<.60:
    finish("Yakıt %60’ın altına düştü")
    return
   done=flying_dist>=5000.
  20:done=low_dist>=2200.
  23:
   if f.airborne and summit_reached:done=f.speed*3.6>=1350.
   elif f.airborne and f.pos.y>=2200.:
    summit_reached=true
    toast("Zirveye ulaştın • 1.350 km/sa hıza çık")
 prev_air=f.airborne
 if done:finish("Görev tamamlandı",true)
func update_gauges(dt,snap=false):
 var jitter=.006*smoothstep(.72,1.,f.rpm)+.017*f.buffet
 var response=1.-exp(-dt*10.)
 for j in 5:
  var value=0.
  match j:
   0:value=f.fuel
   1:value=f.speed/90.
   2:value=f.pos.y/1100.
   3:value=f.rpm
   4:value=(f.vel.y+22.)/44.
  var angle=2.44-clampf(value,0.,1.)*4.88
  readings[j]=angle if snap else lerpf(readings[j],angle,response)
  instruments[j].rotation.z=readings[j]+jitter*sin(sim_time*(42.+j*3.1)+j*1.8)

func update_gear():
 var extension=smoothstep(0.,1.,f.gear)
 var spring=clampf(f.compression+.078*touchdown,-.04,.32)*extension
 var reveal=smoothstep(0.,.32,extension)
 for i in 3:
  var w=air_fx.wheels[i]
  w.rotation.x=-f.tire
  w.visible=reveal>.001 and (frame!=0 or i==2)
  w.scale=wheel_sizes[i]*maxf(.001,reveal)
  w.position.y=lerpf(-.18,-1.16 if i<2 else -.55,extension)+spring*(1. if i<2 else .52)
 var legs=plane.get_node("Struts")
 legs.scale.y=maxf(.001,extension-spring*.84)
 legs.visible=extension>.001 and frame!=0

func animate_aircraft(dt):
 if state=='fly':
  if in_air and not f.airborne:
   touchdown=clampf(.15+absf(f.touch_speed)*.17,.2,1.)
  else:touchdown*=exp(-dt*9.)
  in_air=f.airborne
  boost_mix=lerpf(boost_mix,smoothstep(.82,.98,f.rpm) if frame==7 else 0.,1.-exp(-dt*7.))
 else:
  touchdown=0.
 var load_g=clampf(f.g-1.,-2.,4.) if f.airborne else 0.
 wing_load=lerpf(wing_load,load_g,1.-exp(-dt*5.5))
 plane.global_transform=Transform3D(f.orientation(),f.pos)
 var vib=.004*f.rpm+.062*f.buffet+.012*world.storm
 plane.position.y+=sin(sim_time*87)*vib-f.compression-.078*touchdown
 plane.rotate_object_local(Vector3.BACK,f.buffet*.024*sin(sim_time*36))
 plane.rotate_object_local(Vector3.RIGHT,.0026*wing_load)
 if aircraft_ext:
  aircraft_ext.animate(f,dt,camera_id==1)
  return
 if extra_mounts:extra_mounts.animate(f,dt,false)
 if frame==0:
  # Small load response about the wing root without modifying the shared mesh.
  sail.rotation.x=sail_rest.basis.get_euler().x+.017*wing_load+.005*sin(sim_time*5.8)*minf(1.,absf(wing_load))
 var prop=active_rotor
 prop.rotate_z(dt*(3.+f.rpm*123.))
 var blur=smoothstep(.19,.88,f.rpm) if prop.visible and preset>=1 else 0.
 rotor_disc.visible=blur>.01
 if rotor_disc.visible:
  blur_finish.albedo_color=Color(.74,.54,.33,.115*blur)
  rotor_disc.scale=prop.scale
  rotor_disc.material_override.set_shader_parameter("spin",blur*blur)
 for j in blades.size():
  var blade=blades[j]
  blade.visible=rotor_disc.visible
  blade.rotation.z=prop.rotation.z+(j+1)*.39
  blade.scale=prop.scale
 if frame<5:update_gauges(dt)
 update_burner()
 controls=controls.lerp(Vector3(f.control.x,f.control.y,f.flap_position),1.-exp(-dt*14.))
 var accel=clampf((f.speed-last_speed)/maxf(dt,.001),-15.,15.)
 last_speed=f.speed
 var lean=Vector2(.005*accel+.023*load_g,-controls.x*.22-.085*sin(f.roll))
 pilot_lean=pilot_lean.lerp(lean,1.-exp(-dt*6.))
 plane.get_node("Pilot").rotation=Vector3(pilot_lean.x,0.,pilot_lean.y)
 plane.get_node("Elevator").rotation.x=controls.y*.41
 plane.get_node("Rudder").rotation.y=-controls.x*.4
 plane.get_node("Port").rotation.x=-controls.x*.48+.45*controls.z
 plane.get_node("Starboard").rotation.x=controls.x*.48+.45*controls.z
 update_gear()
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
  2:
   dst=plane.to_global(Vector3(5.7,1.48,2.22))
   aim=f.pos-plane.basis.z*1.22
  3:
   dst=f.pos+Vector3(sin(orbit),.26,cos(orbit))*radius
   aim=f.pos
  4:
   dst=f.pos+b*Vector3(0,12,31)
 if camera_id!=1:
  dst.y=maxf(world.height(dst.x,dst.z)+.72,dst.y)
  cam.position=cam.position.lerp(dst,1. if snap or camera_id in [2,3] else 1.-exp(-dt*9.))
  cam.look_at(aim)
  if camera_id==0:cam.rotate_object_local(Vector3.BACK,f.roll*.19)
 if state=='fly' and not snap and camera_id in [0,1]:
  var boost=boost_mix
  cam.fov+=boost*(1.15 if camera_id==1 else 1.7)
  var t=sim_time
  var vibration=.00085*smoothstep(72.,265.,f.speed)+.00094*boost+.0021*f.buffet
  var gust=.0015*world.storm
  var pitch=vibration*(.65*sin(39.*t)+.35*sin(57.3*t)) + gust*sin(7.4*t)+.008*touchdown*cos(7.*touchdown)
  var yaw=vibration*.58*sin(32.7*t+.9) + gust*.68*sin(5.3*t+.4)
  var gain=.62 if camera_id==1 else 1.
  cam.rotate_object_local(Vector3.RIGHT,pitch*gain)
  cam.rotate_object_local(Vector3.UP,yaw*gain)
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
  if air_fx.active:air_fx.reset()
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
 var ctrl=stick+Vector2(float(keys.is_key_pressed(KEY_RIGHT) or keys.is_key_pressed(KEY_D))-float(keys.is_key_pressed(KEY_LEFT) or keys.is_key_pressed(KEY_A)),float(keys.is_key_pressed(KEY_UP) or keys.is_key_pressed(KEY_W))-float(keys.is_key_pressed(KEY_DOWN)))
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
 var was_airborne=f.airborne
 f.step(dt,ctrl,maxf(-12,world.height(f.pos.x,f.pos.z)),wind,mode)
 sound.flight_events(f,was_airborne,world.storm,dt)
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
 if camera_id==1 and not smoke_on:
  if air_fx.active:air_fx.reset()
 else:
  air_fx.advance(self,dt)
 mission(dt)
func _process(dt):
 sim_time+=dt
 notify_left-=dt
 if not badge_messages.is_empty() and state not in ["impact","pause"]:
  badge_time+=dt
  if badge_time>=3.:
   badge_messages.pop_front()
   badge_time=0.
 if state in ['home','garage','fleet','jobs','settings','contracts','paintshop']:
  home_camera()
 if motor_demo and state=='garage':
  if aircraft_ext:aircraft_ext.animate(f,dt,false)
  else:active_rotor.rotate_z(dt*2.)
 if state=='impact':notify_left=0.
 if state=='end' and contract and contract.done and contract.spray_left>0.:
  contract.spray_left-=dt
  air_fx.move_pool(air_fx.cards,dt,cam.position,false)
 if state!='pause':
  update_lamps()
  world.tick(dt,cam.position,f.wind if f.wind.length_squared()>.01 else Vector3(.8,0,.25))
 # Reuse the existing eight sound profiles without changing the simulation index.
 var source=f
 if f.frame>=8:
  audio_profile.frame=[2,4,3,7][f.frame-8]
  audio_profile.jet=f.jet
  audio_profile.speed=f.speed
  audio_profile.rpm=f.rpm
  audio_profile.airborne=f.airborne
  audio_profile.buffet=f.buffet
  audio_profile.g=f.g
  source=audio_profile
 sound.update(source,state=='fly',camera_id==1,world.storm)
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

# World-space emitters stay outside the imported plane and the wreck hierarchy.
class FlightFX extends Node3D:
 const CAPACITY=[10,14,20,26,32]
 const INTERVAL=[.19,.14,.105,.079,.066]
 const SEGMENTS=16
 const SPARKS=6
 const MIRROR=Vector3(-1,1,1)
 var active=false
 var tip=Vector3.ZERO
 var exhaust=Vector3.ZERO
 var jet_outlet=Vector3.ZERO
 var wheels=[]
 var cards=[]
 var sparks=[]
 const LANES=4
 var left_mouth=Vector3.ZERO
 var right_mouth=Vector3.ZERO
 var streaks=MultiMesh.new()
 var history=PackedVector3Array()
 var anchors=PackedVector3Array()
 var head=0
 var trail_dt=0.
 var remaining=0.
 var cursor=0
 var spark_cursor=0
 var smoke_dt=0.
 var damage_dt=0.
 var flare_dt=0.
 var condensation=MeshInstance3D.new()
 var vapor_time=0.
 var armed=true
 var spark_dt=0.
 var contact_dt=0.
 var side=1.
 var sky
 var random=RandomNumberGenerator.new()

 class Puff:
  var node=MeshInstance3D.new()
  var life=0.
  var age=0.
  var velocity=Vector3.ZERO
  var size=0.
  var opacity=0.
  var growth=0.

 func setup(grain,aircraft):
  var quad=QuadMesh.new()
  quad.size=Vector2.ONE
  var ember=SphereMesh.new()
  ember.radius=.5
  ember.height=1.
  ember.radial_segments=6
  ember.rings=2
  var hot=StandardMaterial3D.new()
  hot.albedo_color=Color("ffb54c")
  hot.emission_enabled=true
  hot.emission=Color("ff9c28")
  hot.emission_energy_multiplier=2.8
  ember.material=hot
  for i in CAPACITY.back()+SPARKS:
   var puff=Puff.new()
   puff.node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if i<CAPACITY.back():
    var mat=ShaderMaterial.new()
    mat.shader=preload("res://plume.gdshader")
    mat.set_shader_parameter("noise_tex",grain)
    mat.set_shader_parameter("seed",fposmod(i*.618034,1.))
    puff.node.material_override=mat
    puff.node.mesh=quad
    cards.append(puff)
   else:
    puff.node.mesh=ember
    sparks.append(puff)
   puff.node.hide()
   add_child(puff.node)
  for j in 3:wheels.append(aircraft.get_node("Wheel"+str(j)))
  var radial=aircraft.get_node("Radial")
  var box=radial.get_aabb()
  exhaust=radial.transform*(box.get_center()+box.size*Vector3(.32,-.29,.47))
  setup_streaks()
  setup_condensation(grain)
  reset()

 func setup_condensation(grain):
  var ring=TorusMesh.new()
  ring.inner_radius=.65
  ring.outer_radius=1.
  ring.rings=48
  ring.ring_segments=8
  var mat=ShaderMaterial.new()
  mat.shader=Shader.new()
  mat.shader.code="""
shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never,blend_mix;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float age;
uniform vec3 tint;
varying vec2 ring_uv;
void vertex(){
 ring_uv=VERTEX.xz*.24;
 VERTEX.y+=.52*length(VERTEX.xz);
}
void fragment(){
 float mist=texture(grain,ring_uv+vec2(.0,age*.11)).r;
 float envelope=smoothstep(.0,.15,age)*(1.-smoothstep(.23,1.,age));
 ALBEDO=tint;
 ALPHA=.36*envelope*smoothstep(.21,.78,mist)*smoothstep(.0,.58,abs(dot(NORMAL,VIEW)));
}
"""
  mat.set_shader_parameter("grain",grain)
  condensation.mesh=ring
  condensation.material_override=mat
  condensation.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(condensation)

 func transonic(g,dt):
  var f=g.f
  if f.speed<193.:armed=true
  if armed and f.speed>200. and f.airborne:
   vapor_time=.84
   armed=false
  vapor_time=maxf(0.,vapor_time-dt)
  condensation.visible=vapor_time>0.
  if not condensation.visible:return
  var u=1.-vapor_time/.84
  var r=lerpf(1.04,4.2,u)
  var basis=g.plane.basis*Basis(Vector3.RIGHT,PI*.5)
  condensation.transform=Transform3D(basis.scaled_local(Vector3(r,r*.84,r)),g.plane.to_global(Vector3(0.,0.,-1.96+4.6*u)))
  condensation.material_override.set_shader_parameter("age",u)

 func setup_streaks():
  # One fixed batch for two nozzle ribbons and two wingtip vortices.
  var quad=QuadMesh.new()
  quad.size=Vector2.ONE
  var mat=ShaderMaterial.new()
  mat.shader=Shader.new()
  mat.shader.code="""
shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never;
uniform vec3 sunlight;
varying float strength;
void vertex(){
 // Adjacent quads share an identical offset at the joint, even in a turn.
 vec3 offset=mix(MODELVIEW_MATRIX[1].xyz,mat3(VIEW_MATRIX)*INSTANCE_CUSTOM.xyz,UV.x);
 MODELVIEW_MATRIX[1].xyz=offset;
 strength=length(offset)*INSTANCE_CUSTOM.w;
}
void fragment(){
 float edge=1.-smoothstep(0.,.5,abs(UV.y-.5));
 float dist=length(VERTEX);
 float fade=smoothstep(1.5,7.,dist)*(1.-smoothstep(260.,880.,dist));
 ALBEDO=sunlight;
 ALPHA=strength*pow(edge,1.8)*fade;
}
"""
  quad.material=mat
  streaks.transform_format=MultiMesh.TRANSFORM_3D
  streaks.use_custom_data=true
  streaks.mesh=quad
  streaks.instance_count=LANES*SEGMENTS
  var batch=MultiMeshInstance3D.new()
  batch.multimesh=streaks
  batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(batch)
  history.resize(LANES*SEGMENTS)
  anchors.resize(LANES)

 func reset():
  active=false
  random.seed=7239
  for pool in [cards,sparks]:
   for puff in pool:
    puff.life=0.
    puff.node.hide()
  history.fill(Vector3.INF)
  anchors.fill(Vector3.INF)
  streaks.visible_instance_count=0
  cursor=0
  spark_cursor=0
  head=0
  remaining=0.
  trail_dt=0.
  smoke_dt=0.
  damage_dt=0.
  flare_dt=0.
  condensation.hide()
  armed=true
  vapor_time=0.
  spark_dt=0.
  contact_dt=0.
  side=1.

 func illuminate(w):
  if is_same(sky,w.sunlight):return
  sky=w.sunlight
  for puff in cards:
   var mat=puff.node.material_override
   mat.set_shader_parameter("sun",sky.sun)
   mat.set_shader_parameter("sun_color",sky.sun_color)
   mat.set_shader_parameter("storm",sky.storm)
  var light=Vector3(.73,.82,.96).lerp(sky.sun_color,.48)*(1.-.38*sky.storm)
  streaks.mesh.material.set_shader_parameter("sunlight",light)
  condensation.material_override.set_shader_parameter("tint",light)

 func emit_card(level,at,velocity,kind,tint,width,growth,duration,power):
  # A short wingtip puff can finish before an older contrail puff.
  var limit=CAPACITY[level]
  var slot=cursor%limit
  var oldest=-1.
  for i in limit:
   var index=(cursor+i)%limit
   var candidate=cards[index]
   if candidate.life<=0.:
    slot=index
    break
   var progress=candidate.age/candidate.life
   if progress>oldest:
    oldest=progress
    slot=index
  var puff=cards[slot]
  cursor=(slot+1)%limit
  puff.age=0.
  puff.life=duration
  puff.size=width
  puff.growth=growth
  puff.velocity=velocity
  puff.opacity=power
  puff.node.position=at
  var mat=puff.node.material_override
  mat.set_shader_parameter("mode",kind)
  mat.set_shader_parameter("tint",tint)

 func spark(at,velocity):
  var puff=sparks[spark_cursor]
  spark_cursor=(spark_cursor+1)%SPARKS
  puff.age=0.
  puff.life=random.randf_range(.09,.22)
  puff.size=random.randf_range(.026,.055)
  puff.velocity=velocity
  puff.node.position=at

 func move_pool(pool,dt,camera_pos,ember):
  for puff in pool:
   if puff.life<=0.:continue
   puff.age+=dt
   var u=puff.age/puff.life
   var n=puff.node
   if u>=1.:
    puff.life=0.
    n.hide()
    continue
   if ember:puff.velocity.y-=dt*9.8
   n.position+=puff.velocity*dt
   var size=puff.size+puff.growth*u
   var dist=n.position.distance_squared_to(camera_pos)
   n.visible=dist>maxf(.64,size*size*.52)
   if not n.visible:continue
   if ember:
    n.scale=Vector3.ONE*size*(1.-.74*u)
   else:
    n.scale=Vector3.ONE*size
    var mat=n.material_override
    mat.set_shader_parameter("age",u)
    mat.set_shader_parameter("power",puff.opacity*(1.-smoothstep(.16,1.,u))*smoothstep(size*size*.52,size*size*2.2,dist))

 func propeller(g,dt,interval):
  var f=g.f
  var rpm=clampf(f.rpm,0.,1.)
  if rpm<.04 or f.health<.45:return
  smoke_dt-=dt
  spark_dt-=dt
  var outlet=g.plane.to_global(exhaust)
  var aft=g.plane.basis.z
  if smoke_dt<=0.:
   smoke_dt=interval*lerpf(1.65,.75,rpm)
   var flow=f.wind*.46+aft*(3.+rpm*5.)+Vector3(random.randf_range(-.48,.48),.56,random.randf_range(-.32,.32))
   emit_card(g.preset,outlet,flow,0,Vector3(.63,.60,.55),.38,2.1,.59,.22+.28*rpm)
  if spark_dt<=0. and (f.throttle>.89 or (not f.airborne and rpm>.72)) and rpm>.57:
   spark_dt=interval*random.randf_range(1.8,4.1)
   var kick=f.vel*.64+aft*random.randf_range(6.,11.)+Vector3.UP*random.randf_range(-1.2,1.2)
   spark(outlet,kick)
   if g.preset>=2:spark(outlet,kick+g.plane.basis.x*1.55)
   emit_card(g.preset,outlet,kick,1,Vector3(.19,.12,.06),.14,.05,.13,.81)

 func damaged_engine(g,dt,interval):
  var f=g.f
  var critical=f.health<.25
  damage_dt-=dt
  flare_dt-=dt
  if damage_dt>0. and (not critical or flare_dt>0.):return
  var source=exhaust if g.frame!=0 else Vector3(.35,.1,.64)
  if f.jet:source=jet_outlet+Vector3(.49,.13,-1.28)
  var at=g.plane.to_global(source)
  var aft=g.plane.basis.z
  var drift=f.wind*.56+Vector3.UP*1.34+aft*4.6
  if damage_dt<=0.:
   damage_dt=interval*(.63 if critical else .86)
   var prop=g.frame>=1 and g.frame<=4
   var flow=drift+f.vel*(.27 if prop else .49)+g.plane.basis.x*random.randf_range(-.65,.65)
   var duration=1.55 if prop else 1.04
   emit_card(g.preset,at,flow,0,Vector3(.104,.093,.087),.91 if f.jet else .58,3.4,duration,.98 if critical else .72)
  if critical and flare_dt<=0.:
   flare_dt=random.randf_range(.16,.43)+interval*.5
   var kick=f.vel*.87+aft*6.+Vector3.UP*1.8
   emit_card(g.preset,at,kick,1,Vector3(.15,.12,.11),1.28,1.52,.34,1.)
   for j in 2+g.preset:
    spark(at,kick+g.plane.basis.x*random.randf_range(-2.4,2.4)+Vector3.UP*random.randf_range(-1.,2.6))

 func surface_wake(g,dt,interval):
  contact_dt-=dt
  var f=g.f
  if contact_dt>0. or f.speed<=10.:return
  if f.airborne and (f.pos.y> -5. or f.pos.y< -12.):return
  var sea=g.world.height(f.pos.x,f.pos.z)< -12.
  contact_dt=interval*1.3
  side=-side
  if sea:
   var at=f.pos+g.plane.basis.x*side*1.7
   at.y=-11.74
   var spray=f.wind*.44+Vector3.UP*2.34+g.plane.basis.x*side*2.3
   emit_card(g.preset,at,spray,2,Vector3(.82,.94,1.),1.8,4.4,.56,.54*(1.-smoothstep(-11.,-5.,f.pos.y)))
  elif not f.airborne:
   var wheel=wheels[2 if g.frame==0 else (0 if side<0. else 1)]
   var at=wheel.to_global(wheel.get_aabb().get_center())+g.plane.basis.z*.42
   at.y=g.world.height(at.x,at.z)+.19
   var dust=Vector3(.64,.51,.36)
   match g.world.region:
    1,7:dust=Vector3(.84,.92,1.)
    5:dust=Vector3(.96,.77,.48)
    0,6:dust=Vector3(.49,.41,.29)
    3:dust=Vector3(.71,.54,.32)
   emit_card(g.preset,at,f.wind*.54+Vector3.UP*.77,0,dust,.58,2.,.64,.37*smoothstep(10.,35.,f.speed))

 func flight_trails(g,dt,interval):
  var f=g.f
  var boost=g.boost_mix
  var trail=f.jet and (f.pos.y>420. or f.speed>95. or boost>.1)
  var fast=f.jet or f.speed>(15. if g.frame==0 else 32.)
  var turn=f.airborne and fast and (absf(f.roll)>.55 or f.buffet>.15 or absf(f.g)>1.85)
  var vapor=1. if f.jet else (.46 if g.frame==0 else .63)
  if not trail and not turn and remaining<=0.:return
  var period=interval if g.preset>=3 else interval*.82
  var count=8+2*g.preset
  if trail or turn:remaining=(count+1)*period
  else:remaining-=dt
  var twin=g.frame in [7,11]
  var left=g.aircraft_ext.nozzles[0].position if g.frame==11 else left_mouth
  var right=g.aircraft_ext.nozzles[1].position if g.frame==11 else right_mouth
  anchors[0]=g.plane.to_global(left if twin else jet_outlet) if trail else Vector3.INF
  anchors[1]=g.plane.to_global(right) if trail and twin else Vector3.INF
  anchors[2]=g.plane.to_global(tip*MIRROR) if turn else Vector3.INF
  anchors[3]=g.plane.to_global(tip) if turn else Vector3.INF
  trail_dt-=dt
  if trail_dt<=0.:
   trail_dt+=period
   head=(head+1)%SEGMENTS
   for lane in LANES:
    history[head*LANES+lane]=anchors[lane]
  # Age the whole ribbon continuously between history samples.
  var fraction=clampf(1.-trail_dt/period,0.,1.)
  var used=0
  for lane in LANES:
   var start=anchors[lane]
   var engine=lane<2
   var steps=count if engine else count/2
   var width=(.66 if twin else .84) if engine else .32
   var intensity=(.49+.15*boost) if engine else .57*vapor
   var offset=Vector3.ZERO
   for j in steps:
    var end=history[((head-j+SEGMENTS)%SEGMENTS)*LANES+lane]
    if start.is_finite() and end.is_finite():
     var delta=end-start
     var across=delta.cross(g.cam.position-start)
     if across.length_squared()>.00001:
      var axis=across.normalized()
      var age=(j+fraction)/steps
      if offset==Vector3.ZERO:
       offset=axis*width*(1.-smoothstep(0.,1.,maxf(0.,age-1./steps)))
      if axis.dot(offset)<0.:axis=-axis
      var tail=axis*width*(1.-smoothstep(0.,1.,age))
      var basis=Basis(delta,offset,delta.cross(axis).normalized())
      streaks.set_instance_transform(used,Transform3D(basis,(start+end)*.5))
      streaks.set_instance_custom_data(used,Color(tail.x,tail.y,tail.z,intensity/width))
      offset=tail
      used+=1
    else:offset=Vector3.ZERO
    start=end
  streaks.visible_instance_count=used

 func advance(g,dt):
  active=true
  illuminate(g.world)
  var interval=INTERVAL[g.preset]
  if g.smoke_on and g.f.airborne:
   g.smoke_timer-=dt
   if g.smoke_timer<=0.:
    g.smoke_timer=maxf(interval,clampf(2.2/maxf(1.,g.f.speed),.024,.08))
    var outlet=g.plane.to_global(Vector3(0,-.31,5.6))
    emit_card(g.preset,outlet,g.f.wind*.76+Vector3.UP*.48,0,g.smoke_color,1.9,3.8,4.6,.43)
  if g.f.health<.45:damaged_engine(g,dt,interval)
  elif g.frame>=1 and g.frame<=4:propeller(g,dt,interval)
  if g.f.jet and g.frame>=6:transonic(g,dt)
  flight_trails(g,dt,interval)
  surface_wake(g,dt,interval)
  move_pool(cards,dt,g.cam.position,false)
  move_pool(sparks,dt,g.cam.position,true)

# Reusable local-space fittings. The original GLB meshes remain shared and intact.
class Fittings extends Node3D:
 # Fuselage roof at two aft stations, measured in the imported model's axes.
 const SPINES=[
  Vector4(1.20,.45,2.35,.32),Vector4(1.40,.46,3.36,.30),
  Vector4(1.10,.46,3.20,.37),Vector4(1.10,.46,3.20,.37),
  Vector4(1.10,.46,3.20,.37),Vector4(1.12,.59,2.45,.54),
  Vector4(.50,.62,2.73,.53),Vector4(1.,.60,2.,.57)]
 # Wing section at 49% of the span: lateral, chord height, leading and trailing Z.
 const STATIONS=[
  Vector4(3.83,.47,-.42,.69),Vector4(2.42,-.23,-.87,.45),
  Vector4(2.86,1.54,-.86,.58),Vector4(3.07,.98,-1.08,.70),
  Vector4(2.29,-.05,-.64,1.23),Vector4(2.29,.20,-.51,1.44),
  Vector4(1.90,.01,-.27,2.74),Vector4(2.17,-.09,-.29,2.04)]
 var metal=StandardMaterial3D.new()
 var graphite=StandardMaterial3D.new()
 var accent=StandardMaterial3D.new()
 var polished=StandardMaterial3D.new()
 var pods
 var rails
 var panels
 var plates
 var tubes
 var sleeves
 var tail_sleeve
 var trim
 var hubs=[]
 var rubber
 var tyre_color:Color
 var tank
 var tank_rest:Transform3D

 func batch(parent,mesh,finish,count):
  var node=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=mesh
  mm.instance_count=count
  mm.visible_instance_count=0
  node.multimesh=mm
  node.material_override=finish
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(node)
  return mm

 func setup(aircraft,wheels):
  tank=aircraft.get_node("Tank")
  tank_rest=tank.transform
  metal.albedo_color=Color("9baab3")
  metal.metallic=.76
  metal.roughness=.26
  graphite.metallic=.54
  graphite.roughness=.34
  accent.metallic=.38
  accent.roughness=.25
  accent.cull_mode=BaseMaterial3D.CULL_DISABLED
  polished.metallic=.87
  var oval=SphereMesh.new()
  oval.radial_segments=12
  oval.rings=6
  var box=BoxMesh.new()
  var pipe=CylinderMesh.new()
  pipe.height=1.
  pipe.radial_segments=8
  pipe.rings=0
  pods=batch(self,oval,metal,2)
  rails=batch(self,oval,graphite,1)
  panels=batch(self,box,graphite,4)
  trim=batch(self,box,metal,4)
  tubes=batch(self,pipe,metal,3)
  plates=batch(self,swept_plate(),accent,2)
  sleeves=batch(aircraft.get_node("Struts"),pipe,polished,5)
  tail_sleeve=batch(self,pipe,polished,1)
  var rim=TorusMesh.new()
  rim.inner_radius=.151
  rim.outer_radius=.20
  rim.rings=16
  rim.ring_segments=5
  for i in 3:
   hubs.append(batch(wheels[i],rim,polished,2))
   for slot in wheels[i].mesh.get_surface_count():
    var base=wheels[i].mesh.surface_get_material(slot)
    if base and base.resource_name=="Tyre":
     if not rubber:
      rubber=base.duplicate()
      tyre_color=rubber.albedo_color
     wheels[i].set_surface_override_material(slot,rubber)

 func swept_plate():
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var corners=[]
  for side in [-1.,1.]:
   corners.append(Vector3(.038*side,0,-.52))
   corners.append(Vector3(.038*side,0,.48))
   corners.append(Vector3(.019*side,1,.49))
   corners.append(Vector3(.019*side,1,.12))
  for face in [[0,1,2,3],[7,6,5,4],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]]:
   for j in [0,1,2,0,2,3]:st.add_vertex(corners[face[j]])
  st.generate_normals()
  return st.commit()

 func put(mm,center,size,axis=Basis.IDENTITY):
  var i=mm.visible_instance_count
  mm.set_instance_transform(i,Transform3D(axis.scaled_local(size),center))
  mm.visible_instance_count=i+1

 func pipe_between(mm,a,b,diameter):
  var delta=b-a
  put(mm,(a+b)*.5,Vector3(diameter,delta.length(),diameter),Basis(Quaternion(Vector3.UP,delta.normalized())))

 func fit(idx,mods,paint):
  show()
  for mm in [pods,rails,panels,trim,tubes,plates,sleeves]:mm.visible_instance_count=0
  var spine=SPINES[idx]
  var a=Vector3(0,spine.y,spine.x)
  var b=Vector3(0,spine.w,spine.z)
  var axis=Basis(Quaternion(Vector3.BACK,(b-a).normalized()))
  var body=mods[2]
  graphite.albedo_color=Color("64727d").lerp(Color("1a222e"),smoothstep(2.,5.,body))
  graphite.roughness=.43-.044*body
  accent.albedo_color=paint.lerp(Color("c5d7e3"),.23)
  if body>=2:
   put(rails,(a+b)*.5,Vector3(.12+.042*body,.101+.019*body,a.distance_to(b)*1.05),axis)
   if body>=3:
    for side in [-1,1]:
     var center=(a+b)*.5+Vector3(side*(.046+.012*body),.028,0)
     put(panels,center,Vector3(.044,.055,a.distance_to(b)*.8),axis)
   if body>=4:
    put(trim,(a+b)*.5+Vector3.UP*(.052+.009*body),Vector3(.032,.014,a.distance_to(b)*.41),axis)
  var station=STATIONS[idx]
  var x=station.x*(1.+mods[1]*.069)
  var fuel=mods[3]
  tank.transform=tank_rest
  if idx!=0 and fuel>0:
   var factor=Vector3(.78+.093*fuel,.81+.075*fuel,.83+.066*fuel)
   var pin=Vector3(0,-.37,.28)
   tank.transform=Transform3D(tank_rest.basis.scaled_local(factor),tank_rest.origin+tank_rest.basis*(pin-pin*factor))
   if fuel>=4:
    var diameter=.39+.09*(fuel-4)
    for side in [-1,1]:
     var mount=Vector3(side*x,station.y,(station.z+station.w)*.5)
     put(panels,mount+Vector3.DOWN*.156,Vector3(.087,.34,.72))
     put(pods,mount+Vector3.DOWN*(.28+diameter*.5),Vector3(diameter,diameter,1.7+.42*(fuel-4)))
  var controls=mods[5]
  if controls>=2:
   var base=Vector3(-x,station.y,station.z+.12)
   pipe_between(tubes,base,base+Vector3.FORWARD*(.43+.105*controls),.048)
   if controls>=3:
    for side in [-1,1]:
     put(trim,Vector3(side*x,station.y,station.w+.024),Vector3(.38+.078*controls,.042,.206))
   if controls>=4:
    pipe_between(tubes,a,a+Vector3(0,.28+.072*(controls-4),.16),.042)
   if controls>=5:
    pipe_between(tubes,base*Vector3(-1,1,1),base*Vector3(-1,1,1)+Vector3.FORWARD*.94,.048)
  suspension(idx,mods[6])

 func suspension(idx,level):
  polished.albedo_color=Color("78828c").lerp(Color("e1f3ff"),level*.2)
  polished.roughness=.44-.061*level
  if rubber:
   rubber.albedo_color=tyre_color.lerp(Color("202830"),level*.16)
   rubber.roughness=.94-.055*level
  tail_sleeve.visible_instance_count=0
  for i in 3:
   hubs[i].visible_instance_count=0
   if level==0 or (idx==0 and i!=2):continue
   var size=Vector3.ONE*(.73+.083*level)*(.34 if i==2 else 1.)
   for side in [-1,1]:
    var edge=side*(.046 if i==2 else .111)
    put(hubs[i],Vector3(edge,0,0),size,Basis(Vector3.BACK,PI*.5))
  if level==0:return
  if idx==0:
   pipe_between(tail_sleeve,Vector3(0,-.55,4.48),Vector3(0,.19,4.05),.058+.011*level)
   return
  for side in [-1,1]:
   var axle=Vector3(.96*side,-1.16,-.68)
   for z in [-1.29,.69]:
    var upper=Vector3(.28*side,-.21,z)
    pipe_between(sleeves,axle.lerp(upper,.11),axle.lerp(upper,.36+.081*level),.092+.017*level)
  pipe_between(sleeves,Vector3(0,-.52,4.45),Vector3(0,-.24,4.21),.059+.009*level)

 func wing_tip(idx,level,root):
  if level<3:return root
  var h=(.18 if idx in [1,2,3] else .36)+.114*(level-3)
  var chord=.78 if idx>=5 else .52
  var outer=root
  for side in [-1,1]:
   var axis=Basis(Vector3.BACK,-side*(.13 if idx in [1,2,3] else .34))
   var base=Vector3(root.x*side,root.y-.036,root.z)
   put(plates,base,Vector3(1.,h,chord),axis)
   if side==1:outer=base+axis*Vector3(0,h,.29*chord)
  return outer
