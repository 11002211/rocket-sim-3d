extends SceneTree
func _initialize():call_deferred("go")
func go():
 var g=preload("res://main.gd").new()
 root.add_child(g)
 await process_frame
 g.set_physics_process(false)
 g.job=-2
 for i in 8:
  g.zone=i
  for j in 12:
   g.task=j
   g.launch()
   var c=g.contract
   var f=g.f
   for n in c.targets.size():
    var p=c.targets[n].position
    f.airborne=true
    f.pos=p
    f.vel=Vector3.ZERO
    f.agl=50
    if c.ACTIONS[j]!='':
     f.pos.y+=50
     g.hud.action('drop')
    for k in 300:
     c.tick(g,1./60)
     if c.index>n:break
   if not g.win:print('Failed ',i,' ',j)
   await process_frame
 print("Contract targets ",g.completed.size())
 g.alert.reset()
 await create_timer(.3).timeout
 quit()
