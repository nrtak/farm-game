extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.interior_progress.greenhouse=true
 f.travel_to("farm",Vector2(1485,400),false);await physics_frame
 var rules=preload("res://DoorEntry.gd")
 for door in rules.doors(f):
  var out:Vector2=door.out;f.polish.path.clear()
  f.player.position=door.point+out*35
  for velocity in [Vector2.ZERO,out*100,out.orthogonal()*100,-out.orthogonal()*100]:
   f.player.velocity=velocity;assert(not rules.wants(f,door),"No proximity/pass-by entry: "+door.name)
  f.player.velocity=-out*100;f.update_walk(0,true,-out)
  assert(not rules.wants(f,door),"Manual walking is handled separately from tap routes: "+door.name)
  var side:Vector2=out.orthogonal()
  f.player.position=door.point+out*44+side*42
  assert(rules.walking_in(f,door,-side),"Side approach inside the marked radius: "+door.name)
  f.player.position=door.point+out*75
  assert(not rules.walking_in(f,door,-out),"Outside the marked radius: "+door.name)
  f.player.position=door.point+out*35
  assert(not f.polish.clear_position(door.point-out*35),"Visible facade blocks the player: "+door.name)
  assert(rules.walking_in(f,door,-out),"Walking into the sill should enter: "+door.name)
  assert(not rules.walking_in(f,door,out.orthogonal()),"Passing the sill must not enter: "+door.name)
  assert(rules.offered(f)==door.name,"Named entrance from the front: "+door.name)
  f.update_walk(0,true,out);assert(rules.offered(f).is_empty(),"No prompt facing away: "+door.name)
  f.player.position=door.point+out.orthogonal()*50;assert(not rules.wants(f,door),"No sideways entry: "+door.name)
  f.player.position=door.point+out*30;f.player.velocity=Vector2.ZERO
  f.polish.path.assign([door.point+out.orthogonal()*100]);assert(not rules.wants(f,door),"Unrelated path: "+door.name)
  f.polish.path.assign([door.point]);assert(rules.wants(f,door),"Tapped door: "+door.name)
  assert(rules.tap_target(f,door.point)==door.point,"Live doorway tap: "+door.name)
 print("PASS: all doorstep radii accept angled or side approaches, stop at facades and preserve unrelated routes")
 quit()
