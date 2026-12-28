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
const VNE=[78.,95.,125.,155.,185.,290.,390.,440.,115.,195.,165.,540.]
var vne=0.
var engine_temp=0.
var overspeed=0.
var g_strain=0.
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
var damage_mode=""
var skip_time=-1.
var skip_pos=Vector3.ZERO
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
var _strut_velocity=0.
func setup(index,mods):
 damage_mode=""
 skip_time=-1.
 crash=""
 frame=index
 vne=VNE[index]
 engine_temp=0.
 overspeed=0.
 g_strain=0.
 parts=mods.duplicate()
 while parts.size()<10:parts.append(0)
 jet=index in [5,6,7,11]
 area=[27.,24.,22.,20.,18.,25.,30.,37.,39.,17.,83.,35.][frame]*(1.+parts[1]*.069)
 power=[0.,2160.,3200.,4900.,6900.,16900.,36500.,62700.,6500.,7400.,38500.,76100.][frame]*(1.+parts[0]*.16)
 drag=[.041,.077,.067,.049,.034,.026,.019,.016,.052,.032,.044,.014][frame]*(1.-parts[4]*.053)
 capacity=(650. if index==10 else 240.)+parts[3]*80.
 mass=[385.,655.,790.,935.,1180.,2750.,4900.,7100.,1450.,805.,8650.,7600.][frame]+parts[0]*17+parts[3]*18+parts[1]*10-parts[2]*21
 if index==0:
  pos.y=460
  vel.z=-34
  airborne=true
  pitch=-.04
func orientation():
 return Basis.from_euler(Vector3(pitch,heading,roll))

func _suspension(dt):
 # Implicit spring and damper, with a small rebound travel beyond neutral.
 if compression==0. and _strut_velocity==0.:return
 var frequency=17.+.65*parts[6]
 var damping=2.*frequency*(.46+.066*parts[6])
 var stiffness=frequency*frequency
 _strut_velocity=(_strut_velocity-dt*stiffness*compression)/(1.+dt*(damping+dt*stiffness))
 compression=clampf(compression+dt*_strut_velocity,-.028,.27)
 if absf(compression)<.0001 and absf(_strut_velocity)<.002:
  compression=0.
  _strut_velocity=0.

func _thermal(clearance,safe):
 if not airborne:return 0.
 var low=1.-smoothstep(15.,185.,clearance)
 if frame!=0 and low<=0.:return 0.
 var wave=sin(pos.x*.013+pos.z*.008+t*.41)
 var ripple=sin(pos.z*.026-pos.x*.019+t*1.13)
 var rise=.86*wave+.31*ripple if frame==0 else 0.
 var fade=smoothstep(.5,10.,clearance)*(.14 if safe else 1.)
 return fade*(rise+low*(.25*wave+.21*ripple))

func touchdown(ground):
 var bank=absf(roll)
 var hard=7.4+parts[6]*.55
 var severe=11.5+parts[6]*.7
 damage_mode="fireball"
 if ground<=-11.9:
  if frame==8 and speed<48. and bank<.28 and touch_speed<6.5:
   damage_mode=""
   vel.y=0.
  elif skip_time<0. and speed>28. and bank<.35 and pitch>-.10 and touch_speed<5.5 and health>.18:
   skip_time=t
   skip_pos=Vector3(pos.x,-12.,pos.z)
   damage_mode="skip"
   vel.y=maxf(2.2,touch_speed*.48)
   vel*=.86
   health-=.18
  else:crash="Suya çarptın"
 elif bank>.68 or pitch<-.21 or touch_speed>=severe or health<=0.:
  crash="Sert iniş" if touch_speed>=severe else "Gövde hasarı"
 elif gear>=.88 and touch_speed>hard:
  gear=0.
  health-=.35
  roll=.12*(1. if roll>=0. else -1.)
  vel*=.78
  crash="İniş takımı kırıldı"
  damage_mode="gear"
 elif gear<.88 and bank<.32 and pitch>-.16 and touch_speed<6.2:
  crash="Göbek üstü iniş"
  damage_mode="belly"
 elif bank>=.38 and touch_speed<5.8:
  crash="Kanat hasarı"
  damage_mode="wing"
 elif bank>=.38 or gear<.88:
  crash="Gövde hasarı"
 else:
  damage_mode=""
  health-=maxf(0.,touch_speed-2.6)*.067
  if touch_speed>3.7:vel.y=touch_speed*(.24-.036*parts[6])

func update_heat(dt):
 if frame==0:return
 var afterburner=frame in [7,11] and rpm>.85
 if throttle<.8:
  var cooling=(1.+.8*smoothstep(1000.,2400.,pos.y))*(1.4-.65*throttle)
  engine_temp=move_toward(engine_temp,0.,dt*cooling/14.)
 elif rpm>.90 or afterburner:
  engine_temp=move_toward(engine_temp,1.,dt/(19. if afterburner else 23.))

func update_stress(dt):
 if speed>vne:
  var excess=clampf(speed/vne-1.,0.,.5)
  overspeed=move_toward(overspeed,1.,dt*(.25+1.5*excess))
  health-=dt*.009*smoothstep(.55,1.,overspeed)
 else:
  overspeed=move_toward(overspeed,0.,dt*.72)

func step(dt,stick,ground,gust,mode):
 if damage_mode=="skip" and t-skip_time>.4:damage_mode=""
 if not is_finite(dt) or dt<=0.:return
 if not pos.is_finite() or not vel.is_finite() or not gust.is_finite() or not stick.is_finite() or not is_finite(ground):
  crash='Uçuş kesildi'
  return
 if not is_finite(yaw) or not is_finite(throttle) or not omega.is_finite():
  crash='Uçuş kesildi'
  return
 var safe=mode==0
 var clearance=maxf(0.,pos.y-ground-1.52+.68*sin(pitch))
 t+=dt
 wind=gust
 wind.y+=_thermal(clearance,safe)
 if fuel<=0 or health<.12:throttle=0
 rpm=move_toward(rpm,throttle,dt*(.31 if jet else .56))
 update_heat(dt)
 var heat=smoothstep(.85,1.,engine_temp)
 fuel=maxf(0.,fuel-rpm*dt*(1.-.04*parts[9])/capacity)
 _suspension(dt)
 flap_position=move_toward(flap_position,1. if flaps else 0.,dt*.6)
 var kg=mass+fuel*capacity*.115
 var air=vel-wind*(1. if airborne else 0.)
 var speed_squared=air.length_squared()
 if not is_finite(speed_squared):
  crash='Uçuş kesildi'
  return
 speed=sqrt(speed_squared)
 update_stress(dt)
 var gust_speed=wind.length()
 var course=atan2(air.y,maxf(.5,Vector2(air.x,air.z).length()))
 var agility=.78 if frame==0 else (.91 if frame<=2 else (1.09 if frame<=4 else .93))
 if frame==9:agility=1.52
 if frame==10:agility=.68
 var turn=(1.+parts[5]*.085+parts[2]*.034)*lerpf(1.,agility,.5 if safe else 1.)
 var input=stick
 var assist=clampf((speed-15.)/20.,0.,1.)
 var density=1.225*exp(-clampf(pos.y,0.,60000.)/8600.)
 var q=.5*density*speed_squared
 var load_factor=1./maxf(.32,cos(roll))
 var flap_lift=flap_position*(1.+.04*parts[7])
 var braking=1.+.08*parts[7]
 var avionics=1.+.03*parts[8]
 stall_speed=sqrt(2.*kg*9.81*load_factor/(density*area*(1.56+.22*flap_lift)))
 var trim=clampf((kg*9.81/(maxf(q,1.)*area*maxf(.35,cos(roll)))-.31)/4.65,-.06,.135)
 var target=clampf(input.y*.56+trim,-.64,.72)
 if safe and not airborne:target=.138+input.y*.085
 if safe and speed<20 and airborne:target=minf(target,course+.16)
 if mode==1:target=clampf(input.y*.93+trim,-1.,1.)
 var rates=Vector3((target-pitch)*2.9,0,(-input.x*(1.08 if safe else 1.36)-roll)*3.25)
 if mode==2:rates=Vector3(input.y*1.27-(pitch-course-trim)*.91,0,-input.x*2.1)
 if not airborne:
  rates.z=-roll*6
  var dive=.052*smoothstep(0.,14.,speed) if brake else 0.
  rates.x=(.135-clampf(speed/30.,0.,1.)*.077+maxf(input.y,0.)*.135-dive-pitch)*4.
  rates.y=-(input.x*.42+yaw*.23)*clampf(speed/9.,0.,1.)
 else:
  var authority=clampf(speed/maxf(1.,stall_speed),.24,1.)
  if frame==9:rates.z*=1.52
  rates.z*=authority*(1.-.6*loss)
  rates.x*=lerpf(.55,1.,authority)
  rates.x-=loss*(1.21+maxf(0.,input.y)*.4)
  rates.z+=wing_drop*loss*(.94 if safe else 1.71)
  # Positive heading is left. A right roll initially pulls the nose left.
  var coordinated=9.81*tan(clampf(roll,-1.29,1.29))/maxf(17.,speed)
  var slip=clampf(air.dot(orientation().x)/maxf(speed,6.),-.65,.65)
  var adverse=(.116 if frame==0 else (.041 if jet else .082))*(.44 if safe else 1.)
  var rudder=clampf(yaw,-1.,1.)*(.26 if safe else .43)*authority
  var restoring=clampf(speed*.006,.11,1.18)*slip
  rates.y=coordinated-rudder-restoring-adverse*clampf(omega.z,-1.8,1.8)
  rates.y-=(omega.y-coordinated)*(.32 if safe else .18)
  rates.y+=loss*wing_drop*.28
  if not jet and mode!=0:rates.z+=rpm*.036*(1.-assist)
  rates.z+=wind.y*.017
  # Wind shear and terrain eddies taper off above the ridge.
  var shear=smoothstep(3.5,7.,gust_speed)
  var ridge=(1.-smoothstep(0.,120.,clearance))*smoothstep(50.,170.,speed)
  var turbulence=(.68*shear+.74*ridge)*smoothstep(4.,19.,clearance)
  rates.x+=turbulence*(.043*sin(t*4.7)+.023*sin(t*9.1+.4))
  rates.z+=turbulence*(.092*sin(t*3.3+1.7)+.046*sin(t*7.2))
  rates.z*=1.+.018*parts[5]+.012*parts[2]

 omega=omega.lerp(rates,1.-exp(-dt*turn*(4.4+assist*2.)))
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
 risk/=avionics
 if not stall and airborne and (incidence>=1. or (slow>.22 and aoa>.11)):
  stall=true
  wing_drop=signf(roll) if absf(roll)>.07 else (-1. if wind.x>0 else 1.)
 if not airborne or (incidence<.69 and speed>stall_speed*.81):stall=false
 loss=move_toward(loss,1. if stall else 0.,dt*(1.64 if stall else 1.18))
 var mach=speed/340.
 var wave=0.
 if jet and frame>=6:wave=smoothstep(.85,.965,mach)*(1.-smoothstep(.985,1.05,mach))
 var stall_buffet=maxf(smoothstep(.76,1.,risk),loss)
 var vibration=maxf(stall_buffet,wave*(.093 if safe else .14))
 vibration+=.075*heat*rpm+.5*overspeed
 buffet=lerpf(buffet,minf(1.,vibration),minf(1.,dt*7.))
 var cl=clampf(.31+aoa*4.65+.38*flap_lift,-1.18,1.56+.22*flap_lift)
 cl*=1.-.74*loss
 var ground_effect=1.-smoothstep(.01,6.,clearance)
 var free_cl=cl
 if cl>0.:
  cl*=1.+ground_effect*(.14 if frame==0 else (.09 if jet else .115))
 var lift=q*area*cl*(.78+.22*health)
 var max_g=[4.7,5.31,5.92,6.53,7.14,7.75,8.36,8.97,4.8,10.,4.4,9.6][frame]*avionics
 g=clampf(lift/(kg*9.81),-4.,max_g+2.)
 if g>5.:
  g_strain=move_toward(g_strain,1.,dt*(.18+.092*(g-5.)))
 elif g< -2.2:
  g_strain=move_toward(g_strain,-1.,dt*(.36+.16*(-g-2.2)))
 else:
  g_strain=move_toward(g_strain,0.,dt*.83)
 load_damage=move_toward(load_damage,clampf(g-max_g,0.,2.),dt*4./avionics)
 health-=dt*.09*load_damage
 var norm=air.normalized()
 var side=air.dot(basis.x)
 # Base induced drag on free-air lift so the cushion doesn't cancel its reduction.
 var induced=.049*free_cl*free_cl*(1.-.33*ground_effect)*(1.-.023*parts[2]-.012*parts[5])
 var drag_coeff=drag+induced+.058*flap_position+(.017*gear if frame>2 else 0.)+(.17*braking if brake else 0.)+.155*loss+.06*stall_buffet
 var thrust=power*rpm*(.6+.4*health)/(1.+(0. if jet else speed*.009))
 thrust*=1.-.12*heat
 thrust*=1.+.05*parts[9]*smoothstep(.68,.95,rpm)
 thrust*=pow(density/1.225,.38 if jet else (.87 if frame<=2 else .71))
 drag_coeff+=wave*(.0068 if frame==6 else .0059)
 var acc=(f*thrust-norm*q*area*drag_coeff)/kg+Vector3.DOWN*9.81
 acc+=(u-norm*u.dot(norm)).normalized()*g*9.81
 if airborne:
  var side_coeff=1.06 if frame==0 else (1.32 if jet else 1.64)
  var side_rate=q*area*side_coeff/(kg*maxf(speed,3.))
  acc-=basis.x*side*minf(side_rate,.9/dt)
 else:
  acc-=basis.x*side*minf(6.,.9/dt)
  acc.y=maxf(0.,acc.y)
  var grip=.72 if gust_speed>3.5 else 1.
  var crosswind=clampf(wind.dot(basis.x),-12.,12.)
  acc+=basis.x*crosswind*.19*smoothstep(5.,32.,speed)*smoothstep(3.5,5.,gust_speed)
  vel=vel.move_toward(Vector3.ZERO,dt*(7.1*braking*grip if brake else .49))
 if acc.y>.12 and not airborne and speed>11:
  airborne=true
  vel.y=.48
 impact=vel
 var next_vel=vel+acc*dt
 var next_pos=pos+next_vel*dt
 if not is_finite(next_vel.length_squared()) or not next_pos.is_finite():
  crash='Uçuş kesildi'
  return
 vel=next_vel
 pos=next_pos
 var floor_y=ground+1.52-4.4*sin(minf(.0,pitch))*.1-.68*sin(pitch)
 agl=maxf(0.,pos.y-floor_y)
 if not airborne and agl>.55:airborne=true
 if pos.y<=floor_y+.006:
  if airborne:
   impact=vel
   touch_speed=absf(vel.y)
   compression=minf(.24,compression+touch_speed*.008)
   _strut_velocity=minf(6.5,touch_speed*1.18)

   touchdown(ground)
   if crash:return
  pos.y=floor_y
  airborne=vel.y>.32
  if not airborne:vel.y=0.
 if not airborne and ground<=-11.9 and frame!=8:
  crash="Suya çarptın"
  damage_mode="fireball"
 elif health<=0.:
  crash="Yapısal hasar"
  damage_mode="fireball"
 if not airborne:tire+=speed*dt/.36
 distance+=vel.length()*dt
 peak=maxf(peak,pos.y)
 if not pos.is_finite() or not vel.is_finite():crash='Uçuş kesildi'
