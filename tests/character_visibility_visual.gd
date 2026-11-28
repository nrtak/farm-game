extends SceneTree
var f
var output:String
func effective_depth(item):
 var value=item.z_index
 if item.z_as_relative and item.get_parent() is CanvasItem:value+=effective_depth(item.get_parent())
 return clampi(value,-4096,4096)
func body(sprite,basis):return {"bounds":(basis*sprite.global_transform)*sprite.get_rect(),"depth":effective_depth(sprite)}
func regions_for(sprite,people,basis):
 var result=[];var bounds=(basis*sprite.global_transform)*sprite.get_rect()
 for person in people:
  if effective_depth(sprite)>person.depth and bounds.intersects(person.bounds.grow(4)):result.append(true)
 return result
func _initialize():call_deferred("run")
func capture(name:String):
 f.toast_time=0;f.close_dialogue();f.refresh_hud();f.message_label.hide();f.perspective.cancel_outdoor_pan();f.update_walk(0,false,Vector2.DOWN)
 await create_timer(.15).timeout;await RenderingServer.frame_post_draw
 assert(root.get_texture().get_image().save_png(output+"/"+name+".png")==OK)
 print("CAPTURE: "+name)
func cover_point(layer,actor,sprite):
 var start=actor.global_position;var best=start;var score=0.0
 var props=layer.props
 for x in range(150,960,18):
  for y in range(185,755,18):
   var point=f.SHOP_ORIGIN+Vector2(x,y)
   if not f.polish.clear_position(point):continue
   actor.global_position=point;actor.z_as_relative=false;actor.z_index=f.perspective.depth(point)
   var person=body(sprite,layer.B)
   for prop in props:
    if effective_depth(prop)<=person.depth:continue
    var r=(layer.B*prop.global_transform)*prop.get_rect()
    var overlap=r.intersection(person.bounds)
    var amount=overlap.get_area()/maxf(person.bounds.get_area(),1.0)
    if amount>score:score=amount;best=point
 actor.global_position=start
 print("COVER: "+str(score)+" at "+str(best-f.SHOP_ORIGIN))
 return best
func town_cover(actor):
 var start=actor.global_position;var best=start;var score=0.0
 for x in range(220,1840,30):
  for y in range(310,1540,30):
   var local=f.town.G.project(Vector2(x,y))
   if not f.town.is_npc_walkable(local):continue
   actor.global_position=f.TOWN_ORIGIN+local;actor.z_as_relative=false;actor.z_index=f.perspective.depth(actor.global_position)
   var person=body(actor.sprite,f.perspective.BASIS)
   for prop in f.town.visuals.building_sprites:
    if effective_depth(prop)<=person.depth:continue
    var r=(f.perspective.BASIS*prop.global_transform)*prop.get_rect()
    var amount=r.intersection(person.bounds).get_area()/maxf(person.bounds.get_area(),1.0)
    if amount>score:score=amount;best=actor.global_position
 actor.global_position=start
 print("TOWN COVER: "+str(score)+" at "+str(best-f.TOWN_ORIGIN))
 return best
func run():
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output);root.size=Vector2i(1311,603)
 f=load("res://Main.tscn").instantiate();f.SAVE_FILE="user://visibility_capture_"+str(Time.get_ticks_usec())+".json";root.add_child(f);await process_frame
 f.set_physics_process(false);f.choose_character("boy");f.interior_progress.story={"intro":true};f.clock_minutes=780;f.day=1
 f.town.tick_ambient(0,780,false,f.shops,f.regions)
 f.travel_to("town",f.town.G.project(Vector2(1300,1000)),false);await capture("town-market")
 var reports=[]
 for room in f.shops:
  f.enter_shop(room,true);f.player.position=f.SHOP_ORIGIN+f.shops[room].safe_point(Vector2(550,600));await process_frame;f.perspective._process(0)
  var layer
  for candidate in f.perspective.layers:
   if candidate.kind=="room" and candidate.host==f.shops[room]:layer=candidate
  for npc in f.shops[room].get_children():
   if npc.get_script()!=preload("res://Npc.gd") or not npc.visible:continue
   var hidden=[]
   for prop in layer.props:
    var regions=regions_for(prop,[body(npc.sprite,layer.B)],layer.B)
    if not regions.is_empty():hidden.append(str(prop.get_meta("art_index",-1)))
   if not hidden.is_empty():reports.append({"room":room,"name":npc.first_name,"props":hidden,"position":str(npc.position)})
 for room in ["General Store","Police Box","Onsen Resort","School","Tea Processing Shed"]:
  f.enter_shop(room,true);f.player.position=f.SHOP_ORIGIN+f.shops[room].safe_point(Vector2(550,600));await capture("inside-"+room.to_lower().replace(" ","-"))
 f.enter_shop("General Store",true);await process_frame;f.perspective._process(0)
 var room_layer
 for candidate in f.perspective.layers:
  if candidate.kind=="room" and candidate.host==f.shops["General Store"]:room_layer=candidate
 var covered=cover_point(room_layer,f.player,f.farmer)
 f.player.position=covered;await capture("farmer-behind-shelf")
 var npc=f.shops["General Store"].residents[0]
 npc.global_position=covered;f.player.position=f.SHOP_ORIGIN+Vector2(550,600);await capture("resident-behind-shelf")
 root.size=Vector2i(852,393);await process_frame
 npc.position=Vector2(550,410);f.player.position=covered;await capture("phone-behind-shelf")
 f.travel_to("town",f.town.G.project(Vector2(1300,1000)),false);await capture("phone-town")
 root.size=Vector2i(1311,603);await process_frame
 npc.reparent(f.town,false);f.travel_to("town",f.town.G.project(Vector2(1300,1000)),false);await process_frame;f.perspective._process(0)
 npc.global_position=town_cover(npc);f.player.position=f.TOWN_ORIGIN+f.town.safe_point(npc.position+Vector2(200,160));await capture("resident-behind-building")
 var file=FileAccess.open(output+"/overlaps.json",FileAccess.WRITE);file.store_string(JSON.stringify(reports,"  "));file.close()
 print("PASS: character visibility views captured");quit()
