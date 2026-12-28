extends AudioStreamPlayer
var out
var phase=0.
var amp=0.
var alarm_time=0.
var hiss=0.
var rng=RandomNumberGenerator.new()
func _ready():
 if AudioServer.get_driver_name()=="Dummy":return
 var gen=AudioStreamGenerator.new()
 gen.mix_rate=22050
 gen.buffer_length=.14
 stream=gen
 play()
 out=get_stream_playback()
func update(f,on,cockpit):
 if not out:return
 var target=0.
 if on and f.frame>0:target=(.085+.24*f.rpm)*(.64 if cockpit else 1.)
 var freq=(19+f.rpm*65) if not f.jet else (142+f.rpm*605)
 var wind=minf(.21,f.speed*.0012) if on else 0.
 if on and f.stall:wind+=.17
 if on and not f.airborne:wind+=minf(.1,f.speed*.004)
 var frames=out.get_frames_available()
 for j in frames:
  phase=fmod(phase+freq/22050.,1.)
  amp+=(target-amp)*.002
  var n=rng.randf_range(-1.,1.)
  hiss+=(n-hiss)*.14
  var x=phase*TAU
  var y=(.51*sin(x)+.25*sin(2*x)+.12*sin(x*4)+.085*sin(x*7)+hiss*.55) if not f.jet else (.19*sin(x)+hiss*1.6+.2*n)
  alarm_time+=1./22050.
  var tone=0.
  if on and f.buffet>.21:
   tone=.077*f.buffet*sin(TAU*690*alarm_time)*smoothstep(.08,.18,sin(TAU*4*alarm_time))
  var v=y*amp+wind*hiss+tone
  out.push_frame(Vector2(v,v))
func _exit_tree():
 stop()
 out=null
 stream=null
