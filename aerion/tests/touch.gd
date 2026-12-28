extends SceneTree
func _initialize():call_deferred("exercise")
func touch(hud,id,point,down):
 var event=InputEventScreenTouch.new()
 event.index=id
 event.position=point
 event.pressed=down
 hud._input(event)
func exercise():
 var g=preload("res://main.gd").new()
 root.add_child(g)
 g.set_physics_process(false)
 var h=g.hud
 await process_frame
 h.w=1200
 h.h=800
 h.buttons=[[Rect2(930,689,221,65),"launch"]]
 touch(h,0,Vector2(1000,720),true)
 assert(g.state=="fly")
 touch(h,0,Vector2(1000,720),false)
 touch(h,1,Vector2(83,611),true)
 touch(h,2,Vector2(1042,548),true)
 assert(g.stick.y>.99 and abs(g.f.throttle-.5)<.01)
 touch(h,2,Vector2.ZERO,false)
 assert(g.stick==Vector2.ZERO)
 touch(h,1,Vector2.ZERO,false)
 h.action("pause")
 h.action("stop")
 h.action("home")
 var old=g.cash
 h.action("part0")
 assert(g.cash==old-150)
 g.cash=0
 g.load_state()
 assert(g.cash==old-150 and g.parts[0]==1)
 print("Two touches and save passed")
 quit()
