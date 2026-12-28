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
var loss=0.
var risk=0.
var stall_speed=0.
var buffet=0.
var impact=Vector3.ZERO
var compression=0.
var flap_position=0.
var wing_drop=0.
var load_damage=0.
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
 compression=move_toward(compression,0.,dt*.54)
 flap_position=move_toward(flap_position,1. if flaps else 0.,dt*.6)
 var kg=mass+fuel*capacity*.115
 var air=vel-wind*(1. if airborne else 0.)
 speed=air.length()
 var course=atan2(air.y,maxf(.5,Vector2(air.x,air.z).length()))
 var safe=mode==0
 var turn=1.+parts[5]*.085
 var input=stick
 var assist=clampf((speed-15.)/20.,0.,1.)
 var q=.6125*exp(-maxf(0,pos.y)/8600.)*speed*speed
 var density=1.225*exp(-maxf(0,pos.y)/8600.)
 var load_factor=1./maxf(.32,cos(roll))
 stall_speed=sqrt(2.*kg*9.81*load_factor/(density*area*(1.56+.22*flap_position)))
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
 if airborne:
  var authority=clampf(speed/maxf(1.,stall_speed),.24,1.)
  rates.z*=authority*(1.-.6*loss)
  rates.x*=lerpf(.55,1.,authority)
  rates.x-=loss*(1.21+maxf(0.,input.y)*.4)
  rates.z+=wing_drop*loss*(.94 if safe else 1.71)
  rates.y+=loss*wing_drop*.28
  if not jet and mode!=0:rates.z+=rpm*.036*(1.-assist)
  rates.z+=wind.y*.017
  rates.y-=air.dot(orientation().x)*.006

 omega=omega.lerp(rates,clampf(dt*turn*(4.4+assist*2.),0,1))
 pitch=clampf(pitch+omega.x*dt,-1.36,1.36)
 roll=wrapf(roll+omega.z*dt,-PI,PI)
 heading+=omega.y*dt
 var basis=orientation()
 var f=-basis.z
 var u=basis.y
 aoa=atan2(-air.dot(u),maxf(3.,air.dot(f)))
 var limit=.286+.044*flap_position
 var incidence=aoa/limit if aoa>=0 else -aoa/.33
 var slow=clampf((stall_speed-speed)/maxf(stall_speed,1.),0.,1.)
 risk=maxf(incidence,minf(1.15,.83+slow*1.45) if slow>0 and aoa>.13 else 0.) if airborne else 0.
 if not stall and airborne and (incidence>=1. or (slow>.22 and aoa>.11)):
  stall=true
  wing_drop=signf(roll) if absf(roll)>.07 else (-1. if wind.x>0 else 1.)
 if not airborne or (incidence<.69 and speed>stall_speed*.81):stall=false
 loss=move_toward(loss,1. if stall else 0.,dt*(1.64 if stall else 1.18))
 buffet=lerpf(buffet,maxf(smoothstep(.76,1.,risk),loss),minf(1.,dt*7.))
 var cl=clampf(.31+aoa*4.65+.38*flap_position,-1.18,1.56+.22*flap_position)
 cl*=1.-.74*loss
 var ground_effect=1.-smoothstep(.01,6.,agl)
 var lift=q*area*cl*(.78+.22*health)
 var max_g=4.7+frame*.61
 g=clampf(lift/(kg*9.81),-4.,max_g+2.)
 load_damage=move_toward(load_damage,clampf(g-max_g,0.,2.),dt*4.)
 health-=dt*.09*load_damage
 var norm=air.normalized()
 var side=air.dot(basis.x)
 var drag_coeff=drag+.049*cl*cl*(1.-.33*ground_effect)+.058*flap_position+(.017*gear if frame>2 else 0.)+(.17 if brake else 0.)+.155*loss+.06*buffet
 var thrust=power*rpm*(.6+.4*health)/(1.+(0. if jet else speed*.009))
 var mach=speed/340.
 drag_coeff+=.005*exp(-pow((mach-1.)/.145,2.))
 var acc=(f*thrust-norm*q*area*drag_coeff)/kg+Vector3.DOWN*9.81
 acc+=(u-norm*u.dot(norm)).normalized()*g*9.81
 acc-=basis.x*side*(1.9 if airborne else 6.)
 if not airborne:
  acc.y=maxf(0.,acc.y)
  vel=vel.move_toward(Vector3.ZERO,dt*(7.1 if brake else .49))
 if acc.y>.12 and not airborne and speed>11:
  airborne=true
  vel.y=.48
 impact=vel
 vel+=acc*dt
 pos+=vel*dt
 var floor_y=ground+1.52-4.4*sin(minf(.0,pitch))*.1-.68*sin(pitch)
 agl=maxf(0.,pos.y-floor_y)
 if not airborne and agl>.55:airborne=true
 if pos.y<=floor_y+.006:
  if airborne:
   impact=vel
   touch_speed=absf(vel.y)
   compression=minf(.24,touch_speed*.041)

   if ground<=-11.9:crash='Suya çarptın'
   elif abs(roll)>.38 or pitch<-.21 or gear<.88:crash='Gövde hasarı'
   elif touch_speed>7.4+parts[6]*.55:crash='Sert iniş'
   if crash:return
   else:
    health-=maxf(0.,touch_speed-2.6)*.067
    if touch_speed>3.7:vel.y=touch_speed*.24
  pos.y=floor_y
  airborne=vel.y>.32
  if not airborne:vel.y=0.
 if not airborne and ground<=-11.95:crash="Suya çarptın"
 if not airborne:tire+=speed*dt/.36
 if health<=0.:crash='Yapısal hasar'
 distance+=vel.length()*dt
 peak=maxf(peak,pos.y)
 if not pos.is_finite() or not vel.is_finite():crash='Uçuş kesildi'
