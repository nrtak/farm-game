extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.clock_minutes=800;f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.interior_progress.greenhouse=true
 var rules=preload("res://DoorEntry.gd")
 for door in rules.doors(f):
  var area="town"
  if door.name in ["Home","Barn","Greenhouse"]:area="farm"
  elif f.REGIONAL_ROOMS.has(door.name):area=f.REGIONAL_ROOMS[door.name][0]
  var origin=preload("res://OutdoorContinuity.gd").origin_for(f,area)
  f.travel_to(area,door.point+door.out*100-origin,false);f.close_dialogue();f.door_retry=0
  await physics_frame
  var sign_found=false
  for marker in get_nodes_in_group(&"door_nameboards"):
   if marker.global_position.distance_to(door.point)>4:continue
   var tap=marker.to_global(marker.sign_area.get_center()+Vector2(marker.sign_area.size.x*.42,0))
   assert(rules.tap_target(f,tap)==door.point,"Nameboard tap: "+door.name)
   sign_found=true
  assert(sign_found,"Missing sign: "+door.name)
  f.polish.plan(door.point)
  assert(not f.polish.path.is_empty(),"Current route exists: "+door.name)
  var entered=false
  for frame in range(180):
   var before=f.player.position;var direction=f.polish.direction(Vector2.ZERO)
   f.player.velocity=direction*180
   if not f.polish.path.is_empty():f.player.velocity=f.player.velocity.limit_length(f.player.position.distance_to(f.polish.path[0])*60)
   f.player.move_and_slide();f.polish.constrain_motion(before);f.check_walk_exits()
   if f.inside_house or f.location=="shop":entered=true;break
   await physics_frame
  if not entered:print(door, f.player.position-door.point, f.polish.path, f.location, f.dialogue_open, f.player.velocity)
  assert(entered,"Physical doorway entry: "+door.name)
  assert((f.inside_house and door.name=="Home") or f.shop_name==door.name,"Correct destination: "+door.name)
  print("ENTERED: ",door.name)
 print("PASS: physical tap routes enter every current outdoor building at the correct doorway")
 quit()
