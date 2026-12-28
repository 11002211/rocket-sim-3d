extends SceneTree
func _init():
 for i in 8:
  var f=preload("res://flight.gd").new()
  f.setup(i,[0,0,0,0,0,0,0])
  f.throttle=1.
  for j in 1800:
   var input=Vector2(0,.37 if j>380 and j<920 else 0.)
   f.step(1./60,input,0.,Vector3.ZERO,0)
   if j%300==299:print(i," ",j," ",f.pos," v ",int(f.speed)," ",f.crash," aoa ",snapped(f.aoa,.01))
 quit()
