extends SceneTree
func _initialize():call_deferred("run")
func run():
 var f=load("res://Main.tscn").instantiate();root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.close_dialogue();f.interior_progress.story={"intro":true};f.clock_minutes=800
 var boundaries
 for child in f.get_children():
  if child.get_script()==preload("res://world/overhead/LandBoundaries.gd"):boundaries=child
 assert(boundaries!=null and boundaries.segments.size()>10)
 for edge in boundaries.segments:
  assert(boundaries.clear(edge.safe) and not boundaries.clear(edge.blocked),"Low vegetation or rocks mark an actual blocked-ground boundary, never a two-way crossing")
 assert(boundaries.get_child_count()-1==boundaries.segments.size(),"All sampled retained land boundaries are visibly marked")
 assert(boundaries.wild_margin.get_child_count()>20,"Blocked grass beyond the boundary reads as woodland")
 for plant in boundaries.wild_margin.get_children():
  var foot=plant.transform*(Vector2(plant.texture.get_width()*.5,plant.texture.get_height()*.96))
  assert(boundaries.outside_land_and_water(foot) and not boundaries.clear(foot),"Woodland foot stays off walkable ground and water")
 var opened=0
 for area in ["tea","mountain","harbor"]:
  var region=f.regions[area]
  for rect in preload("res://ApprovedMapLayout.gd").scenery(area):
   for x in range(int(rect.position.x)+25,int(rect.end.x)-20,40):
    for y in range(int(rect.position.y)+25,int(rect.end.y)-20,40):
     if region.is_walkable(Vector2(x,y)):opened+=1
  for trunk in region.scenery_circles:assert(not region.is_walkable(trunk[0]),"Visible trunk remains solid")
 assert(opened>20,"Grass inside former artwork-sized forest blocks is now open")
 for foot in [Vector2(510,1240),Vector2(1180,1285),Vector2(330,1510)]:
  assert(f.polish.clear_position(f.REGION_ORIGINS.tea+foot),"Former tree sites in the open tea lawn have no hidden trunks")
 var town=f.town
 var entry=town.G.project(Vector2(1850,1250))
 var board=town.G.project(town.station_calendar+Vector2.DOWN*27)
 f.travel_to("town",entry,false);f.close_dialogue()
 for raw in [Vector2(1925,1250),Vector2(2055,1178),town.station_calendar+Vector2.DOWN*27]:
  assert(f.polish.clear_position(f.TOWN_ORIGIN+town.G.project(raw)),"Station Square is open on both sides of the former fence")
 f.polish.plan(f.TOWN_ORIGIN+board)
 assert(not f.polish.path.is_empty(),"The street connects to the station calendar")
 f.player.position=f.TOWN_ORIGIN+board
 assert(f.interaction_action()=="station_notices","The station board offers town information")
 f.interact()
 var buttons=f.dialogue_panel.find_children("*","Button",true,false)
 var calendars=buttons.filter(func(b):return b.text.begins_with("Calendar"))
 assert(calendars.size()==1,"Station Square opens Town Notices")
 calendars[0].pressed.emit()
 assert(f.dialogue_panel.find_child("CalendarDays",true,false)!=null,"Town Notices opens the live calendar")
 f.close_dialogue()
 var reached=0
 for door in preload("res://DoorEntry.gd").doors(f):
  var area="town"
  if door.name in ["Home","Barn","Greenhouse"]:area="farm"
  elif f.REGIONAL_ROOMS.has(door.name):area=f.REGIONAL_ROOMS[door.name][0]
  var origin=preload("res://OutdoorContinuity.gd").origin_for(f,area)
  var rear=Vector2.INF
  f.travel_to(area,door.point+door.out*100-origin,false);f.close_dialogue();f.door_retry=0;await physics_frame
  for distance in range(260,601,32):
   var candidate:Vector2=door.point-door.out*distance
   if f.polish.clear_position(candidate):rear=candidate;break
  if rear==Vector2.INF:continue
  f.player.position=rear;f.polish.plan(door.point)
  assert(not f.polish.path.is_empty(),"Door reachable from rear: "+door.name)
  var final_approach:Vector2=f.polish.path[-2]-door.point
  assert(final_approach.dot(door.out)>20,"Rear route includes a front approach: "+door.name)
  var entered=false
  for step in range(4000):
   var before=f.player.position;f.player.velocity=f.polish.direction(Vector2.ZERO)*240
   if not f.polish.path.is_empty():f.player.velocity=f.player.velocity.limit_length(f.player.position.distance_to(f.polish.path[0])*60)
   f.player.move_and_slide();f.polish.constrain_motion(before);f.check_walk_exits()
   if f.inside_house or f.location=="shop":entered=true;break
  assert(entered,"Physical route around building enters front door: "+door.name);reached+=1
 assert(reached>=5,"Several rear approaches are exercised")
 print("PASS: "+str(boundaries.segments.size())+" visible retained-land boundary segments, "+str(opened)+" newly open grass samples, solid visible tree trunks and "+str(reached)+" physical rear-to-front building entries")
 quit()
