extends RefCounted
# SI units. Body axes: X right, Y dorsal, -Z forward.
var pos=Vector3(0,1.4,480)
var vel=Vector3.ZERO
var heading=0.
var pitch=.134
var roll=0.
var omega=Vector3.ZERO
var throttle=0.
var rpm=0.
var airborne=false
var speed=0.
var aoa=0.
var stall=false
var g=1.
var health=1.
var fuel=1.
var distance=0.
var peak=0.
var mass=0.
var area=0.
var power=0.
var drag=0.
var capacity=0.
var frame=0
var parts=[]
var crash=''
var t=0.
var agl=0.
var wind=Vector3.ZERO
var touch_speed=0.
var tire=0.
var control=Vector2.ZERO
var gear=1.
var flaps=false
var brake=false
var yaw=0.
var jet=false
func setup(index,mods):
 frame=index
 parts=mods.duplicate()
 jet=index>=5
 area=[27.,24.,22.,20.,18.,25.,30.,37.][frame]*(1.+parts[1]*.069)
 power=[0.,2160.,3200.,4900.,6900.,16900.,36500.,62700.][frame]*(1.+parts[0]*.16)
 drag=[.041,.077,.067,.049,.034,.026,.019,.016][frame]*(1.-parts[4]*.053)
 capacity=240.+parts[3]*80.
 mass=[385.,655.,790.,935.,1180.,2750.,4900.,7100.][frame]+parts[0]*17+parts[3]*18+parts[1]*10-parts[2]*21
 if index==0:
  pos.y=460
  vel.z=-34
  airborne=true
  pitch=-.04
func orientation():
 return Basis.from_euler(Vector3(pitch,heading,roll))
func step(dt,stick,ground,gust,mode):
 t+=dt
 wind=gust
 if fuel<=0 or health<.12:throttle=0
 rpm=move_toward(rpm,throttle,dt*(.31 if jet else .56))
 fuel=maxf(0.,fuel-rpm*dt/capacity)
 var kg=mass+fuel*capacity*.115
 var air=vel-wind*(1. if airborne else 0.)
 speed=air.length()
 var course=atan2(air.y,maxf(.5,Vector2(air.x,air.z).length()))
 var safe=mode==0
 var turn=1.+parts[5]*.085
 var input=stick
 var assist=clampf((speed-15.)/20.,0.,1.)
 var q=.6125*exp(-maxf(0,pos.y)/8600.)*speed*speed
 var trim=clampf((kg*9.81/(maxf(q,1.)*area*maxf(.35,cos(roll)))-.31)/4.65,-.06,.135)
 var target=clampf(input.y*.56+trim,-.64,.72)
 if safe and not airborne:target=.138+input.y*.085
 if safe and speed<20 and airborne:target=minf(target,course+.16)
 if mode==1:target=clampf(input.y*.93+trim,-1.,1.)
 var rates=Vector3((target-pitch)*2.9,0,(-input.x*(1.08 if safe else 1.36)-roll)*3.25)
 if mode==2:rates=Vector3(input.y*1.27-(pitch-course-trim)*.91,0,-input.x*2.1)
 if not airborne:
  rates.z=-roll*6
  rates.x=(.135-clampf(speed/30.,0.,1.)*.077+maxf(input.y,0.)*.135-pitch)*4.
 rates.y=9.81*tan(clampf(roll,-1.29,1.29))/maxf(17.,speed)-yaw*.43
 if not airborne:rates.y=-input.x*.42*clampf(speed/9.,0.,1.)
 if stall:rates.x-=.78
 omega=omega.lerp(rates,clampf(dt*turn*(4.4+assist*2.),0,1))
 pitch=clampf(pitch+omega.x*dt,-1.36,1.36)
 roll=wrapf(roll+omega.z*dt,-PI,PI)
 heading+=omega.y*dt
 var basis=orientation()
 var f=-basis.z
 var u=basis.y
 aoa=atan2(-air.dot(u),maxf(3.,air.dot(f)))
 var limit=.286+(.044 if flaps else 0.)
 stall=airborne and (aoa>limit or aoa<-.33) and speed>7.
 var cl=clampf(.31+aoa*4.65+(.38 if flaps else 0.),-1.18,1.56)
 if stall:cl*=maxf(.24,1.-(absf(aoa)-limit)*4.1)
 var lift=q*area*cl*(.78+.22*health)
 var max_g=4.7+frame*.61
 g=clampf(lift/(kg*9.81),-4.,max_g+2.)
 if g>max_g:health-=dt*.09*(g-max_g)
 var norm=air.normalized()
 var side=air.dot(basis.x)
 var drag_coeff=drag+.049*cl*cl+(.058 if flaps else 0.)+(.017*gear if frame>2 else 0.)+(.17 if brake else 0.)+(.19 if stall else 0.)
 var thrust=power*rpm*(.6+.4*health)/(1.+(0. if jet else speed*.009))
 var acc=(f*thrust-norm*q*area*drag_coeff)/kg+Vector3.DOWN*9.81
 acc+=(u-norm*u.dot(norm)).normalized()*g*9.81
 acc-=basis.x*side*(1.9 if airborne else 6.)
 if not airborne:
  acc.y=maxf(0.,acc.y)
  vel=vel.move_toward(Vector3.ZERO,dt*(7.1 if brake else .49))
 if acc.y>.12 and not airborne and speed>11:
  airborne=true
  vel.y=.6
 vel+=acc*dt
 pos+=vel*dt
 var floor_y=ground+1.52-4.4*sin(minf(.0,pitch))*.1-.68*sin(pitch)
 agl=maxf(0.,pos.y-floor_y)
 if not airborne and agl>.55:airborne=true
 if pos.y<=floor_y+.006:
  if airborne:
   touch_speed=absf(vel.y)
   if ground<=-11.9:crash='Suya çarptın'
   elif abs(roll)>.38 or pitch<-.21 or gear<.88:crash='Gövde hasarı'
   elif touch_speed>7.4+parts[6]*.55:crash='Sert iniş'
   else:
    health-=maxf(0.,touch_speed-2.6)*.067
    if touch_speed>3.7:vel.y=touch_speed*.24
  pos.y=floor_y
  airborne=vel.y>.32
  if not airborne:vel.y=0.
 if not airborne:tire+=speed*dt/.36
 if health<=0.:crash='Yapısal hasar'
 distance+=vel.length()*dt
 peak=maxf(peak,pos.y)
 if not pos.is_finite() or not vel.is_finite():crash='Uçuş kesildi'
