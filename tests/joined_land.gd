extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue()
 var continuity=preload("res://OutdoorContinuity.gd")
 var passages=[]
 f.travel_to("mountain",Vector2(1500,600),false);await physics_frame
 for y in range(510,1120,30):
  if abs(y-900)<100:continue
  var start=f.REGION_ORIGINS.mountain+Vector2(1550,y)
  var finish=f.REGION_ORIGINS.mountain+Vector2(1650,y)
  if f.polish.segment_clear(start,finish):passages.append([start,finish])
 assert(passages.size()>=3,"Several broad passages away from the old tea exit must be clear")
 for passage in passages:
  f.location="mountain";f.player.position=passage[0];f.polish.path.clear()
  for i in range(100):
   var before=f.player.position;var direction=f.polish.direction(Vector2.RIGHT)
   f.player.velocity=direction*240;f.player.move_and_slide();f.polish.constrain_motion(before);f.check_walk_exits()
   if f.location=="tea":break
   await physics_frame
  assert(f.location=="tea","Physical off-path crossing reaches Tea Farm")
  f.player.position=passage[0];f.location="mountain"
  f.polish.plan(passage[1]);assert(not f.polish.path.is_empty(),"Off-path tap has a route")
  for point in f.polish.path:assert(abs(point.y-passage[0].y)<75,"Tap route does not detour to the old gateway")
 assert(not continuity.walkable(f,f.REGION_ORIGINS.tea+Vector2(700,-500)),"Outer world remains bounded")
 for x in [500,1500,2500]:assert(not continuity.walkable(f,Vector2(x,1920)),"Southern river stays solid")
 print("PASS: multiple off-path physical crossings and direct shared-map tap routes; outer world and river remain blocked")
 quit()
