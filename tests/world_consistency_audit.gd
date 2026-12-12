extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.clock_minutes=800
 var c=preload("res://OutdoorContinuity.gd");var origin=f.REGION_ORIGINS.harbor
 var water=[Vector2(-1300,-250),Vector2(-1240,-220),Vector2(-600,-700),preload("res://world/angled/TidepoolCove.gd").basin_point(Vector2(500,500)),preload("res://world/angled/TidepoolCove.gd").basin_point(Vector2(520,500))]
 for area in c.AREAS:
  f.location=area
  for point in water:assert(not c.walkable(f,origin+point),"Coast and pool limits do not depend on the current map: "+area+str(point))
 await physics_frame
 for point in [preload("res://world/angled/TidepoolCove.gd").basin_point(Vector2(500,500)),preload("res://world/angled/TidepoolCove.gd").basin_point(Vector2(520,500))]:assert(f.polish.blocked(origin+point),"Painted pool has a matching physical collider")
 assert(f.regions.harbor.is_walkable(f.regions.harbor.safe_point(Vector2(-1000,-360))),"Retired offshore saves recover on dry beach")
 var landmarks=[Vector2(965,709),Vector2(931,465),Vector2(350,300)]
 for point in landmarks:
  f.travel_to("harbor",point,false);f.coins=613;f.friendship.Akira=37;f.save_game(false)
  f.player.position=Vector2.ZERO;f.load_game()
  assert(f.location=="harbor" and f.player.position.distance_to(origin+point)<1,"Cove save restores exact safe position")
  assert(f.coins==613 and f.friendship.Akira==37,"Cove reload preserves progress")
 f.travel_to("harbor",Vector2(965,709),false);f.save_game(false)
 var data=f.read_saved_json(f.SAVE_FILE);var old=origin+preload("res://world/angled/TidepoolCove.gd").basin_point(Vector2(500,500));data.x=old.x;data.y=old.y
 var file=FileAccess.open(f.SAVE_FILE,FileAccess.WRITE);file.store_string(JSON.stringify(data));file.close()
 f.load_game()
 assert(c.walkable(f,f.player.position),"Old water-edge save recovers onto dry land")
 assert(f.player.position.distance_to(old)<200,"Recovery stays near the cove instead of teleporting to the main beach")
 f.save_game(false);var recovered=f.player.position;f.load_game();assert(f.player.position.distance_to(recovered)<1,"Recovered position reloads consistently")
 for outside in [Vector2(2911,80),Vector2(3471,-1160)]:
  assert(not c.walkable(f,outside),"Adjacent map corners must not create isolated strips of walkable land")
 var map=preload("res://WorldMiniMap.gd").new();map.farm=f
 f.interior_progress.greenhouse=true
 for door in preload("res://DoorEntry.gd").doors(f):
  if door.name=="Home":continue
  f.enter_shop(door.name,true)
  assert(map.world_location().distance_to(door.point)<.1,"Indoor map marker stays at the real doorway: "+door.name)
  f.close_dialogue()
 f.enter_shop("Upper Floor",true);assert(map.world_location()==f.farmhouse.DOOR_POSITION,"Upper floor stays at home on the map")
 f.enter_shop("Hiro Cabin",true);assert(map.world_location().distance_to(f.TOWN_ORIGIN+f.town.return_point("Hiro Cabin"))<.1,"Legacy room uses its real return location")
 map.free()
 for child in f.get_children():
  if child.get_script()==preload("res://world/angled/TidepoolCove.gd"):
   for prop in child.get_children():
    if prop is Sprite2D:assert(prop.use_parent_material,"Cove artwork shares seasonal treatment")
 f.travel_to("harbor",Vector2(965,709),false);f.coins=417;f.friendship.Akira=39;f.save_game(false)
 var saved=f.player.position;f.queue_free();await process_frame
 var restored=load("res://Main.tscn").instantiate();root.add_child(restored);await process_frame
 restored.set_physics_process(false)
 assert(restored.location=="harbor" and restored.player.position.distance_to(saved)<1,"Cold launch restores the cove position")
 assert(restored.coins==417 and restored.friendship.Akira==39,"Cold launch retains progress")
 assert(c.walkable(restored,restored.player.position),"Cold launch starts on safe cove land")
 print("PASS: location-independent coastline limits, protected painted pools, cove save/reload nearby recovery of older saves, accurate indoor map markers, seasonal cove artwork and cold launch");quit()
