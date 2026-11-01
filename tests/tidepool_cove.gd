extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.clock_minutes=800
 var cove=preload("res://world/angled/TidepoolCove.gd")
 var continuity=preload("res://OutdoorContinuity.gd")
 var origin=f.REGION_ORIGINS.harbor
 f.travel_to("harbor",Vector2(420,330),false);await physics_frame
 assert(not f.regions.harbor.is_walkable(cove.CENTER),"Tidepool basin remains water")
 assert(not continuity.walkable(f,origin+cove.CENTER),"World mask protects the basin")
 var walk=[Vector2(350,300),Vector2(100,225),Vector2(-120,190),Vector2(-480,200),Vector2(-790,170),Vector2(-1010,-60),Vector2(-1000,-360),Vector2(-690,-545),Vector2(-320,-485),Vector2(-120,-330)]
 for point in walk:
  assert(f.regions.harbor.is_walkable(point),"Cove perimeter is walkable: "+str(point))
  assert(continuity.walkable(f,origin+point),"Cove appears in joined world")
 for point in [Vector2(-1400,-200),Vector2(-600,-800),Vector2(115,555)]:assert(not f.regions.harbor.is_walkable(point),"Ocean remains closed: "+str(point))
 assert(f.regions.harbor.is_walkable(Vector2(1020,735)),"Former pool site is open beach")
 f.player.position=origin+Vector2(-480,200)
 await physics_frame
 f.polish.plan(origin+Vector2(-1000,-360));assert(not f.polish.path.is_empty(),"Tap path routes around basin")
 for point in f.polish.path:assert(continuity.walkable(f,point),"Planned path stays on rock shelf")
 for i in range(1000):
  var before=f.player.position;f.player.velocity=f.polish.direction(Vector2.ZERO)*220
  if not f.polish.path.is_empty():f.player.velocity=f.player.velocity.limit_length(f.player.position.distance_to(f.polish.path[0])*60)
  f.player.move_and_slide();f.polish.constrain_motion(before)
  assert(continuity.walkable(f,f.player.position),"Physical cove walk stays safe")
  if f.polish.path.is_empty():break
 assert(f.player.position.distance_to(origin+Vector2(-1000,-360))<20,"Physical walk reaches far overlook")
 print("PASS: dedicated tidepool cove, safe approach and full perimeter path; pool and ocean closed, old beach clear");quit()
