extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=preload("res://main.gd").new()
 root.add_child(g)
 await process_frame
 g.set_physics_process(false)
 assert(not g.glass_surfaces.is_empty())
 g.set_glass_override(null)
 for i in 6:
  g.parts[0]=i
  g.configure()
  for b in g.blades:assert(b.mesh==g.active_rotor.mesh)
 for i in 5:
  g.preset=i
  g.apply_settings()
  assert(g.world.solar.shadow_enabled==(i>0))
 for i in 8:
  g.world.sector(i)
  await process_frame
  var count=0
  for tile in g.world.get_children():
   if tile is MeshInstance3D and tile.mesh is ArrayMesh:
    var a=tile.mesh.surface_get_arrays(0)
    count+=a[Mesh.ARRAY_INDEX].size()
    var v=a[Mesh.ARRAY_VERTEX]
    for j in v.size():
     var p=v[j]
     assert(abs(p.y-g.world.height(p.x,p.z))<.01)
     if j>=71:assert(p.z>v[j-71].z and p.x==v[j-71].x)
     if j%71!=0:assert(p.x>v[j-1].x and p.z==v[j-1].z)
  assert(count==156800*3)
 print("Render checks passed")
 quit()
