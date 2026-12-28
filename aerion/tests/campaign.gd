extends SceneTree
func _initialize():call_deferred("go")
func go():
 var g=preload("res://main.gd").new()
 root.add_child(g)
 await process_frame
 g.set_physics_process(false)
 for i in 16:
  g.frame=[1,1,1,1,2,2,0,1,4,3,4,1,5,6,6,7][i]
  g.parts=[1,1,1,0,1,0,0]
  g.job=i
  g.launch()
  var f=g.f
  for k in 9300:
   var cmd=Vector2.ZERO
   if not f.airborne:cmd.y=.57
   else:
    match i:
     0,2,10:cmd.y=.47
     13:cmd.y=.84
     1,4,8,12,14,15:
      var h=24 if i==4 else (69 if i in [1,8] else 250)
      cmd.y=clampf((h-f.pos.y)*.014-f.vel.y*.023,-.34,.47)
      if f.jet:g.target_gear=0.
     7,11:cmd.y=-.127 if f.agl>4 else 0.
     3,5,9:
      var delta=g.gates[g.gate].position-f.pos
      cmd.y=clampf((delta.y/maxf(85.,-delta.z))/.54,-.24,.49)
      cmd.x=clampf((atan2(delta.x,maxf(80.,-delta.z))+f.heading-f.wind.x/maxf(f.speed,15.))*2.,-.67,.67)
   g.stick=cmd
   g._physics_process(1./60)
   if g.state!='fly':break
  print('Trial ',i,' ',g.win,' ',f.pos,' time ',int(f.t),' speed ',int(f.speed*3.6),' ',g.gate,' ',g.state,' ',g.result)
  await process_frame
 g.alert.reset()
 await create_timer(.3).timeout
 quit()
