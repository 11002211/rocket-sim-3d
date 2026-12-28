extends Node3D
const TASKS=["İlaç teslimi","Hava fotoğrafı","Duman hattı","İmdat çağrısı","Slalom","Yakıt disiplini","Alçak irtifa","Dağ yarışı","Çift teslimat","Keşif hattı","Hassas geçiş","Fırtına ikmali","Köprü altı geçiş","Gemi ikmali","Uzun devriye","Alacakaranlık kurtarma"]
const ACTIONS=["Bırak","Fotoğraf","Su bırak","İşaretle","","","","","Bırak","Fotoğraf","","Bırak","","Bırak","","İşaretle"]
const HINTS=["Sandığı hedefe indir","Hedefi havadan fotoğrafla","Suyu ateşin üzerine bırak","Kazazedeyi işaretle","Halkaları sırayla geç","Yakıtın %65’ini koru","Hedefler üzerinden alçaktan uç","Süre dolmadan rotayı bitir","İki noktaya ikmal yap","Üç fotoğraf çek","Dar halkaları geç","Rüzgârda sandığı indir","Alçak dar halkalardan hızlı geç","Kıyı açıklarındaki hedefe sandık indir","6 km'lik geniş devriye rotasını tamamla","Gün batımında 2 kazazedeyi işaretle"]
var kind=0
var zone=0
var targets=[]
var index=0
var drop
var vector=Vector3.ZERO
var time_limit=0.
var radius=0.
var done=false
var flags=[]
var spray_left=0.
# Keep the original 96 save IDs stable and allocate a second block.
static func completion_key(region,task):
 return region*12+task if task<12 else 96+region*4+task-12

static func payout(task,region,repeated=false):
 var base=260+task*55+region*28
 return int(base*35/100) if repeated else base

func reward(repeated=false):
 return payout(kind,zone,repeated)
func mat(c,light=false):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(c)
 if light:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 return m
func model(parent,mesh,pos,scale_v,c,lit=false):
 var n=MeshInstance3D.new()
 n.mesh=mesh
 n.position=pos
 n.scale=scale_v
 n.material_override=mat(c,lit)
 parent.add_child(n)
 return n
func ground(g,p):
 return maxf(-12.,g.world.height(p.x,p.z))
func offshore(g):
 for distance in range(1250,7501,250):
  for z in [-950,-1450,-2050,-550,-250,0]:
   if g.world.height(-distance,z)<-16.:return Vector3(-distance,-12,z)
 # Landlocked regions dispatch the shipment to the coastal port.
 g.world.sector(2)
 return Vector3(-1650,-12,-1450)

func begin(g):
 zone=g.zone
 kind=g.task
 var count=[1,1,1,1,5,4,4,5,2,3,5,1,4,1,5,2][kind]
 var spread=1.+zone*.045
 radius=[50,115,58,103,48,59,41,70,48,110,31,65,21,48,95,103][kind]
 time_limit=135.-zone*4 if kind==7 else 0.
 if kind==12:time_limit=120.
 if kind==14:time_limit=300.
 if kind==15:g.set_weather(1)
 var r=RandomNumberGenerator.new()
 r.seed=(kind+35)*144+zone
 for j in count:
  var p=Vector3(r.randf_range(-95,95)*spread,0,-230.-j*290.-zone*21.)
  if j==0:p.x*=.45
  if kind in [4,10]:p.x=sin(j*1.4+zone*.3)*56
  if kind in [0,1,2,3,8,9,11]:p.z-=180+j*240
  match kind:
   12:p=Vector3([0,32,-30,15][j],0,-440.-j*390.)
   13:p=offshore(g)
   14:p=Vector3([0,490,1060,690,0][j],0,-720.-1200.*j)
   15:p=Vector3(-190 if j==0 else 280,0,-710.-j*920.)
  p.y=ground(g,p)
  var n=Node3D.new()
  add_child(n)
  n.position=p
  targets.append(n)
  var ring=TorusMesh.new()
  ring.inner_radius=radius-1.2
  ring.outer_radius=radius+1.2
  var obj=model(n,ring,Vector3.UP*2.,Vector3.ONE,'ffac32',true)
  obj.material_override.emission_enabled=true
  obj.material_override.emission=Color("ffac32")
  obj.material_override.emission_energy_multiplier=.36
  if ACTIONS[kind]=='':
   n.position.y+=38 if kind==6 else 74+24*j
   if kind==12:
    n.position.y=p.y+32.
    model(n,BoxMesh.new(),Vector3.UP*30.,Vector3(155,4,12),"596778")
    for side in [-1,1]:
     model(n,BoxMesh.new(),Vector3(side*39,-7,0),Vector3(6,74,10),"889194")
   if kind==14:n.position.y=maxf(p.y+180.,165.+j*86.)
   obj.rotation.x=PI*.5
  elif kind==2:
   for k in 13:
    var p2=Vector3(sin(k*21.)*14,6,cos(k*5.)*13)
    model(n,SphereMesh.new(),p2,Vector3(11,17+k*.67,11),'ff6719' if k%2 else 'ffb824',true)
   for k in 8:model(n,SphereMesh.new(),Vector3(k*2,20+9*k,0),Vector3.ONE*(12+k*3),'464b52')
  else:
   if kind==13:
    model(n,BoxMesh.new(),Vector3.ZERO,Vector3(26,5,72),"334659")
    model(n,BoxMesh.new(),Vector3(0,7,23),Vector3(20,10,12),"f4ead2")
    model(n,BoxMesh.new(),Vector3(0,11,23),Vector3(21,2,13),"254457")
   if kind==15:
    model(n,SphereMesh.new(),Vector3(0,5,0),Vector3.ONE*2.,"ffb52d",true)
    model(n,BoxMesh.new(),Vector3(0,4,0),Vector3(5,.6,.6),"ff721b",true)
   model(n,BoxMesh.new(),Vector3.UP*2,Vector3(17,3,17),'faf4d4')
   for k in 2:model(n,BoxMesh.new(),Vector3.UP*3.6,Vector3(4,.4,14) if k else Vector3(14,.4,4),'cf2717')
   model(n,CylinderMesh.new(),Vector3(10,15,0),Vector3(1.1,15,1.1),'eeeeec')
   var flag=Node3D.new()
   n.add_child(flag)
   flag.position=Vector3(10,27,0)
   flags.append(flag)
   model(flag,BoxMesh.new(),Vector3(4.5,0,0),Vector3(9,5,.45),'ff6b18')
func distance_vector(g):
 return targets[index].position-g.f.pos
func photo():
 return kind in [1,3,9,15]
func prediction(g):
 var f=g.f
 var dy=maxf(0,f.pos.y-targets[index].position.y)
 var t=(f.vel.y+sqrt(f.vel.y*f.vel.y+19.62*dy))/9.81
 return Vector2(f.vel.x,f.vel.z)*t
func error(g):
 var d=distance_vector(g)
 return Vector2(d.x,d.z)-(Vector2.ZERO if photo() else prediction(g))
func execute(g):
 if done or drop or not g.f.airborne or ACTIONS[kind]=="":return
 if photo():
  if error(g).length()<=radius and g.f.agl<270 and absf(g.f.roll)<.55:
   advance(g)
  else:g.toast("Hedefin üzerinde kanatları düz tut • En fazla 270 m")
  return
 var water=kind==2
 drop=model(self,SphereMesh.new() if water else BoxMesh.new(),g.f.pos-Vector3.UP*1.3,Vector3.ONE*(6 if water else 2.),'55ccf3' if water else 'd28b39')
 vector=g.f.vel
func advance(g):
 targets[index].visible=false
 index+=1
 if index==targets.size():
  done=true
  g.finish("Sözleşme tamamlandı",true)
 else:g.toast("Hedef %d / %d"%[index,targets.size()])
func tick(g,dt):
 if done:return
 for flag in flags:
  flag.rotation.y=.21*sin(g.f.t*3.8+flag.global_position.z*.04)+.08*sin(g.f.t*7.)
 if kind==5 and g.f.fuel<.65:
  g.finish("Yakıt sınırı aşıldı")
  return
 if time_limit>0. and g.f.t>time_limit:
  g.finish("Süre doldu")
  return
 if ACTIONS[kind]=="":
  if kind==12 and g.f.speed*3.6<150.:return
  if distance_vector(g).length()<radius and g.f.airborne:advance(g)
 elif drop:
  vector.y-=dt*9.81
  drop.position+=vector*dt
  drop.rotate_x(dt*1.8)
  var surface=ground(g,drop.position)
  if drop.position.y<=surface+1.:
   var d=drop.position-targets[index].position
   g.sound.cue("touch",.6,.4)
   if Vector2(d.x,d.z).length()<radius:advance(g)
   else:g.toast("Hedefi kaçırdın • Dönüp tekrar dene")
   # A final delivery resets the pool in finish(), so emit after scoring.
   var fx=g.get("air_fx")
   if is_instance_valid(fx) and fx.has_method("emit_card"):
    var water=kind==2 or surface<=-11.9
    var tint=Vector3(.92,.97,1.) if water else Vector3(.71,.6,.44)
    var point=Vector3(drop.position.x,surface+1.,drop.position.z)
    spray_left=.52
    fx.emit_card(g.preset,point,Vector3.UP*3.,2 if water else 0,tint,2.2,5.,spray_left,.85)
   drop.queue_free()
   drop=null
func status(g):
 var d=distance_vector(g)
 var angle=wrapf(atan2(-d.x,-d.z)-g.f.heading,-PI,PI)
 var text=HINTS[kind]+"   %d/%d   •   %d m   "%[index+1,targets.size(),d.length()]
 if absf(angle)>.02:text+=("‹ " if angle>0 else "› ")+str(int(absf(rad_to_deg(angle))))+"°"
 if kind==12:text+=" • ≥150 km/sa"
 if time_limit>0.:text+="   %d sn"%maxi(0,int(time_limit-g.f.t))
 return text
