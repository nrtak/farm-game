extends SceneTree
var f
var failures:Array[String]=[]
func _initialize():call_deferred("run")
func check(ok:bool,message:String):
 if not ok:failures.append(message);print("FAIL: "+message)
func walk_to(target:Vector2,label:String):
 f.polish.plan(target);check(not f.polish.path.is_empty(),label+" has a route")
 if f.polish.path.is_empty():return
 var stuck=0
 for i in range(4000):
  var before=f.player.position;f.player.velocity=f.polish.direction(Vector2.ZERO)*260
  if not f.polish.path.is_empty():f.player.velocity=f.player.velocity.limit_length(f.player.position.distance_to(f.polish.path[0])*60)
  f.player.move_and_slide();f.polish.constrain_motion(before)
  if f.player.position.distance_to(target)<18:break
  stuck=stuck+1 if f.player.position.distance_to(before)<.01 else 0
  if stuck>90:break
 check(f.player.position.distance_to(target)<18,label+" physically reaches destination")
func run():
 f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=780
 var cove=preload("res://world/angled/TidepoolCove.gd");var origin=f.REGION_ORIGINS.harbor
 f.travel_to("harbor",Vector2(500,350),false);await physics_frame
 check(cove.ACCESS_WIDTH>=150,"Tidepool walkway is at least 150 logical pixels wide")
 var side=(cove.ACCESS_END-cove.ACCESS_START).normalized().orthogonal()
 for lane in [-55,-28,0,28,55]:
  var start=origin+cove.ACCESS_START+side*lane;var finish=origin+cove.ACCESS_END+side*lane
  check(f.polish.segment_clear(start,finish),"Full body clearance across wider approach lane "+str(lane))
  for pair in [[start,finish],[finish,start]]:
   f.player.position=pair[0];walk_to(pair[1],"Wide entrance lane "+str(lane))
 var painted=false
 for node in f.get_children():
  if node.get_script()==cove:
   for child in node.get_children():
    if child.has_meta("painted_tidepool_basin"):painted=child.texture.resource_path.ends_with("tidepool-cove-v1.png")
 check(painted,"Original detailed painted tidepool is used in the actual game")
 f.travel_to("harbor",Vector2(870,300),false);walk_to(origin+Vector2(830,60),"Harbor courtyard through new fence opening");walk_to(origin+Vector2(870,300),"Harbor courtyard return")
 f.travel_to("mountain",Vector2(800,1080),false);origin=f.REGION_ORIGINS.mountain
 walk_to(origin+Vector2(50,780),"Highland lower clearing via forest loop");walk_to(origin+Vector2(800,1080),"Highland lower clearing return")
 for x in range(70,480,30):
  check(f.polish.clear_position(origin+Vector2(x,540)),"East-west crossing of former pond")
 for y in range(330,761,25):
  check(f.polish.clear_position(origin+Vector2(180,y)),"North-south crossing of former pond")
 walk_to(origin+Vector2(275,540),"Former pond center")
 check(f.polish.clear_position(origin+Vector2(180,762)),"Reclaimed stream bed is walkable south of the hot spring")
 walk_to(origin+Vector2(120,310),"Highland upper clearing");walk_to(origin+Vector2(800,1080),"Highland upper clearing return")
 for trip in [
  ["farm",Vector2(175,680),Vector2(175,1630)],
  ["farm",Vector2(2830,680),Vector2(2830,1630)],
  ["tea",Vector2(1060,960),Vector2(1480,960)],
  ["historic",Vector2(700,700),Vector2(358,700)],
  ["historic",Vector2(270,965),Vector2(1440,965)]]:
  f.travel_to(trip[0],trip[1],false);await physics_frame
  var start:Vector2=f.polish.area_origin()+trip[1]
  var finish:Vector2=f.polish.area_origin()+trip[2]
  check(f.polish.segment_clear(start,finish),"Open ground along "+str(trip))
  walk_to(finish,"Outward walk "+str(trip))
  walk_to(start,"Return walk "+str(trip))
 for point in [Vector2(328,700),Vector2(240,965)]:
  check(not f.polish.clear_position(f.REGION_ORIGINS.historic+point),"The visible western bank stops at the water")
 f.travel_to("farm",Vector2(175,1200),false)
 check(f.perspective.outdoor_frame_offset(1400)>100,"West edge frames the playable fields")
 f.player.position=Vector2(2830,1200)
 check(f.perspective.outdoor_frame_offset(1400)<-100,"East edge frames the playable fields")
 f.player.position=Vector2(1500,1200)
 check(is_zero_approx(f.perspective.outdoor_frame_offset(1400)),"The middle of the farm stays centered")
 check(not f.polish.clear_position(Vector2(-1580,-1840)),"Close map corners cannot create an isolated walkable patch offshore")
 f.enter_shop("Barn",true);await physics_frame
 f.player.position=f.SHOP_ORIGIN+Vector2(550,650)
 walk_to(f.SHOP_ORIGIN+Vector2(945,205),"Barn east-stall rear aisle");walk_to(f.SHOP_ORIGIN+Vector2(550,730),"Barn rear aisle back to exit")
 if failures.is_empty():print("PASS: five wide cove lanes in both directions, original painted basin, harbor gate, the highland clearing and barn rear-aisle return routes, both farm verges, tea-field crossing and shrine lawn")
 quit(0 if failures.is_empty() else 1)
