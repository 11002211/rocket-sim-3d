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
var motor_low=0.
const CABIN_GAIN=.66834 # -3.5 dB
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

const LAYERS=["prop_idle","prop_cruise","jet_idle","jet_high","afterburner","wind","rain"]
var loops={}
var filters={}
var enclosure=0.

func setup_bus(label):
 var index=AudioServer.get_bus_index(label)
 if index<0:
  index=AudioServer.bus_count
  AudioServer.add_bus()
  AudioServer.set_bus_name(index,label)
 for i in AudioServer.get_bus_effect_count(index):
  var effect=AudioServer.get_bus_effect(index,i)
  if effect is AudioEffectLowPassFilter:
   filters[label]=effect
   return
 var lowpass=AudioEffectLowPassFilter.new()
 lowpass.cutoff_hz=18000.
 AudioServer.add_bus_effect(index,lowpass)
 filters[label]=lowpass

func _ready():
 if AudioServer.get_driver_name()=="Dummy":return
 setup_bus("AerionEngine")
 setup_bus("AerionAir")
 for key in LAYERS:
  var path="res://audio/%s.ogg"%key
  if not ResourceLoader.exists(path):continue
  var clip=load(path) as AudioStreamOggVorbis
  if not clip:continue
  clip.loop=true
  var player=AudioStreamPlayer.new()
  player.bus="AerionAir" if key in ["wind","rain"] else "AerionEngine"
  player.stream=clip
  player.volume_db=-80.
  add_child(player)
  loops[key]=player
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
 for player in loops.values():
  if (effect_gain if player.bus=="AerionAir" else engine_gain)<=0.:
   player.volume_db=-80.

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

# Return the fraction still needed from the generator for this layer.
func layer(key,gain,pitch,blend):
 if not loops.has(key):return 1.
 var player=loops[key]
 if gain>0. and not player.playing:
  player.pitch_scale=pitch
  player.play()
 elif player.playing:
  player.pitch_scale=lerpf(player.pitch_scale,pitch,blend)
 var target=linear_to_db(maxf(gain,.0001))
 player.volume_db=lerpf(player.volume_db,target,blend)
 if gain<=0. and player.volume_db< -79.5:
  player.volume_db=-80.
  player.stop()
 return 0.

func update(f,flying,cockpit,storm):
 if not out:return
 var dt=maxf(get_process_delta_time(),.001)
 var blend=1.-exp(-35.*dt)
 enclosure=lerpf(enclosure,1. if cockpit and flying else 0.,1.-exp(-12.*dt))
 for label in filters:
  filters[label].cutoff_hz=lerpf(18000.,1350.,enclosure)
  AudioServer.set_bus_volume_db(AudioServer.get_bus_index(label),-3.5*enclosure)
 var idx:int=f.frame if f else 0
 var rpm=clampf(f.rpm,0.,1.) if f else 0.
 var jet=idx>=5
 var fade=smoothstep(.15,.78,rpm)
 var prop_pitch=(.78+rpm*.58)*(.94+.03*(idx-1))
 var jet_pitch=.85+rpm*.45
 var prop_gain=engine_gain*(.38+.4*rpm) if flying and idx>0 and not jet else 0.
 var jet_gain=engine_gain*(.35+.43*rpm) if flying and jet else 0.
 var idle=layer("prop_idle",prop_gain*(1.-fade),prop_pitch,blend)
 var cruise=layer("prop_cruise",prop_gain*fade,prop_pitch,blend)
 var jet_idle=layer("jet_idle",jet_gain*(1.-fade),jet_pitch,blend)
 var high=layer("jet_high",jet_gain*fade,jet_pitch,blend)
 var synth=lerpf(jet_idle,high,fade) if jet else lerpf(idle,cruise,fade)
 var burner=smoothstep(.80,.99,rpm) if idx==7 else 0.
 burner*=layer("afterburner",jet_gain*burner*.72,jet_pitch,blend)
 var speed=f.speed if f else 0.
 var rush=clampf(speed*.00145,0.,.265)+.14*f.buffet if f else 0.
 if f and not f.airborne:rush+=minf(.12,f.speed*.004)
 var wind=rush*effect_gain if flying else 0.
 var rain=storm*effect_gain if flying else 0.
 wind*=layer("wind",wind*1.65,.75+clampf(speed/110.,0.,1.)*.65,blend)
 rain*=layer("rain",rain*.42,1.,blend)
 var frames=out.get_frames_available()
 if frames<=0:return
 mix.resize(frames)
 var run=flying and (effect_gain>0. or engine_gain>0.)
 if not f or not run and maxf(amp,maxf(wind_gain,wet))<.0001:
  mix.fill(Vector2.ZERO)
  if queue.is_empty():
   out.push_buffer(mix)
   return
 else:
  var target=lerpf(IDLE[idx],REDLINE[idx],rpm)
  var power=(.073+.244*rpm)*engine_gain if flying and idx>0 else 0.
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
    engine*=synth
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
    engine=tanh(engine*1.35)*synth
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
   # The generator shares its output with UI events. Filter only flight audio.
   motor_low+=(engine*amp-motor_low)*.319
   cabin_l+=(left-cabin_l)*.319
   cabin_r+=(right-cabin_r)*.319
   var motor=lerpf(engine*amp,motor_low*CABIN_GAIN,cabin)+tone
   mix[j]=Vector2(motor+lerpf(left,cabin_l*CABIN_GAIN,cabin),motor+lerpf(right,cabin_r*CABIN_GAIN,cabin))
 if not queue.is_empty():mix_events(frames)
 for j in frames:
  var v=mix[j]
  mix[j]=Vector2(clampf(v.x,-.95,.95),clampf(v.y,-.95,.95))
 out.push_buffer(mix)

func _exit_tree():
 for player in loops.values():player.stop()
 loops.clear()
 for label in filters:
  filters[label].cutoff_hz=18000.
  var index=AudioServer.get_bus_index(label)
  if index>=0:AudioServer.set_bus_volume_db(index,0.)
 filters.clear()
 stop()
 out=null
 stream=null
