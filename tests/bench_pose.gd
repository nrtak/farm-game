extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue()
 var places=f.get_node("VillagePlaces")
 var tested=0
 for entry in places.PLACES:
  if not entry[3].begins_with("Sit"):continue
  var offset=f.TOWN_ORIGIN if entry[0]=="town" else f.REGION_ORIGINS[entry[0]]
  f.travel_to(entry[0],places.point(entry)-offset,false)
  f.player.position=places.point(entry)+Vector2(0,32)
  assert(f.polish.clear_position(f.player.position),"Bench reachable from the front")
  assert(f.interaction_action()=="village_place" and places.action_label()=="Sit",str(entry[2]," action: ",f.interaction_action()," / ",places.action_label()))
  tested+=1
  var original=f.player.position
  f.window_focused=true;f.interact();await process_frame
  assert(is_instance_valid(places.seated) and not f.farmer.visible)
  assert(f.player.position==original,"Sitting never moves the saved collision body")
  f.close_dialogue();await process_frame
  assert(not is_instance_valid(places.seated) and f.farmer.visible and f.player.position==original)
 assert(tested==3,"Harbor and both tea park benches are covered")
 print("PASS: sit and stand at both park benches and the harbor bench without moving the player")
 quit()
