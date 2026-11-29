extends SceneTree
const COVE=preload("res://world/angled/TidepoolCove.gd")
var f
var failures:Array[String]=[]
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures.append(message);print("FAIL: "+message)
func follow(target:Vector2,label:String):
 f.polish.plan(target)
 check(not f.polish.path.is_empty(),label+" has a complete tap route")
 if f.polish.path.is_empty():return
 var still=0
 for i in range(5000):
  var before=f.player.position
  f.player.velocity=f.polish.direction(Vector2.ZERO)*300
  if not f.polish.path.is_empty():f.player.velocity=f.player.velocity.limit_length(f.player.position.distance_to(f.polish.path[0])*60)
  f.player.move_and_slide();f.polish.constrain_motion(before);f.check_walk_exits()
  if f.inside_house or f.location=="shop":check(false,label+" does not enter an unrelated building");return
  if f.player.position.distance_to(target)<18:break
  still=still+1 if f.player.position.distance_to(before)<.01 else 0
  if still>90:check(false,label+" stalls at "+str(f.player.position-f.REGION_ORIGINS.harbor));return
 check(f.player.position.distance_to(target)<18,label+" reaches its actual destination")
func run():
 f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=780
 var origin=f.REGION_ORIGINS.harbor
 f.travel_to("harbor",Vector2(420,330),false);await physics_frame
 var start=Vector2(100,225);var finish=Vector2(420,330);var bad=[]
 for i in range(161):
  var point=start.lerp(finish,i/160.0)
  if not f.polish.clear_position(origin+point):bad.append(point)
 check(bad.is_empty(),"Continuous body-clear beach/cove join; blocked samples: "+str(bad))
 if not bad.is_empty():quit(1);return
 # Walk both directions through the join with real body movement, not just a mask query.
 for pair in [[start,finish],[finish,start]]:
  f.travel_to("harbor",pair[0],false);var target=origin+pair[1]
  for i in range(240):
   var before=f.player.position;f.player.velocity=(target-before).normalized()*180
   f.player.velocity=f.player.velocity.limit_length(before.distance_to(target)*60)
   f.player.move_and_slide();f.polish.constrain_motion(before);f.check_walk_exits()
   if f.player.position.distance_to(target)<5:break
  check(f.player.position.distance_to(target)<5,"Manual walking crosses the old invisible edge in both directions")
 var cove_target=origin+Vector2(-480,200)
 var town_target=f.TOWN_ORIGIN+f.town.safe_point(f.town.G.project(Vector2(300,910)))
 f.travel_to("harbor",Vector2(-480,200),false);f.save_game(false);f.load_game();await physics_frame
 follow(town_target,"Saved tidepool position to village")
 check(f.location=="town","Return trip actually arrives in village")
 follow(cove_target,"Village back to tidepools")
 check(f.location=="harbor","Return trip actually arrives in harbor cove")
 for point in [COVE.CENTER,Vector2(-1400,-200),Vector2(-600,-800),Vector2(115,555)]:
  check(not f.polish.clear_position(origin+point),"Tidepool water and open ocean remain blocked: "+str(point))
 if failures.is_empty():print("PASS: continuous beach/cove join, physical crossings both ways, saved cove-to-village tap route and return, protected water")
 quit(0 if failures.is_empty() else 1)
