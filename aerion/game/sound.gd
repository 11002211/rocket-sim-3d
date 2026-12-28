extends AudioStreamPlayer

const RATE=22050
const INV_RATE=1./RATE
const IDLE=[0.,12.,16.,18.,22.,129.,158.,183.]
const REDLINE=[0.,65.,84.,96.,113.,734.,912.,1080.]
const BLADE=[0.,2.,3.,2.,4.,0.,0.,0.]
const DURATIONS={"click":.041,"confirm":.19,"flap":.61,"gear":1.52,"touch":.46,"boom":.87,"thunder":2.6,"scrape":.95,"snap":.34,"splash_skip":.68}
var out
var mix=PackedVector2Array()
var queue=[]
var rng=RandomNumberGenerator.new()
var engine_gain=.8
var effect_gain=.8
var phase=0.
var turbine=0.
var bass=0.
var frequency=0.
var amp=0.
var wind_gain=0.
var wet=0.
var cabin=0.
var hiss=0.
var low=0.
var side=0.
var cabin_l=0.
var cabin_r=0.
var alarm_time=0.
var sonic_armed=true
var thunder_in=5.
var last_touch=-1.
var last_damage=-1.
var last_health=1.
var skip_played=false
var exhaust_phase=0.
var flex_phase=0.
var strain=0.
var rumble=0.

func _ready():
 if AudioServer.get_driver_name()=="Dummy":return
 var gen=AudioStreamGenerator.new()
 gen.mix_rate=RATE
 gen.buffer_length=.085
 stream=gen
 play()
 out=get_stream_playback()

func set_levels(muted,motor,effects):
 engine_gain=0. if muted else motor*.01
 effect_gain=0. if muted else effects*.01
 if effect_gain==0.:queue.clear()

func cue(kind,level=1.,speed=0.):
 if not out or effect_gain<=0.:return
 if queue.size()>=8:queue.pop_front()
 queue.append({"kind":kind,"pos":0,"length":roundi(DURATIONS[kind]*RATE),"level":level,
  "speed":speed,"noise":0.,"phase":0.})

func start_flight():
 sonic_armed=true
 thunder_in=rng.randf_range(3.,7.)
 last_touch=-1.
 last_health=1.
 last_damage=-1.
 skip_played=false
 queue.clear()
 cue("click")

func flight_events(f,was_airborne,storm,dt):
 if not out:return
 var drop=last_health-f.health
 last_health=f.health
 if f.damage_mode=="skip" and not skip_played:
  cue("splash_skip")
  skip_played=true
  last_touch=f.t
  last_damage=f.t
 elif f.t-last_damage>.28:
  if f.damage_mode=="belly":
   cue("scrape")
   last_damage=f.t
  elif drop>.055 or f.damage_mode in ["gear","wing"]:
   cue("snap")
   last_damage=f.t
 if f.damage_mode=="" and was_airborne and (not f.airborne or (f.agl<.01 and f.vel.y>.32 and f.touch_speed>3.7)) and f.t-last_touch>.25:
  last_touch=f.t
  cue("touch",clampf(f.touch_speed/5.,.12,1.),clampf(f.speed/63.,0.,1.))
 if f.speed<294.:sonic_armed=true
 if f.jet and f.speed>310. and sonic_armed:
  sonic_armed=false
  cue("boom")
 if storm>.2:
  thunder_in-=dt
  if thunder_in<=0.:
   cue("thunder",storm*rng.randf_range(.62,1.))
   thunder_in=rng.randf_range(7.,17.)

# Mix only the lifetime of each active transient into the current audio block.
func mix_events(frames):
 for i in range(queue.size()-1,-1,-1):
  var event=queue[i]
  var count=mini(frames,event.length-event.pos)
  var kind=StringName(event.kind)
  var noise:float=event.noise
  var angle:float=event.phase
  var level:float=event.level
  var speed:float=event.speed
  var first:int=event.pos
  var inv_length=1./float(event.length)
  var lock_time=DURATIONS[kind]*.921
  var mechanical=kind==&"gear" or kind==&"flap"
  var gain=effect_gain*(1.-.29*cabin if kind not in [&"click",&"confirm"] else 1.)
  for j in count:
   var t=(first+j)*INV_RATE
   var u=(first+j)*inv_length
   var n=rng.randf()*2.-1.
   var v=0.
   if kind==&"click":
    v=(.11*sin(t*(5800.-19000.*t))+.036*n)*exp(-115.*t)
   elif kind==&"confirm":
    v=(.12*sin(t*(3150.+5700.*t))+.055*sin(t*6370.))*exp(-19.*t)
   elif mechanical:
    var gear=kind==&"gear"
    var freq=96. if gear else 185.
    angle+=TAU*INV_RATE*freq*(1.+.43*sin(PI*u))
    noise+=.16*(n-noise)
    v=(.064*sin(angle)+.023*sin(angle*3.)+.095*noise)*sin(PI*u)
    v+=(.21 if gear else .095)*(.46*n+sin(540.*t))*exp(-84.*absf(t-lock_time))
   elif kind==&"touch":
    noise+=.34*(n-noise)
    angle+=TAU*INV_RATE*(1270.-764.*u)*(.68+.32*speed)
    v=level*.46*sin(t*384.)*exp(-19.*t)
    v+=speed*(.14*sin(angle)+.3*noise)*exp(-8.*t)*smoothstep(0.,.015,t)
   elif kind==&"scrape":
    noise+=.22*(n-noise)
    angle+=TAU*INV_RATE*(1150.-630.*u+62.*noise)
    v=(.29*(n-noise)+.11*sin(angle)+.24*noise)*(.74+.26*sin(t*83.))*level*(1.-u)
   elif kind==&"snap":
    noise+=.48*(n-noise)
    v=level*(.76*noise*exp(-57.*t)+.24*sin(t*2100.)*exp(-19.*t)+.33*n*exp(-98.*absf(t-.044)))
   elif kind==&"splash_skip":
    noise+=.095*(n-noise)
    v=level*(1.4*noise+.16*n+.28*sin(t*(480.-211.*u))*exp(-13.*t))*smoothstep(0.,.008,t)*(1.-u)
   elif kind==&"boom":
    noise+=.068*(n-noise)
    var shock=t if t<.089 else t-.089
    v=(.46*sin(337.*shock)+noise)*exp(-24.*shock)+.67*noise*(1.-u)
   else:
    noise+=.021*(n-noise)
    v=level*noise*1.74*smoothstep(0.,.14,t)*(.72+.28*sin(t*10.))*exp(-1.19*t)
   mix[j]+=Vector2(v,v)*gain*minf(1.,(1.-u)*32.)
  event.pos+=count
  event.noise=noise
  event.phase=angle
  if event.pos>=event.length:queue.remove_at(i)

func update(f,flying,cockpit,storm):
 if not out:return
 var frames=out.get_frames_available()
 if frames<=0:return
 mix.resize(frames)
 var run=flying and (effect_gain>0. or engine_gain>0.)
 if not run and maxf(amp,maxf(wind_gain,wet))<.0001:
  mix.fill(Vector2.ZERO)
  if queue.is_empty():
   out.push_buffer(mix)
   return
 else:
  var idx:int=f.frame
  var rpm=clampf(f.rpm,0.,1.)
  var jet:bool=f.jet
  var target=lerpf(IDLE[idx],REDLINE[idx],rpm)
  var power=(.073+.244*rpm)*engine_gain if flying and idx>0 else 0.
  var rush=clampf(f.speed*.00145,0.,.265)+.14*f.buffet
  if not f.airborne:rush+=minf(.12,f.speed*.004)
  var wind=rush*effect_gain if flying else 0.
  var rain=storm*effect_gain if flying else 0.
  var burner=smoothstep(.81,.99,rpm) if idx==7 else 0.
  var blade_count:float=BLADE[idx]
  var whistle=1.87+idx*.062
  var piston=.12+.049*idx
  var alarm=.065*f.buffet*effect_gain if flying and f.buffet>.21 else 0.
  var compressor=smoothstep(.62,1.,rpm)
  var flex=maxf(smoothstep(3.2,6.,f.g),smoothstep(.25,.9,f.buffet))*effect_gain if flying else 0.
  var roar=smoothstep(210.,320.,f.speed) if jet else 0.
  var inside=1. if cockpit else 0.
  for j in frames:
   amp+=(power-amp)*.003
   frequency+=(target-frequency)*.002
   cabin+=(inside-cabin)*.002
   wind_gain+=(wind-wind_gain)*.003
   wet+=(rain-wet)*.0017
   var n=rng.randf()*2.-1.
   var width=rng.randf()*2.-1.
   hiss+=(n-hiss)*.20
   side+=(width-side)*.16
   low+=(n-low)*.021
   phase=fmod(phase+frequency*INV_RATE,1.)
   var x=TAU*phase
   var engine=0.
   if jet:
    turbine=fmod(turbine+frequency*whistle*INV_RATE,1.)
    var whine=(.046+.094*compressor)*sin(TAU*turbine+.19*hiss)
    engine=tanh(.205*sin(x)+1.14*hiss+.13*n+low*1.52)+whine
    if burner>0.:
     bass=fmod(bass+(43.+21.*rpm+low*11.)*INV_RATE,1.)
     engine+=burner*(.42*sin(TAU*bass)+1.93*low+.11*n)
   elif idx>0:
    var beat=1.-phase
    var pulse=beat*beat*beat*beat
    var prop=sin(x*blade_count)
    engine=.46*sin(x)+piston*sin(2.*x)+.135*sin(3.*x)+.09*prop
    engine+=(pulse-.2)*(.86-.48*rpm)+hiss*(.33+.7*pulse+.39*rpm+.23*prop)
    exhaust_phase=fmod(exhaust_phase+frequency*.5*INV_RATE,1.)
    engine+=(.09+.21*rpm)*sin(TAU*exhaust_phase)*(.8+.2*prop)
    engine=tanh(engine*1.35)
   var tone=0.
   if alarm>0.:
    alarm_time=fmod(alarm_time+INV_RATE,1.)
    tone=alarm*sin(TAU*690.*alarm_time)*smoothstep(.08,.18,sin(TAU*4.*alarm_time))
   var center=wind_gain*(hiss+low*.88)+wet*(.049*n+.082*hiss)
   var stereo=side*wind_gain*.41+wet*(.026*width+.052*side)
   rumble+=.009*(n-rumble)
   center+=wind_gain*roar*2.6*rumble
   strain+=(flex-strain)*.002
   if strain>.0001:
    flex_phase=fmod(flex_phase+(57.+22.*strain+9.*low)*INV_RATE,1.)
    var flex_angle=TAU*flex_phase
    center+=strain*(.036*sin(flex_angle)+.11*rumble)
    stereo+=strain*(.023*sin(3.*flex_angle+.5*side)+.047*side)
   var left=center-stereo
   var right=center+stereo
   cabin_l+=(left-cabin_l)*.089
   cabin_r+=(right-cabin_r)*.089
   var motor=engine*amp*(1.-.36*cabin)+tone
   mix[j]=Vector2(motor+lerpf(left,cabin_l*.58,cabin),motor+lerpf(right,cabin_r*.58,cabin))
 if not queue.is_empty():mix_events(frames)
 for j in frames:
  var v=mix[j]
  mix[j]=Vector2(clampf(v.x,-.95,.95),clampf(v.y,-.95,.95))
 out.push_buffer(mix)

func _exit_tree():
 stop()
 out=null
 stream=null
