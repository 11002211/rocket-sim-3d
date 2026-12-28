extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=preload("res://main.gd").new()
 root.add_child(g)
 await process_frame
 g.set_physics_process(false)
 var h=g.hud
 var initial=g.cash
 h.action("fleet")
 for i in 8:
  h.action("type"+str(i))
  assert(g.frame==1 and g.preview==i and g.f.frame==i)
  assert(g.plane.get_node(["Span0","Upper","Span2","Span3","Span4","Span5","Span6","Delta"][i]).visible)
 h.action("buy")
 assert(g.cash==initial and g.frame==1)
 h.action("home")
 h.action("resume_profile")
 assert(g.frame==3 and g.parts[0]==4 and g.cash==1118 and g.job==3)
 h.action("garage")
 h.action("engine")
 assert(g.f.parts[0]==5 and g.parts[0]==4 and g.plane.get_node("Motor5").visible)
 h.action("engine")
 h.action("paint")
 h.action("swatch9")
 assert(g.cash==1118 and g.palette[3]==2)
 h.action("applypaint")
 var cost=g.price(9)
 assert(g.cash==1118-cost and g.palette[3]==9)
 h.action("applypaint")
 assert(g.cash==1118-cost)
 h.action("fleet")
 h.action("type2")
 h.action("buy")
 assert(g.cash==1118-cost and g.frame==3)
 h.action("buy")
 assert(g.cash==1118-cost-850 and g.frame==2)
 g.cash=0
 g.load_state()
 assert(g.frame==2 and g.cash==1118-cost-850)
 g.job=-1
 g.launch()
 g.f.airborne=true
 g.f.pos=Vector3(0,140,160)
 g.f.vel=Vector3(0,0,-12)
 g.f.pitch=.57
 g.stick=Vector2.UP*-1.
 var maxloss=0.
 for i in 100:
  g._physics_process(1./60)
  maxloss=maxf(maxloss,g.f.loss)
 print("Stall response ",maxloss)
 assert(maxloss>.24)
 g.launch()
 g.f.pos=Vector3(0,8,21)
 g.f.vel=Vector3(0,-20,-38)
 g.f.pitch=-.55
 g.f.roll=.45
 g.stick=Vector2(.55,-.95)
 g.f.airborne=true
 for j in 90:
  g._physics_process(1./60)
  if g.state=="impact":break
 assert(g.state=="impact" and g.breakdown.fire)
 for k in 220:g._physics_process(1./60)
 assert(g.state=="end")
 h.action("replay")
 for k in 300:g._physics_process(1./60)
 h.action("home")
 assert(g.plane.visible and g.breakdown==null)
 print("Marketplace, restoration, stall, crash and replay passed")
 g.alert.reset()
 await create_timer(.3).timeout
 quit()
